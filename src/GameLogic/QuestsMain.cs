// <copyright file="QuestsMain.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Buffers.Binary;
using System.Collections.Concurrent;
using System.Data.Common;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.IO;
using System.Threading;
using Microsoft.Extensions.Logging;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.Quest;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (11/11/2026, pedido do Murilo, no jeito das Main Quests da MuDream): cada mapa tem uma cadeia de quests de
/// matar monstro, entregue pelo Zoak (NPC 905) daquele mapa. A proxima so libera quando a anterior e entregue; acabou a
/// cadeia, nao tem mais main quest no mapa. Pode ter uma ativa por cadeia ao mesmo tempo (cadeias diferentes juntas).
/// As quests moram no quests_main.json do lado do servidor (ferramentas/quests_main.py gera ele e o do cliente). O estado
/// mora em estudo.quest_main (personagem, cadeia, ativa, feitas, mortes). Conta a morte pra quem matou e pro grupo no
/// mesmo mapa. Pacotes no C1 FB (BancoJoiasHandlerPlugIn): 30 pede o estado, 31 [cadeia] aceita, 32 [cadeia] entrega,
/// 33 [cadeia] abandona. Servidor: C2 FB 30 [n] + n x [cadeia, ativa, feitas, mortes LE32]; C1 FB 31 [cadeia] (abriu o
/// Zoak daquele mapa); C1 FB 32 [cadeia, ativa, mortes LE32] (morte contada).
/// </summary>
public static class QuestsMain
{
    /// <summary>Numero do NPC Zoak.</summary>
    public const short Zoak = 905;

    /// <summary>Distancia maxima do Zoak pra aceitar e entregar.</summary>
    private const double Perto = 12;

    private static readonly ConcurrentDictionary<Guid, Dictionary<int, Estado>> Estados = new();
    private static readonly ConditionalWeakTable<Player, NonPlayerCharacter> ZoakAberto = new();
    private static readonly SemaphoreSlim Trava = new(1, 1);
    private static Dictionary<int, Cadeia>? _cadeias;
    private static bool _criada;

    /// <summary>As cadeias por id (le o quests_main.json uma vez).</summary>
    public static Dictionary<int, Cadeia> Cadeias => _cadeias ??= Ler();

    /// <summary>Jogador falou com o Zoak: manda o estado e abre a conversa da cadeia do mapa.</summary>
    public static async ValueTask AbriuZoakAsync(Player player, NonPlayerCharacter npc)
    {
        ZoakAberto.AddOrUpdate(player, npc);
        var mapa = player.CurrentMap?.Definition.Number ?? -1;
        var cadeia = Cadeias.Values.FirstOrDefault(c => c.Mapas.Contains(mapa));
        await EnviarEstadoAsync(player).ConfigureAwait(false);
        if (cadeia is null)
        {
            await player.ShowBlueMessageAsync("Zoak: nao tenho missoes neste mapa.").ConfigureAwait(false);
            return;
        }

        await EnviarAsync(player, [0xC1, 5, 0xFB, 0x31, (byte)cadeia.Id]).ConfigureAwait(false);
    }

    /// <summary>Aceita a proxima quest da cadeia (perto do Zoak do mapa dela).</summary>
    public static async ValueTask<string?> AceitarAsync(Player player, int id)
    {
        if (!Cadeias.TryGetValue(id, out var cadeia) || !PertoDoZoak(player, cadeia))
        {
            return "Fale com o Zoak deste mapa pra pegar a missao.";
        }

        var e = await EstadoAsync(player, id).ConfigureAwait(false);
        if (e.Ativa > 0)
        {
            return "Voce ja tem uma missao deste mapa. Termine ela antes.";
        }

        if (e.Feitas >= cadeia.Quests.Length)
        {
            return "Voce ja fez todas as missoes deste mapa.";
        }

        e.Ativa = e.Feitas + 1;
        e.Mortes = 0;
        await GravarAsync(player, id, e).ConfigureAwait(false);
        await player.ShowBlueMessageAsync($"Missao aceita: {cadeia.Quests[e.Ativa - 1].Nome}").ConfigureAwait(false);
        return null;
    }

