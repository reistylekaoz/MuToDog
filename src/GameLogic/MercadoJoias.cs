// <copyright file="MercadoJoias.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Data.Common;
using System.IO;
using System.Threading;
using System.Diagnostics;
using System.Text.Json;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Views.Inventory;
using MUnique.OpenMU.Persistence;

/// <summary>
/// estudo (10/11/2026, pedido do Murilo, no jeito do market da MuDream): mercado de jogador pra jogador. O item entra
/// no mercado pelo jogo (sai da mochila e vira uma foto em estudo.mercado_oferta), a compra e no site (paga em joia do
/// bau ou TDC, a moeda da casa, tudo em estudo.banco_joias) e quem comprou retira no jogo (estudo.mercado_entrega).
/// Cancelar tambem vira entrega pro dono. A foto guarda tudo que o Item tem (definicao, nivel, opcoes por id, set),
/// e o item volta igual (TemporaryItem + MakePersistent, o mesmo caminho do drop).
/// As linhas da dica (o que o site mostra) saem do proprio cliente: godot testes/dica_cli.gd com os 12 bytes.
/// </summary>
public static class MercadoJoias
{
    /// <summary>A moeda da casa, ToDogCoin, mora no bau de joias com esta chave.</summary>
    public const byte TdcGrupo = 255;

    /// <summary>Numero da TDC no bau.</summary>
    public const short TdcNumero = 255;

    /// <summary>Quantas ofertas abertas uma conta pode ter.</summary>
    public const int MaximoOfertas = 30;

    private static bool _criada;
    private static Dictionary<Guid, IncreasableItemOption>? _opcoes;
    private static Dictionary<Guid, ItemOfItemSet>? _sets;

    /// <summary>Uma oferta ou entrega pra lista do jogo.</summary>
    public readonly record struct Linha(long Id, string Estado, byte MoedaGrupo, short MoedaNumero, long Preco, byte[] Bytes);

    /// <summary>A moeda vale (uma joia do bau ou TDC).</summary>
    public static bool MoedaValida(byte g, short n) => (g == TdcGrupo && n == TdcNumero) || BancoJoias.Joias.Contains((g, n));

    /// <summary>Poe o item da mochila a venda. bytes = os 12 bytes do item como o cliente ve (pra dica do site).</summary>
    public static async ValueTask<string?> VenderAsync(Player player, byte slot, byte moedaGrupo, short moedaNumero, long preco, byte[] bytes)
    {
        if (player.Inventory is not { } inv || player.Account?.LoginName is not { } conta || player.SelectedCharacter is not { } pers)
        {
            return "Sem personagem.";
        }

        if (slot <= InventoryConstants.LastEquippableItemSlotIndex || slot >= 204 || inv.GetItem(slot) is not { Definition: { } def } item)
        {
            return "So item da mochila entra no mercado.";
        }

        if (ItemPersonal.E(item))
        {
            return ItemPersonal.Recusa;
        }

        if (!MoedaValida(moedaGrupo, moedaNumero) || preco < 1 || preco > int.MaxValue)
        {
            return "Preco invalido.";
        }

        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using (var abertas = Cmd(c, "select count(*) from estudo.mercado_oferta where conta = @c and estado = 'venda'", ("c", conta)))
        {
            if (Convert.ToInt64(await abertas.ExecuteScalarAsync().ConfigureAwait(false)) >= MaximoOfertas)
            {
                return $"Limite de {MaximoOfertas} itens a venda. Cancele um ou espere vender.";
            }
        }

        var foto = Foto(item);
        var nome = def.GetNameForLevel(item.Level) + (item.Level > 0 ? $" +{item.Level}" : string.Empty);
        var exc = item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Excellent);
        var anc = item.ItemSetGroups.Any(s => s.AncientSetDiscriminator != 0);

        // tira da mochila e grava antes de abrir a oferta: se cair no meio, o item nao dobra (volta pela foto)
        await inv.RemoveItemAsync(item).ConfigureAwait(false);
        await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
        await player.InvokeViewPlugInAsync<IItemRemovedPlugIn>(p => p.RemoveItemAsync(slot)).ConfigureAwait(false);
        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        long id;
        try
        {
            await using var ins = Cmd(
                c,
                "insert into estudo.mercado_oferta (conta, personagem, grupo, numero, nivel, quantidade, exc, anc, nome, bytes, foto, moeda_grupo, moeda_numero, preco) "
                + "values (@c, @p, @g, @n, @lv, @q, @e, @a, @nome, @b, @f::jsonb, @mg, @mn, @preco) returning id",
                ("c", conta), ("p", pers.Name ?? string.Empty), ("g", (int)def.Group), ("n", (int)def.Number), ("lv", (int)item.Level),
                ("q", BancoJoias.EJoia(def) ? Math.Max(1, (int)item.Durability) : 1), ("e", exc), ("a", anc), ("nome", nome), ("b", bytes),
                ("f", foto), ("mg", (int)moedaGrupo), ("mn", (int)moedaNumero), ("preco", preco));
            id = Convert.ToInt64(await ins.ExecuteScalarAsync().ConfigureAwait(false));
        }
        catch (Exception e)
        {
            player.Logger.LogError(e, "Mercado: falhou ao abrir a oferta de {0}, devolvendo", nome);
            await DevolverAsync(player, foto).ConfigureAwait(false);
            return "O mercado nao respondeu. O item voltou pra mochila.";
        }

