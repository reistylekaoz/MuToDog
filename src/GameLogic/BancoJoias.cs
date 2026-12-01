// <copyright file="BancoJoias.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Data.Common;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Views.Inventory;

/// <summary>
/// estudo (10/11/2026, pedido do Murilo, igual ao Jewels Bank da MuDream): bau de joias por conta. O saldo mora na
/// tabela estudo.banco_joias do banco do OpenMU, que o site tambem le (loja do site gasta dali). Cada mudanca vai pro
/// estudo.banco_joias_mov (quem, quanto, de onde). As joias empilham ate 255 (Durability do ItemDefinition = 255).
/// A conexao vem do Startup (Npgsql registrado como "Npgsql" no DbProviderFactories).
/// </summary>
public static class BancoJoias
{
    /// <summary>Maximo de joias numa pilha.</summary>
    public const int Pilha = 255;

    /// <summary>As joias do bau, na ordem da janela: (grupo, numero).</summary>
    public static readonly (byte Grupo, short Numero)[] Joias =
    [
        (14, 13), // Bless
        (14, 14), // Soul
        (14, 16), // Life
        (14, 22), // Creation
        (14, 31), // Guardian
        (14, 41), // Gemstone
        (14, 42), // Harmony
        (12, 15), // Chaos
        (14, 43), // Lower refine stone
        (14, 44), // Higher refine stone
        (14, 151), // Shimmer (joia da casa)
        (14, 152), // Luck (joia da casa)
        (14, 153), // Skill (joia da casa)
        (14, 156), // Excellent (joia da casa)
        (14, 157), // Corruption (joia da casa)
    ];

    private static bool _criada;

    /// <summary>Gets or sets a string de conexao (Startup).</summary>
    public static string? Conexao { get; set; }

    /// <summary>A joia entra no bau e empilha.</summary>
    public static bool EJoia(ItemDefinition? d) => d is not null && Joias.Contains(((byte)d.Group, d.Number));

    /// <summary>Saldo da conta: (grupo, numero) -> quantidade.</summary>
    public static async ValueTask<Dictionary<(byte, short), long>> SaldoAsync(string conta)
    {
        var r = new Dictionary<(byte, short), long>();
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "select grupo, numero, quantidade from estudo.banco_joias where conta = @c";
        Param(cmd, "c", conta);
        await using var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false);
        while (await l.ReadAsync().ConfigureAwait(false))
        {
            r[((byte)l.GetInt32(0), (short)l.GetInt32(1))] = l.GetInt64(2);
        }