    /// <summary>Entrega a quest ativa (perto do Zoak, com as mortes feitas) e da o premio.</summary>
    public static async ValueTask<string?> EntregarAsync(Player player, int id)
    {
        if (!Cadeias.TryGetValue(id, out var cadeia) || !PertoDoZoak(player, cadeia))
        {
            return "Volte ao Zoak deste mapa pra entregar a missao.";
        }

        var e = await EstadoAsync(player, id).ConfigureAwait(false);
        if (e.Ativa <= 0 || e.Ativa > cadeia.Quests.Length)
        {
            return "Voce nao tem missao deste mapa pra entregar.";
        }

        var q = cadeia.Quests[e.Ativa - 1];
        if (e.Mortes < q.Quantidade)
        {
            return $"Ainda faltam {q.Quantidade - e.Mortes} {q.Monstro}.";
        }

        e.Feitas = e.Ativa;
        e.Ativa = 0;
        e.Mortes = 0;
        await GravarAsync(player, id, e).ConfigureAwait(false);
        if (q.Zen > 0)
        {
            player.TryAddMoney((int)Math.Min(int.MaxValue, q.Zen));
            await player.InvokeViewPlugInAsync<Views.Inventory.IUpdateMoneyPlugIn>(p => p.UpdateMoneyAsync()).ConfigureAwait(false);
        }

        if (q.Pontos > 0 && player.SelectedCharacter is { } personagem)
        {
            personagem.LevelUpPoints += q.Pontos;
            await player.InvokeViewPlugInAsync<ILegacyQuestRewardPlugIn>(p => p.ShowAsync(player, DataModel.Configuration.Quests.QuestRewardType.LevelUpPoints, q.Pontos, null)).ConfigureAwait(false);
        }

        if (q.Exp > 0)
        {
            await player.AddExperienceAsync((int)Math.Min(int.MaxValue, q.Exp), null).ConfigureAwait(false);
        }

        var fim = e.Feitas >= cadeia.Quests.Length ? " Voce terminou as missoes deste mapa!" : string.Empty;
        await player.ShowBlueMessageAsync($"Missao entregue: {q.Nome}.{fim}").ConfigureAwait(false);
        return null;
    }

    /// <summary>Abandona a quest ativa da cadeia (as mortes zeram; pode pegar de novo no Zoak).</summary>
    public static async ValueTask<string?> AbandonarAsync(Player player, int id)
    {
        var e = await EstadoAsync(player, id).ConfigureAwait(false);
        if (e.Ativa <= 0)
        {
            return null;
        }

        e.Ativa = 0;
        e.Mortes = 0;
        await GravarAsync(player, id, e).ConfigureAwait(false);
        await player.ShowBlueMessageAsync("Missao abandonada. Pegue de novo com o Zoak quando quiser.").ConfigureAwait(false);
        return null;
    }