        player.Logger.LogInformation("Mercado: {0} pos {1} a venda por {2} ({3},{4}), oferta {5}", pers.Name, nome, preco, moedaGrupo, moedaNumero, id);
        _ = Task.Run(() => DicaAsync(id, bytes));
        return null;
    }

    /// <summary>Cancela uma oferta da conta: o item vira entrega pro dono.</summary>
    public static async ValueTask<string?> CancelarAsync(Player player, long id)
    {
        if (player.Account?.LoginName is not { } conta)
        {
            return null;
        }

        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var t = await c.BeginTransactionAsync().ConfigureAwait(false);
        await using var up = Cmd(c, "update estudo.mercado_oferta set estado = 'cancelada', fechada_em = now() where id = @id and conta = @c and estado = 'venda'", ("id", id), ("c", conta));
        up.Transaction = t;
        if (await up.ExecuteNonQueryAsync().ConfigureAwait(false) != 1)
        {
            await t.RollbackAsync().ConfigureAwait(false);
            return "Esse item ja foi vendido ou cancelado.";
        }

        await using var ins = Cmd(c, "insert into estudo.mercado_entrega (conta, oferta, motivo) values (@c, @id, 'cancelada')", ("c", conta), ("id", id));
        ins.Transaction = t;
        await ins.ExecuteNonQueryAsync().ConfigureAwait(false);
        await t.CommitAsync().ConfigureAwait(false);
        return null;
    }

    /// <summary>As ofertas abertas da conta e as entregas que esperam ser retiradas.</summary>
    public static async ValueTask<(List<Linha> Ofertas, List<Linha> Entregas)> ListaAsync(string conta)
    {
        var ofertas = new List<Linha>();
        var entregas = new List<Linha>();
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using (var cmd = Cmd(c, "select id, estado, moeda_grupo, moeda_numero, preco, bytes from estudo.mercado_oferta where conta = @c and estado = 'venda' order by id", ("c", conta)))
        await using (var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false))
        {
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                ofertas.Add(new Linha(l.GetInt64(0), l.GetString(1), (byte)l.GetInt32(2), (short)l.GetInt32(3), l.GetInt64(4), (byte[])l.GetValue(5)));
            }
        }

        await using (var cmd = Cmd(
            c,
            "select e.id, e.motivo, o.moeda_grupo, o.moeda_numero, o.preco, o.bytes from estudo.mercado_entrega e join estudo.mercado_oferta o on o.id = e.oferta "
            + "where e.conta = @c and e.retirada_em is null order by e.id",
            ("c", conta)))
        await using (var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false))
        {
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                entregas.Add(new Linha(l.GetInt64(0), l.GetString(1), (byte)l.GetInt32(2), (short)l.GetInt32(3), l.GetInt64(4), (byte[])l.GetValue(5)));
            }
        }

        return (ofertas, entregas);
    }

    /// <summary>Retira uma entrega (compra ou cancelada) pra mochila.</summary>
    public static async ValueTask<string?> RetirarAsync(Player player, long id)
    {
        if (player.Inventory is not { } inv || player.Account?.LoginName is not { } conta)
        {
            return null;
        }

        await using var c = await AbrirAsync().ConfigureAwait(false);

        // marca antes de criar: dois cliques nao tiram duas vezes
        await using var marca = Cmd(
            c,
            "update estudo.mercado_entrega e set retirada_em = now() from estudo.mercado_oferta o "
            + "where e.id = @id and e.conta = @c and e.retirada_em is null and o.id = e.oferta returning o.foto::text",
            ("id", id), ("c", conta));
        if (await marca.ExecuteScalarAsync().ConfigureAwait(false) is not string foto)
        {
            return "Essa entrega ja foi retirada.";
        }

        var temp = DaFoto(player, foto);
        if (temp is null || inv.CheckInvSpace(temp) is not { } slot || slot <= InventoryConstants.LastEquippableItemSlotIndex
            || !await inv.AddItemAsync((byte)slot, temp).ConfigureAwait(false))
        {
            await using var volta = Cmd(c, "update estudo.mercado_entrega set retirada_em = null where id = @id", ("id", id));
            await volta.ExecuteNonQueryAsync().ConfigureAwait(false);
            return temp is null ? "Esse item nao existe mais no servidor." : "Sem espaco na mochila.";
        }

        if (inv.GetItem((byte)slot) is { } novo)
        {
            await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(novo)).ConfigureAwait(false);
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        player.Logger.LogInformation("Mercado: {0} retirou a entrega {1}", player.Name, id);
        return null;
    }

    /// <summary>Passe de 2 minutos e uso unico pro site saber de que conta e quem abriu o mercado pelo jogo.</summary>
    public static async ValueTask<string> PasseAsync(Player player)
    {
        const string letras = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        var codigo = new string(Enumerable.Range(0, 24).Select(_ => letras[Random.Shared.Next(letras.Length)]).ToArray());
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = Cmd(
            c,
            "insert into estudo.mercado_passe (codigo, conta, personagem, vence) values (encode(sha256(convert_to(@k, 'UTF8')), 'hex'), @c, @p, now() + interval '2 minutes')",
            ("k", codigo), ("c", player.Account!.LoginName!), ("p", player.SelectedCharacter?.Name ?? string.Empty));
        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
        return codigo;
    }

    /// <summary>A foto do item em json (tudo que o AssignValues copia).</summary>
    public static string Foto(Item item) => JsonSerializer.Serialize(new
    {
        g = item.Definition!.Group,
        n = item.Definition.Number,
        lv = item.Level,
        dur = item.Durability,
        sk = item.HasSkill,
        sc = item.SocketCount,
        pe = item.PetExperience,
        op = item.ItemOptions.Where(o => o.ItemOption is not null).Select(o => new[] { o.ItemOption!.GetId().ToString(), o.Level.ToString(), o.Index.ToString() }),
        set = item.ItemSetGroups.Select(s => s.GetId().ToString()),
    });

    /// <summary>O item de volta da foto (temporario; a mochila torna ele persistente ao entrar).</summary>
    public static TemporaryItem? DaFoto(Player player, string foto)
    {
        var gc = player.GameContext.Configuration;
        Indices(gc);
        using var j = JsonDocument.Parse(foto);
        var r = j.RootElement;
        var g = r.GetProperty("g").GetByte();
        var n = r.GetProperty("n").GetInt16();
        if (gc.Items.FirstOrDefault(d => d.Group == g && d.Number == n) is not { } def)
        {
            return null;
        }

        var it = new TemporaryItem
        {
            Definition = def,
            Level = r.GetProperty("lv").GetByte(),
            Durability = r.GetProperty("dur").GetDouble(),
            HasSkill = r.GetProperty("sk").GetBoolean(),
            SocketCount = r.GetProperty("sc").GetInt32(),
            PetExperience = r.GetProperty("pe").GetInt32(),
        };
        foreach (var o in r.GetProperty("op").EnumerateArray())
        {
            if (_opcoes!.TryGetValue(Guid.Parse(o[0].GetString()!), out var op))
            {
                it.ItemOptions.Add(new ItemOptionLink { ItemOption = op, Level = int.Parse(o[1].GetString()!), Index = int.Parse(o[2].GetString()!) });
            }
        }

        foreach (var s in r.GetProperty("set").EnumerateArray())
        {
            if (_sets!.TryGetValue(Guid.Parse(s.GetString()!), out var set))
            {
                it.ItemSetGroups.Add(set);
            }
        }

        return it;
    }

    private static async ValueTask DevolverAsync(Player player, string foto)
    {
        if (DaFoto(player, foto) is { } temp && player.Inventory!.CheckInvSpace(temp) is { } slot
            && await player.Inventory.AddItemAsync((byte)slot, temp).ConfigureAwait(false) && player.Inventory.GetItem((byte)slot) is { } novo)
        {
            await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(novo)).ConfigureAwait(false);
            await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        }
    }

    private static void Indices(DataModel.Configuration.GameConfiguration gc)
    {
        if (_opcoes is not null)
        {
            return;
        }

        var op = new Dictionary<Guid, IncreasableItemOption>();
        void Somar(ItemOptionDefinition? d)
        {
            foreach (var o in d?.PossibleOptions ?? Enumerable.Empty<IncreasableItemOption>())
            {
                op.TryAdd(o.GetId(), o);
            }
        }

        foreach (var d in gc.ItemOptions)
        {
            Somar(d);
        }

        foreach (var d in gc.Items.SelectMany(i => i.PossibleItemOptions))
        {
            Somar(d);
        }

        foreach (var s in gc.ItemSetGroups)
        {
            Somar(s.Options);
            foreach (var b in s.Items.Select(i => i.BonusOption).OfType<IncreasableItemOption>())
            {
                op.TryAdd(b.GetId(), b);
            }
        }

        _sets = gc.ItemSetGroups.SelectMany(s => s.Items).GroupBy(i => i.GetId()).ToDictionary(x => x.Key, x => x.First());
        _opcoes = op;
    }

    // as linhas da dica pelo cliente Godot (MU_GODOT e MU_GODOT_PROJETO; sem eles o site mostra so o nome)
    private static async Task DicaAsync(long id, byte[] bytes)
    {
        try
        {
            var godot = Environment.GetEnvironmentVariable("MU_GODOT") ?? Path.Combine(Environment.GetEnvironmentVariable("HOME") ?? "/", "casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64");
            var projeto = Environment.GetEnvironmentVariable("MU_GODOT_PROJETO") ?? Path.Combine(Environment.GetEnvironmentVariable("HOME") ?? "/", "casa/trabalho/mu-online/godot");
            if (!File.Exists(godot))
            {
                return;
            }

            var hex = Convert.ToHexString(bytes).ToLowerInvariant();
            var psi = new ProcessStartInfo(godot) { RedirectStandardOutput = true, RedirectStandardError = true, UseShellExecute = false };
            foreach (var a in new[] { "--headless", "--path", projeto, "-s", "testes/dica_cli.gd", "--", hex })
            {
                psi.ArgumentList.Add(a);
            }

            using var p = Process.Start(psi)!;
            using var limite = new CancellationTokenSource(TimeSpan.FromSeconds(30));
            var saida = await p.StandardOutput.ReadToEndAsync(limite.Token).ConfigureAwait(false);
            await p.WaitForExitAsync(limite.Token).ConfigureAwait(false);
            var linha = saida.Split('\n').FirstOrDefault(l => l.StartsWith("DICA " + hex + " ", StringComparison.Ordinal));
            if (linha is null)
            {
                return;
            }

            await using var c = await AbrirAsync().ConfigureAwait(false);
            await using var up = Cmd(c, "update estudo.mercado_oferta set linhas = @l::jsonb where id = @id", ("l", linha[(6 + hex.Length)..]), ("id", id));
            await up.ExecuteNonQueryAsync().ConfigureAwait(false);
        }
        catch (Exception)
        {
            // sem dica o site mostra o nome; nao derruba nada
        }
    }

    private static DbCommand Cmd(DbConnection c, string sql, params (string Nome, object Valor)[] ps)
    {
        var cmd = c.CreateCommand();
        cmd.CommandText = sql;
        foreach (var (nome, valor) in ps)
        {
            var p = cmd.CreateParameter();
            p.ParameterName = nome;
            p.Value = valor;
            cmd.Parameters.Add(p);
        }

        return cmd;
    }

    private static async ValueTask<DbConnection> AbrirAsync()
    {
        var c = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        c.ConnectionString = BancoJoias.Conexao ?? throw new InvalidOperationException("BancoJoias.Conexao nao foi definida");
        await c.OpenAsync().ConfigureAwait(false);
        if (!_criada)
        {
            await using var cmd = c.CreateCommand();
            cmd.CommandText = """
                create schema if not exists estudo;
                create table if not exists estudo.mercado_oferta (
                    id bigserial primary key, conta text not null, personagem text not null,
                    grupo int not null, numero int not null, nivel int not null, quantidade int not null default 1,
                    exc boolean not null, anc boolean not null, nome text not null,
                    bytes bytea not null, foto jsonb not null, linhas jsonb,
                    moeda_grupo int not null, moeda_numero int not null, preco bigint not null check (preco > 0),
                    estado text not null default 'venda', comprador text, criada_em timestamptz not null default now(), fechada_em timestamptz);
                create index if not exists mercado_oferta_estado on estudo.mercado_oferta (estado, id desc);
                create index if not exists mercado_oferta_conta on estudo.mercado_oferta (conta, estado);
                create table if not exists estudo.mercado_entrega (
                    id bigserial primary key, conta text not null, oferta bigint not null references estudo.mercado_oferta (id),
                    motivo text not null, criada_em timestamptz not null default now(), retirada_em timestamptz);
                create index if not exists mercado_entrega_conta on estudo.mercado_entrega (conta) where retirada_em is null;
                create table if not exists estudo.mercado_passe (
                    codigo text primary key, conta text not null, personagem text not null, vence timestamptz not null, usado_em timestamptz);
                """;
            await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
            _criada = true;
        }

        return c;
    }
}