        return r;
    }

    /// <summary>Soma (ou tira, com quantidade negativa) no bau. Tirar so passa se tiver saldo.</summary>
    public static async ValueTask<bool> MudarAsync(string conta, byte grupo, short numero, long quantidade, string origem)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var t = await c.BeginTransactionAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.Transaction = t;
        cmd.CommandText = quantidade >= 0
            ? "insert into estudo.banco_joias (conta, grupo, numero, quantidade) values (@c, @g, @n, @q) "
              + "on conflict (conta, grupo, numero) do update set quantidade = estudo.banco_joias.quantidade + @q, atualizado_em = now()"
            : "update estudo.banco_joias set quantidade = quantidade + @q, atualizado_em = now() "
              + "where conta = @c and grupo = @g and numero = @n and quantidade >= -@q";
        Param(cmd, "c", conta);
        Param(cmd, "g", (int)grupo);
        Param(cmd, "n", (int)numero);
        Param(cmd, "q", quantidade);
        if (await cmd.ExecuteNonQueryAsync().ConfigureAwait(false) != 1)
        {
            await t.RollbackAsync().ConfigureAwait(false);
            return false;
        }

        await using var mov = c.CreateCommand();
        mov.Transaction = t;
        mov.CommandText = "insert into estudo.banco_joias_mov (conta, grupo, numero, quantidade, origem) values (@c, @g, @n, @q, @o)";
        Param(mov, "c", conta);
        Param(mov, "g", (int)grupo);
        Param(mov, "n", (int)numero);
        Param(mov, "q", quantidade);
        Param(mov, "o", origem);
        await mov.ExecuteNonQueryAsync().ConfigureAwait(false);
        await t.CommitAsync().ConfigureAwait(false);
        return true;
    }

    /// <summary>Ctrl + direito na joia: a pilha inteira sai da mochila e entra no bau.</summary>
    public static async ValueTask DepositarAsync(Player player, byte slot)
    {
        if (player.Inventory is not { } inv || player.Account?.LoginName is not { } conta
            || !NaMochila(slot) || inv.GetItem(slot) is not { } item || !EJoia(item.Definition) || item.Level != 0 || item.ItemOptions.Count > 0)
        {
            await player.ShowBlueMessageAsync("So joia da mochila entra no bau de joias.").ConfigureAwait(false);
            return;
        }

        var def = item.Definition!;
        var qtd = Math.Max(1, (int)item.Durability);

        // tira da mochila e grava antes de somar no bau: se o servidor cair no meio, a joia nao dobra
        await inv.RemoveItemAsync(item).ConfigureAwait(false);
        await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
        await player.InvokeViewPlugInAsync<IItemRemovedPlugIn>(p => p.RemoveItemAsync(slot)).ConfigureAwait(false);
        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        try
        {
            await MudarAsync(conta, (byte)def.Group, def.Number, qtd, "jogo:" + player.Name).ConfigureAwait(false);
        }
        catch (Exception e)
        {
            player.Logger.LogError(e, "Bau de joias: falhou ao guardar {0} x {1}, devolvendo", qtd, def.Name);
            await CriarNaMochilaAsync(player, def, qtd).ConfigureAwait(false);
            await player.ShowBlueMessageAsync("O bau de joias nao respondeu. A joia voltou pra mochila.").ConfigureAwait(false);
            return;
        }

        player.Logger.LogInformation("Bau de joias: {0} guardou {1} x {2}", player.Name, qtd, def.Name);
    }

    /// <summary>Botao Retirar: a quantidade sai do bau em pilhas de ate 255. O que nao cabe na mochila volta pro bau.</summary>
    public static async ValueTask RetirarAsync(Player player, byte grupo, short numero, long qtd)
    {
        if (player.Inventory is null || player.Account?.LoginName is not { } conta || qtd <= 0 || !Joias.Contains((grupo, numero))
            || player.GameContext.Configuration.Items.FirstOrDefault(d => d.Group == grupo && d.Number == numero) is not { } def)
        {
            return;
        }

        if (!await MudarAsync(conta, grupo, numero, -qtd, "jogo:" + player.Name).ConfigureAwait(false))
        {
            await player.ShowBlueMessageAsync("Nao tem tudo isso no bau.").ConfigureAwait(false);
            return;
        }

        var postas = await CriarNaMochilaAsync(player, def, qtd).ConfigureAwait(false);
        if (postas < qtd)
        {
            await MudarAsync(conta, grupo, numero, qtd - postas, "jogo:" + player.Name + ":nao coube").ConfigureAwait(false);
            await player.ShowBlueMessageAsync($"Mochila cheia: sairam {postas}, {qtd - postas} ficaram no bau.").ConfigureAwait(false);
        }

        player.Logger.LogInformation("Bau de joias: {0} retirou {1} x {2}", player.Name, postas, def.Name);
    }

    /// <summary>Separar: tira qtd de uma pilha e poe numa casa livre da mochila.</summary>
    public static async ValueTask SepararAsync(Player player, byte slot, int qtd)
    {
        if (player.Inventory is not { } inv || inv.GetItem(slot) is not { } item || !item.IsStackable()
            || !NaMochila(slot) || qtd < 1 || qtd >= item.Durability)
        {
            return;
        }

        var novo = player.PersistenceContext.CreateNew<Item>();
        novo.Definition = item.Definition;
        novo.Level = item.Level;
        novo.Durability = qtd;
        if (!await inv.AddItemAsync(novo).ConfigureAwait(false))
        {
            await player.PersistenceContext.DeleteAsync(novo).ConfigureAwait(false);
            await player.ShowBlueMessageAsync("Sem casa livre na mochila pra separar.").ConfigureAwait(false);
            return;
        }

        item.Durability -= qtd;
        await player.InvokeViewPlugInAsync<IItemDurabilityChangedPlugIn>(p => p.ItemDurabilityChangedAsync(item, false)).ConfigureAwait(false);
        await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(novo)).ConfigureAwait(false);
        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
    }

    /// <summary>
    /// Botao Agrupar (11/11): junta as joias do bau soltas na mochila em pilhas de ate 255. Cada tipo enche a pilha da
    /// primeira casa (de cima pra baixo) com as das casas seguintes; a pilha que esvazia some da mochila.
    /// </summary>
    public static async ValueTask AgruparAsync(Player player)
    {
        if (player.Inventory is not { } inv)
        {
            return;
        }

        var grupos = inv.Items
            .Where(i => NaMochila(i.ItemSlot) && EJoia(i.Definition) && i.ItemOptions.Count == 0)
            .GroupBy(i => (i.Definition, i.Level))
            .Where(g => g.Count() > 1)
            .ToList();
        var sumiram = 0;
        foreach (var g in grupos)
        {
            var pilhas = g.OrderBy(i => i.ItemSlot).ToList();
            var alvo = 0;
            for (var de = 1; de < pilhas.Count; de++)
            {
                var origem = pilhas[de];
                while (origem.Durability > 0 && alvo < de)
                {
                    var destino = pilhas[alvo];
                    var cabe = Math.Min(Pilha - destino.Durability, origem.Durability);
                    if (cabe <= 0)
                    {
                        // a pilha encheu; as do meio ja sumiram, entao a que sobrar desta vira a proxima a encher
                        alvo = de;
                        break;
                    }

                    destino.Durability += cabe;
                    origem.Durability -= cabe;
                    await player.InvokeViewPlugInAsync<IItemDurabilityChangedPlugIn>(p => p.ItemDurabilityChangedAsync(destino, false)).ConfigureAwait(false);
                }

                if (origem.Durability <= 0)
                {
                    var slot = origem.ItemSlot;
                    await inv.RemoveItemAsync(origem).ConfigureAwait(false);
                    await player.PersistenceContext.DeleteAsync(origem).ConfigureAwait(false);
                    await player.InvokeViewPlugInAsync<IItemRemovedPlugIn>(p => p.RemoveItemAsync(slot)).ConfigureAwait(false);
                    sumiram++;
                }
                else
                {
                    // sobrou: esta pilha vira a proxima a encher
                    await player.InvokeViewPlugInAsync<IItemDurabilityChangedPlugIn>(p => p.ItemDurabilityChangedAsync(origem, false)).ConfigureAwait(false);
                }
            }
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        await player.ShowBlueMessageAsync(sumiram > 0 ? $"Joias agrupadas: {sumiram} casa(s) livre(s) na mochila." : "Nada pra agrupar: as joias ja estao juntas.").ConfigureAwait(false);
        player.Logger.LogInformation("Bau de joias: {0} agrupou as joias da mochila ({1} pilhas a menos)", player.Name, sumiram);
    }

    // mochila e extensoes (12 a 203); fora: equipamento (0 a 11), loja pessoal (204 a 235) e brincos
    private static bool NaMochila(byte slot) => slot > InventoryConstants.LastEquippableItemSlotIndex && slot < 204;

    private static async ValueTask<long> CriarNaMochilaAsync(Player player, ItemDefinition def, long qtd)
    {
        long postas = 0;
        while (postas < qtd)
        {
            var n = (int)Math.Min(Pilha, qtd - postas);
            var item = player.PersistenceContext.CreateNew<Item>();
            item.Definition = def;
            item.Durability = n;
            if (!await player.Inventory!.AddItemAsync(item).ConfigureAwait(false))
            {
                await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
                break;
            }

            postas += n;
            await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(item)).ConfigureAwait(false);
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        return postas;
    }

    private static async ValueTask<DbConnection> AbrirAsync()
    {
        var c = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        c.ConnectionString = Conexao ?? throw new InvalidOperationException("BancoJoias.Conexao nao foi definida");
        await c.OpenAsync().ConfigureAwait(false);
        if (!_criada)
        {
            await using var cmd = c.CreateCommand();
            cmd.CommandText = """
                create schema if not exists estudo;
                create table if not exists estudo.banco_joias (
                    conta text not null, grupo int not null, numero int not null,
                    quantidade bigint not null default 0 check (quantidade >= 0),
                    atualizado_em timestamptz not null default now(),
                    primary key (conta, grupo, numero));
                create table if not exists estudo.banco_joias_mov (
                    id bigserial primary key, conta text not null, grupo int not null, numero int not null,
                    quantidade bigint not null, origem text not null, em timestamptz not null default now());
                """;
            await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
            _criada = true;
        }

        return c;
    }

    private static void Param(DbCommand cmd, string nome, object valor)
    {
        var p = cmd.CreateParameter();
        p.ParameterName = nome;
        p.Value = valor;
        cmd.Parameters.Add(p);
    }
}