    /// <summary>Manda o estado de todas as cadeias que o personagem ja mexeu.</summary>
    public static async ValueTask EnviarEstadoAsync(Player player)
    {
        if (player.SelectedCharacter is null)
        {
            return;
        }

        var todos = await TodosAsync(player).ConfigureAwait(false);
        var lista = todos.Where(x => Cadeias.ContainsKey(x.Key)).ToList();
        var b = new byte[6 + (lista.Count * 7)];
        b[0] = 0xC2;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(1), (ushort)b.Length);
        b[3] = 0xFB;
        b[4] = 0x30;
        b[5] = (byte)lista.Count;
        var o = 6;
        foreach (var (id, e) in lista)
        {
            b[o] = (byte)id;
            b[o + 1] = (byte)e.Ativa;
            b[o + 2] = (byte)e.Feitas;
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(o + 3), (uint)e.Mortes);
            o += 7;
        }

        await EnviarAsync(player, b).ConfigureAwait(false);
    }

    /// <summary>Conta a morte pra quem matou e pro grupo dele no mesmo mapa.</summary>
    public static async ValueTask MorreuAsync(Monster monstro, Player matador)
    {
        var numero = monstro.Definition.Number;
        if (!Cadeias.Values.Any(c => c.Quests.Any(q => q.MonstroNumero == numero)))
        {
            return;
        }

        var quem = new List<Player> { matador };
        if (matador.Party is { } grupo)
        {
            quem.AddRange(grupo.PartyList.OfType<Player>().Where(p => p != matador && p.CurrentMap == matador.CurrentMap));
        }

        foreach (var p in quem)
        {
            if (p.SelectedCharacter is null)
            {
                continue;
            }

            foreach (var (id, e) in await TodosAsync(p).ConfigureAwait(false))
            {
                if (e.Ativa <= 0 || !Cadeias.TryGetValue(id, out var cadeia) || e.Ativa > cadeia.Quests.Length)
                {
                    continue;
                }

                var q = cadeia.Quests[e.Ativa - 1];
                if (q.MonstroNumero != numero || e.Mortes >= q.Quantidade)
                {
                    continue;
                }

                e.Mortes++;
                await GravarAsync(p, id, e).ConfigureAwait(false);
                var m = new byte[10];
                m[0] = 0xC1;
                m[1] = 10;
                m[2] = 0xFB;
                m[3] = 0x32;
                m[4] = (byte)id;
                m[5] = (byte)e.Ativa;
                BinaryPrimitives.WriteUInt32LittleEndian(m.AsSpan(6), (uint)e.Mortes);
                await EnviarAsync(p, m).ConfigureAwait(false);
                if (e.Mortes == q.Quantidade)
                {
                    await p.ShowBlueMessageAsync($"Missao completa: {q.Nome}. Volte ao Zoak de {cadeia.Nome} pra receber.").ConfigureAwait(false);
                }
            }
        }
    }

    /// <summary>Esquece o cache do personagem (saiu do jogo).</summary>
    public static void Esquecer(Guid personagem) => Estados.TryRemove(personagem, out _);

    private static bool PertoDoZoak(Player player, Cadeia cadeia)
    {
        return ZoakAberto.TryGetValue(player, out var npc)
               && npc.CurrentMap == player.CurrentMap
               && cadeia.Mapas.Contains(player.CurrentMap?.Definition.Number ?? -1)
               && player.GetDistanceTo(npc) <= Perto;
    }

    private static async ValueTask EnviarAsync(Player player, byte[] b)
    {
        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, b).ConfigureAwait(false);
        }
    }

    private static async ValueTask<Estado> EstadoAsync(Player player, int id)
    {
        var todos = await TodosAsync(player).ConfigureAwait(false);
        lock (todos)
        {
            if (!todos.TryGetValue(id, out var e))
            {
                e = new Estado();
                todos[id] = e;
            }

            return e;
        }
    }

    private static async ValueTask<Dictionary<int, Estado>> TodosAsync(Player player)
    {
        var pid = player.SelectedCharacter!.Id;
        if (Estados.TryGetValue(pid, out var r))
        {
            return r;
        }

        r = new Dictionary<int, Estado>();
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "select cadeia, ativa, feitas, mortes from estudo.quest_main where personagem = @p";
        Param(cmd, "p", pid);
        await using (var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false))
        {
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                r[l.GetInt32(0)] = new Estado { Ativa = l.GetInt32(1), Feitas = l.GetInt32(2), Mortes = l.GetInt32(3) };
            }
        }

        return Estados.GetOrAdd(pid, r);
    }

    private static async ValueTask GravarAsync(Player player, int id, Estado e)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "insert into estudo.quest_main (personagem, nome, cadeia, ativa, feitas, mortes) values (@p, @n, @c, @a, @f, @m) "
                          + "on conflict (personagem, cadeia) do update set ativa = @a, feitas = @f, mortes = @m, atualizado_em = now()";
        Param(cmd, "p", player.SelectedCharacter!.Id);
        Param(cmd, "n", player.SelectedCharacter.Name ?? string.Empty);
        Param(cmd, "c", id);
        Param(cmd, "a", e.Ativa);
        Param(cmd, "f", e.Feitas);
        Param(cmd, "m", e.Mortes);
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
                    create table if not exists estudo.quest_main (
                        personagem uuid not null, nome text not null default '', cadeia int not null,
                        ativa int not null default 0, feitas int not null default 0, mortes int not null default 0,
                        atualizado_em timestamptz not null default now(),
                        primary key (personagem, cadeia));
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

    private static Dictionary<int, Cadeia> Ler()
    {
        var arquivo = Path.Combine(AppContext.BaseDirectory, "quests_main.json");
        if (!File.Exists(arquivo))
        {
            return new Dictionary<int, Cadeia>();
        }

        var lista = JsonSerializer.Deserialize<Cadeia[]>(File.ReadAllText(arquivo), new JsonSerializerOptions { PropertyNameCaseInsensitive = true }) ?? [];
        return lista.ToDictionary(c => c.Id);
    }

    /// <summary>Uma cadeia de quests (um mapa, ou mais de um que dividem a mesma).</summary>
    public sealed class Cadeia
    {
        /// <summary>Gets or sets o id (1 a 255).</summary>
        public int Id { get; set; }

        /// <summary>Gets or sets o nome do mapa.</summary>
        public string Nome { get; set; } = string.Empty;

        /// <summary>Gets or sets os numeros dos mapas onde o Zoak entrega esta cadeia.</summary>
        public short[] Mapas { get; set; } = [];

        /// <summary>Gets or sets as quests, em ordem.</summary>
        public Quest[] Quests { get; set; } = [];
    }

    /// <summary>Uma quest: matar N de um monstro.</summary>
    public sealed class Quest
    {
        /// <summary>Gets or sets o nome.</summary>
        public string Nome { get; set; } = string.Empty;

        /// <summary>Gets or sets o nome do monstro.</summary>
        public string Monstro { get; set; } = string.Empty;

        /// <summary>Gets or sets o numero do monstro.</summary>
        public short MonstroNumero { get; set; }

        /// <summary>Gets or sets quantos matar.</summary>
        public int Quantidade { get; set; }

        /// <summary>Gets or sets a experiencia do premio.</summary>
        public long Exp { get; set; }

        /// <summary>Gets or sets o zen do premio.</summary>
        public long Zen { get; set; }

        /// <summary>Gets or sets os pontos de atributo do premio.</summary>
        public int Pontos { get; set; }
    }

    private sealed class Estado
    {
        public int Ativa { get; set; }

        public int Feitas { get; set; }

        public int Mortes { get; set; }
    }
}

