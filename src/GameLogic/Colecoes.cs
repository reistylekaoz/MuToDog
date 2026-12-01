// <copyright file="Colecoes.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Buffers.Binary;
using System.Collections.Concurrent;
using System.Data.Common;
using System.IO;
using System.Numerics;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Threading;
using Microsoft.Extensions.Logging;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.Inventory;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (12/11/2026, rodada 27, no jeito do Collections.xml da MuDream): os sets de armadura viram colecao. A peca da
/// mochila e entregue uma a uma (some e paga zen: preco x (1 + nivel 0,20 + excelente 0,35 + ancient 0,5 + adicional
/// 0,20)), e com o set completo o bonus liga pra sempre no personagem, somado nos atributos ao entrar no mundo.
/// Os sets moram no colecoes.json do lado do servidor (ferramentas/colecoes.py gera ele e o do cliente). O estado mora
/// em estudo.colecao (personagem, colecao, pecas = mascara das pecas entregues). Pacotes no C1 FB
/// (BancoJoiasHandlerPlugIn): 40 pede a lista, 41 [slot] entrega a peca da mochila. Servidor: C2 FB 40 [n] + n x
/// [colecao, mascara]; C1 FB 42 [ok, colecao, mascara] depois de cada entrega.
/// </summary>
public static class Colecoes
{
    private static readonly ConcurrentDictionary<Guid, Dictionary<int, int>> Estados = new();
    private static readonly ConditionalWeakTable<object, HashSet<int>> Ligadas = new();
    private static readonly SemaphoreSlim Trava = new(1, 1);
    private static Dados? _dados;
    private static bool _criada;

    /// <summary>Os sets e os fatores (le o colecoes.json uma vez).</summary>
    public static Dados Config => _dados ??= Ler();

    /// <summary>O bonus de um tipo: em que atributo entra e como.</summary>
    /// <param name="tipo">O tipo (colecoes.json).</param>
    /// <param name="valor">O valor (numero ou %).</param>
    /// <returns>Os pares atributo e elemento.</returns>
    public static IEnumerable<(AttributeDefinition Alvo, IElement Elemento)> Bonus(string tipo, float valor)
    {
        var pct = valor / 100f;
        switch (tipo)
        {
            case "vel":
                yield return (Stats.AttackSpeedAny, new SimpleElement(valor, AggregateType.AddRaw));
                break;
            case "hp":
                yield return (Stats.MaximumHealth, new SimpleElement(valor, AggregateType.AddRaw));
                break;
            case "def":
                yield return (Stats.DefenseFinal, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "dano":
                yield return (Stats.AttackDamageIncrease, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                yield return (Stats.WizardryAttackDamageIncrease, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                yield return (Stats.CurseAttackDamageIncrease, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "sd":
                yield return (Stats.MaximumShield, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "reducao":
                yield return (Stats.DamageReceiveDecrement, new SimpleElement(1 - pct, AggregateType.Multiplicate));
                break;
            case "exc":
                yield return (Stats.ExcellentDamageChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "ignora":
                yield return (Stats.DefenseIgnoreChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "reflete":
                yield return (Stats.DamageReflection, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "duplo":
                yield return (Stats.DoubleDamageChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
        }
    }

    /// <summary>O zen que a peca custa: o preco do set vezes o que ela tem a mais.</summary>
    /// <param name="colecao">O set.</param>
    /// <param name="item">A peca.</param>
    /// <returns>O zen.</returns>
    public static long Preco(Colecao colecao, Item item)
    {
        // como o Collections.xml da MuDream (conferido nas prints deles, Leather Helm +9 exc 1 adicional 3 = 250 mi x 6,048):
        // base x (1 + 0,2 por nivel) x (1 + 0,35 por opcao excelente) x (1 + 0,2 por nivel do adicional) x 1,5 se ancient
        var f = Config.Fator;
        var exc = item.ItemOptions.Count(o => o.ItemOption?.OptionType == ItemOptionTypes.Excellent);
        double fator = (1 + (f.GetValueOrDefault("nivel") * item.Level))
            * (1 + (f.GetValueOrDefault("excelente") * exc))
            * (1 + (f.GetValueOrDefault("adicional") * Adicional(item)));
        if (item.ItemSetGroups.Any(s => s.AncientSetDiscriminator != 0))
        {
            fator *= 1 + f.GetValueOrDefault("ancient");
        }

        return (long)Math.Round(colecao.Zen * fator);
    }

    /// <summary>O pedido da peca pra esse personagem: [nivel, mascara dos excelentes, luck, adicional]. Cada personagem tem
    /// o seu (como o CollectionsRequirements da MuDream: o elmo de um pede excelente com adicional 1, o de outro +11 com
    /// luck e 3 opcoes), sorteado pelo id do personagem, pela colecao e pela peca; sempre o mesmo pra ele.</summary>
    /// <param name="personagem">O id do personagem.</param>
    /// <param name="colecao">A colecao.</param>
    /// <param name="peca">A peca.</param>
    /// <returns>O indice na lista Pedidos do colecoes.json.</returns>
    public static int PedidoDe(Guid personagem, int colecao, int peca)
    {
        uint h = 2166136261;
        foreach (var x in personagem.ToByteArray().Append((byte)colecao).Append((byte)peca).Append((byte)0x5A))
        {
            h = (h ^ x) * 16777619;
        }

        return (int)(h % (uint)Math.Max(1, Config.Pedidos.Length));
    }

    /// <summary>O zen pra comprar a peca direto, sem o item (o carrinho, "Purchasing Zen Price" deles): o preco do item
    /// pedido, na conta do Preco (o luck nao conta, igual as prints deles).</summary>
    /// <param name="colecao">A colecao.</param>
    /// <param name="pedido">O pedido [nivel, excelentes, luck, adicional].</param>
    /// <returns>O zen.</returns>
    public static long PrecoCompra(Colecao colecao, int[] pedido)
    {
        var f = Config.Fator;
        return (long)Math.Round(colecao.Zen * (1 + (f.GetValueOrDefault("nivel") * pedido[0]))
            * (1 + (f.GetValueOrDefault("excelente") * BitOperations.PopCount((uint)pedido[1])))
            * (1 + (f.GetValueOrDefault("adicional") * pedido[3])));
    }

    private static int[] Pedido(Player player, Colecao colecao, int peca)
        => Config.Pedidos.Length == 0 ? [0, 0, 0, 0] : Config.Pedidos[PedidoDe(player.SelectedCharacter!.Id, colecao.Id, peca)];

    /// <summary>Compra a peca da colecao com zen, sem entregar item. Devolve o erro (null deu certo).</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="id">A colecao.</param>
    /// <param name="peca">A peca (0 a 4).</param>
    /// <returns>O erro, ou null.</returns>
    public static async ValueTask<string?> ComprarAsync(Player player, int id, int peca)
    {
        if (player.SelectedCharacter is null || Config.Colecoes.FirstOrDefault(c => c.Id == id) is not { } colecao
            || peca < 0 || peca >= colecao.Pecas.Length)
        {
            return "Peca de colecao errada.";
        }

        var todos = await TodosAsync(player).ConfigureAwait(false);
        lock (todos)
        {
            if ((todos.GetValueOrDefault(colecao.Id) & (1 << peca)) != 0)
            {
                return $"Essa peca do {colecao.Nome} ja esta na colecao.";
            }
        }

        var zen = PrecoCompra(colecao, Pedido(player, colecao, peca));
        if (zen > int.MaxValue || !player.TryRemoveMoney((int)zen))
        {
            return $"Zen insuficiente: comprar essa peca custa {zen:N0}.";
        }

        await player.InvokeViewPlugInAsync<IUpdateMoneyPlugIn>(p => p.UpdateMoneyAsync()).ConfigureAwait(false);
        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        player.Logger.LogInformation("Colecao: {0} comprou a peca {1} do {2} ({3} zen)", player.Name, peca, colecao.Nome, zen);
        await MarcarAsync(player, colecao, peca, todos, "Peca comprada").ConfigureAwait(false);
        return null;
    }

    private static async ValueTask MarcarAsync(Player player, Colecao colecao, int peca, Dictionary<int, int> todos, string feito)
    {
        int mascara;
        lock (todos)
        {
            mascara = todos.GetValueOrDefault(colecao.Id) | (1 << peca);
            todos[colecao.Id] = mascara;
        }

        await GravarAsync(player, colecao.Id, mascara).ConfigureAwait(false);
        if (mascara == colecao.Cheia)
        {
            Ligar(player, colecao);
            var tipo = Config.Tipos.GetValueOrDefault(colecao.Bonus.Tipo) ?? [colecao.Bonus.Tipo, string.Empty];
            await player.ShowBlueMessageAsync($"{colecao.Nome} completo: {tipo[0]} +{colecao.Bonus.Valor}{tipo[1]} pra sempre.").ConfigureAwait(false);
        }
        else
        {
            await player.ShowBlueMessageAsync($"{feito} no {colecao.Nome} ({BitOperations.PopCount((uint)mascara)} de {colecao.Pecas.Length}).").ConfigureAwait(false);
        }

        await EnviarAsync(player, [0xC1, 7, 0xFB, 0x42, 1, (byte)colecao.Id, (byte)mascara]).ConfigureAwait(false);
    }

    public static async ValueTask AplicarAsync(Player player)
    {
        if (player.SelectedCharacter is null || player.Attributes is null)
        {
            return;
        }

        // a cada entrada o banco manda (o que mudou nele com o personagem fora vale)
        Estados.TryRemove(player.SelectedCharacter.Id, out _);
        var todos = await TodosAsync(player).ConfigureAwait(false);
        foreach (var (id, mascara) in todos.ToArray())
        {
            if (Config.Colecoes.FirstOrDefault(c => c.Id == id) is { } c && mascara == c.Cheia)
            {
                Ligar(player, c);
            }
        }
    }

    /// <summary>Manda a lista: C2 FB 40 [n] + n x [colecao, mascara].</summary>
    /// <param name="player">O jogador.</param>
    public static async ValueTask EnviarEstadoAsync(Player player)
    {
        if (player.SelectedCharacter is null)
        {
            return;
        }

        // C2 FB 40 [n] + n x [colecao, mascara, pedido da peca 0..4] (os pedidos sao deste personagem)
        var todos = await TodosAsync(player).ConfigureAwait(false);
        var lista = Config.Colecoes;
        var b = new byte[6 + (lista.Length * 7)];
        b[0] = 0xC2;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(1), (ushort)b.Length);
        b[3] = 0xFB;
        b[4] = 0x40;
        b[5] = (byte)lista.Length;
        for (var i = 0; i < lista.Length; i++)
        {
            var c = lista[i];
            b[6 + (i * 7)] = (byte)c.Id;
            lock (todos)
            {
                b[7 + (i * 7)] = (byte)todos.GetValueOrDefault(c.Id);
            }

            for (var k = 0; k < 5; k++)
            {
                b[8 + (i * 7) + k] = k < c.Pecas.Length ? (byte)PedidoDe(player.SelectedCharacter.Id, c.Id, k) : (byte)0;
            }
        }

        await EnviarAsync(player, b).ConfigureAwait(false);
    }

    /// <summary>Entrega a peca do slot da mochila. Devolve o erro (null deu certo).</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="slot">O slot da mochila.</param>
    /// <returns>O erro, ou null.</returns>
    public static async ValueTask<string?> EntregarAsync(Player player, byte slot)
    {
        if (player.Inventory is not { } inv || player.SelectedCharacter is null
            || slot < InventoryConstants.EquippableSlotsCount || inv.GetItem(slot) is not { Definition: { } def } item)
        {
            return "Arraste uma peca da mochila pra entregar.";
        }

        var colecao = Config.Colecoes.FirstOrDefault(c => c.Pecas.Any(p => p[0] == def.Group && p[1] == def.Number));
        if (colecao is null)
        {
            return "Essa peca nao faz parte de nenhuma colecao.";
        }

        var peca = Array.FindIndex(colecao.Pecas, p => p[0] == def.Group && p[1] == def.Number);
        var todos = await TodosAsync(player).ConfigureAwait(false);
        int mascara;
        lock (todos)
        {
            mascara = todos.GetValueOrDefault(colecao.Id);
        }

        if ((mascara & (1 << peca)) != 0)
        {
            return $"Essa peca do {colecao.Nome} ja foi entregue.";
        }

        if (Falta(Pedido(player, colecao, peca), item) is { } falta)
        {
            return $"Essa peca nao serve: a colecao pede {falta}.";
        }

        // entregar a peca pedida nao custa zen; sem ela, o carrinho compra (ComprarAsync)
        // tira da mochila e grava antes de marcar: se cair no meio, a peca nao conta duas vezes
        await inv.RemoveItemAsync(item).ConfigureAwait(false);
        await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
        await player.InvokeViewPlugInAsync<IItemRemovedPlugIn>(p => p.RemoveItemAsync(slot)).ConfigureAwait(false);
        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        player.Logger.LogInformation("Colecao: {0} entregou {1} +{2} no {3} (0 zen)", player.Name, def.Name, item.Level, colecao.Nome);
        await MarcarAsync(player, colecao, peca, todos, "Peca entregue").ConfigureAwait(false);
        return null;
    }

    /// <summary>Esquece o estado guardado (testes).</summary>
    /// <param name="personagem">O id do personagem.</param>
    public static void Esquecer(Guid personagem) => Estados.TryRemove(personagem, out _);

    private static void Ligar(Player player, Colecao colecao)
    {
        var ligadas = Ligadas.GetValue(player.Attributes!, _ => new HashSet<int>());
        lock (ligadas)
        {
            if (!ligadas.Add(colecao.Id))
            {
                return;
            }
        }

        foreach (var (alvo, elemento) in Bonus(colecao.Bonus.Tipo, colecao.Bonus.Valor))
        {
            try
            {
                var antes = player.Attributes![alvo];
                player.Attributes.AddElement(elemento, alvo);
                player.Logger.LogInformation("Colecao: {0} ligou {1}: {2} de {3} pra {4}", player.Name, colecao.Nome, alvo.Designation, antes, player.Attributes[alvo]);
            }
            catch (Exception e)
            {
                player.Logger.LogError(e, "Colecao: bonus {0} em {1} falhou", colecao.Nome, alvo);
            }
        }
    }

    // o que a peca nao tem do requisito (null tem tudo)
    private static string? Falta(int[] pedido, Item item)
    {
        if (item.Level < pedido[0])
        {
            return $"+{pedido[0]}";
        }

        var exc = 0;
        foreach (var o in item.ItemOptions.Where(o => o.ItemOption?.OptionType == ItemOptionTypes.Excellent))
        {
            exc |= 1 << (o.ItemOption!.Number - 1);   // o mesmo bit do ItemSerializer
        }

        if ((exc & pedido[1]) != pedido[1])
        {
            return "as opcoes excelentes da dica";
        }

        if (pedido[2] != 0 && !item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Luck))
        {
            return "luck";
        }

        if (pedido[3] > 0 && Adicional(item) < pedido[3])
        {
            return $"adicional +{pedido[3] * 4}";
        }

        return null;
    }

    private static int Adicional(Item item)
        => item.ItemOptions.FirstOrDefault(o => o.ItemOption?.OptionType == ItemOptionTypes.Option && !o.ItemOption.IsFixedOption())?.Level ?? 0;

    private static async ValueTask EnviarAsync(Player player, byte[] b)
    {
        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, b).ConfigureAwait(false);
        }
    }

    private static async ValueTask<Dictionary<int, int>> TodosAsync(Player player)
    {
        var pid = player.SelectedCharacter!.Id;
        if (Estados.TryGetValue(pid, out var r))
        {
            return r;
        }

        r = new Dictionary<int, int>();
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "select colecao, pecas from estudo.colecao where personagem = @p";
        Param(cmd, "p", pid);
        await using (var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false))
        {
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                r[l.GetInt32(0)] = l.GetInt32(1);
            }
        }

        return Estados.GetOrAdd(pid, r);
    }

    private static async ValueTask GravarAsync(Player player, int id, int pecas)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "insert into estudo.colecao (personagem, nome, colecao, pecas) values (@p, @n, @c, @m) "
                          + "on conflict (personagem, colecao) do update set pecas = @m, atualizado_em = now()";
        Param(cmd, "p", player.SelectedCharacter!.Id);
        Param(cmd, "n", player.SelectedCharacter.Name ?? string.Empty);
        Param(cmd, "c", id);
        Param(cmd, "m", pecas);
        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
    }

    private static async ValueTask<DbConnection> AbrirAsync()
    {
        var c = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        c.ConnectionString = BancoJoias.Conexao ?? throw new InvalidOperationException("sem conexao");
        await c.OpenAsync().ConfigureAwait(false);
        if (!_criada)
        {
            await Trava.WaitAsync().ConfigureAwait(false);
            try
            {
                await using var cmd = c.CreateCommand();
                cmd.CommandText = """
                    create schema if not exists estudo;
                    create table if not exists estudo.colecao (
                        personagem uuid not null, nome text not null default '', colecao int not null,
                        pecas int not null default 0, atualizado_em timestamptz not null default now(),
                        primary key (personagem, colecao));
                    """;
                await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
                _criada = true;
            }
            finally
            {
                Trava.Release();
            }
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

    private static Dados Ler()
    {
        var arquivo = Path.Combine(AppContext.BaseDirectory, "colecoes.json");
        if (!File.Exists(arquivo))
        {
            return new Dados();
        }

        return JsonSerializer.Deserialize<Dados>(File.ReadAllText(arquivo), new JsonSerializerOptions { PropertyNameCaseInsensitive = true }) ?? new Dados();
    }

    /// <summary>O colecoes.json.</summary>
    public sealed class Dados
    {
        /// <summary>Gets or sets o que soma no fator do preco (nivel, excelente, ancient, adicional).</summary>
        public Dictionary<string, double> Fator { get; set; } = new();

        /// <summary>Gets or sets o nome e a unidade de cada tipo de bonus.</summary>
        public Dictionary<string, string[]> Tipos { get; set; } = new();

        /// <summary>Gets or sets os sets.</summary>
        public Colecao[] Colecoes { get; set; } = [];

        /// <summary>Gets or sets os pedidos sorteaveis: [nivel, mascara dos excelentes, luck, adicional].</summary>
        public int[][] Pedidos { get; set; } = [];
    }

    /// <summary>Um set.</summary>
    public sealed class Colecao
    {
        /// <summary>Gets or sets o id (1 a 255).</summary>
        public int Id { get; set; }

        /// <summary>Gets or sets o nome.</summary>
        public string Nome { get; set; } = string.Empty;

        /// <summary>Gets or sets as pecas, [grupo, numero], na ordem da mascara.</summary>
        public int[][] Pecas { get; set; } = [];

        /// <summary>Gets or sets o zen de cada peca, sem o fator.</summary>
        public long Zen { get; set; }

        /// <summary>Gets or sets o requisito da peca.</summary>
        public Requisito Requisito { get; set; } = new();

        /// <summary>Gets or sets o bonus do set completo.</summary>
        public BonusSet Bonus { get; set; } = new();

        /// <summary>Gets a mascara do set completo.</summary>
        public int Cheia => (1 << this.Pecas.Length) - 1;
    }

    /// <summary>O minimo que a peca precisa ter.</summary>
    public sealed class Requisito
    {
        /// <summary>Gets or sets o nivel (+N).</summary>
        public int Nivel { get; set; }

        /// <summary>Gets or sets a value indicating whether precisa de opcao excelente.</summary>
        public bool Excelente { get; set; }

        /// <summary>Gets or sets a value indicating whether precisa de luck.</summary>
        public bool Luck { get; set; }

        /// <summary>Gets or sets a value indicating whether precisa de skill.</summary>
        public bool Skill { get; set; }

        /// <summary>Gets or sets o nivel minimo da opcao adicional (1 = +4).</summary>
        public int Adicional { get; set; }
    }

    /// <summary>O bonus de um set.</summary>
    public sealed class BonusSet
    {
        /// <summary>Gets or sets o tipo (vel, hp, def, dano, sd, reducao, exc, ignora, reflete, duplo).</summary>
        public string Tipo { get; set; } = string.Empty;

        /// <summary>Gets or sets o valor.</summary>
        public float Valor { get; set; }
    }
}

/// <summary>Liga o bonus das colecoes quando o personagem entra no mundo.</summary>
[PlugIn]
[Display(Name = "Colecoes", Description = "Bonus dos sets entregues na colecao (estudo, 12/11/2026).")]
[Guid("7D2E9B41-3C6A-4F58-A1E0-5B8C2D4F6A17")]
public sealed class ColecoesEntradaPlugIn : IPlayerStateChangedPlugIn
{
    /// <inheritdoc />
    public async ValueTask PlayerStateChangedAsync(Player player, State previousState, State currentState)
    {
        if (currentState != PlayerState.EnteredWorld)
        {
            return;
        }

        try
        {
            await Colecoes.AplicarAsync(player).ConfigureAwait(false);
        }
        catch (Exception e)
        {
            player.Logger.LogError(e, "Colecao: bonus nao ligou ao entrar");
        }
    }
}