/// <summary>Conversa com o Zoak (QuestsMain).</summary>
[PlugIn]
[Guid("6D2B8F31-4A7C-4E19-9C55-0B3E7A1D2F90")]
public sealed class ZoakTalkPlugIn : IPlayerTalkToNpcPlugIn
{
    /// <inheritdoc />
    public async ValueTask PlayerTalksToNpcAsync(Player player, NonPlayerCharacter npc, NpcTalkEventArgs eventArgs)
    {
        if (npc.Definition.Number != QuestsMain.Zoak)
        {
            return;
        }

        eventArgs.HasBeenHandled = true;
        await QuestsMain.AbriuZoakAsync(player, npc).ConfigureAwait(false);
    }
}

/// <summary>Conta as mortes das main quests (QuestsMain).</summary>
[PlugIn]
[Guid("A41E7C02-93D5-4B6F-8E21-5C0F9B3A7D64")]
public sealed class QuestsMainMortePlugIn : IAttackableGotKilledPlugIn
{
    /// <inheritdoc />
    public async ValueTask AttackableGotKilledAsync(IAttackable killed, IAttacker? killer)
    {
        if (killed is not Monster monstro)
        {
            return;
        }

        var jogador = killer as Player ?? (killer as Monster)?.SummonedBy;
        if (jogador is null)
        {
            return;
        }

        try
        {
            await QuestsMain.MorreuAsync(monstro, jogador).ConfigureAwait(false);
        }
        catch (Exception e)
        {
            jogador.Logger.LogError(e, "Main quest: contar morte falhou");
        }
    }
}
