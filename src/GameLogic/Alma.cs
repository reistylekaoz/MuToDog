// <copyright file="Alma.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Buffers.Binary;
using System.Collections.Concurrent;
using System.Data.Common;
using System.IO;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Threading;
using Microsoft.Extensions.Logging;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Resets;
using MUnique.OpenMU.GameLogic.Views.Inventory;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (12/11/2026, rodada 28, no jeito do SoulSystem.xml da MuDream): cada reset feito da pontos de alma
/// (pontos_por_reset, contando os resets que viraram grand reset). Os pontos vao em 16 elementos (4 arvores de 4), ate
/// 100 em cada; cada ponto soma o bonus do elemento, e aos 40, 70 e 100 pontos liga um bonus extra (vale o maior).
/// Refazer devolve todos os pontos e custa zen ou Jewel of Bless da mochila.
/// Os numeros moram no alma.json do lado do servidor (ferramentas/alma.py gera ele e o do cliente). O estado mora em
/// estudo.alma (personagem, elemento, pontos). Pacotes no C1 FB (BancoJoiasHandlerPlugIn): 50 pede o estado,
/// 51 [elemento, qtd] poe pontos, 52 [modo: 0 zen, 1 joias] refaz. Servidor: C2 FB 50 [total LE16, livres LE16,
/// 16 x pontos].
/// </summary>
public static class Alma
{
    /// <summary>Dano a mais contra monstros (fracao).</summary>
    public static readonly AttributeDefinition DanoPvm = new(new Guid("A1A70001-5E2B-4C11-9D3A-0B7C28E4F101"), "Alma: dano PvM", "estudo");

    /// <summary>Dano excelente a mais (fracao).</summary>
    public static readonly AttributeDefinition ExcDano = new(new Guid("A1A70002-5E2B-4C11-9D3A-0B7C28E4F102"), "Alma: dano excelente", "estudo");

    /// <summary>Dano critico a mais (fracao).</summary>
    public static readonly AttributeDefinition CritDano = new(new Guid("A1A70003-5E2B-4C11-9D3A-0B7C28E4F103"), "Alma: dano critico", "estudo");

    /// <summary>Dano excelente recebido a menos (fracao).</summary>
    public static readonly AttributeDefinition ExcAbsorve = new(new Guid("A1A70004-5E2B-4C11-9D3A-0B7C28E4F104"), "Alma: absorve excelente", "estudo");

    /// <summary>Dano critico recebido a menos (fracao).</summary>
    public static readonly AttributeDefinition CritAbsorve = new(new Guid("A1A70005-5E2B-4C11-9D3A-0B7C28E4F105"), "Alma: absorve critico", "estudo");

    private static readonly ConcurrentDictionary<Guid, int[]> Estados = new();
    private static readonly ConditionalWeakTable<object, List<(AttributeDefinition, IElement)>> Ligados = new();
    private static readonly SemaphoreSlim Trava = new(1, 1);
    private static Dados? _dados;
    private static bool _criada;

    /// <summary>Os elementos e os custos (le o alma.json uma vez).</summary>
    public static Dados Config => _dados ??= Ler();

    /// <summary>Os pontos que o personagem ganhou: pontos_por_reset x (resets + grand resets x resets por grand reset).</summary>
    /// <param name="player">O jogador.</param>
    /// <returns>Os pontos.</returns>
    public static int Total(Player player)
    {
        if (player.Attributes is null)
        {
            return 0;
        }

        var porGrand = player.GameContext.FeaturePlugIns.GetPlugIn<ResetFeaturePlugIn>()?.Configuration?.ResetsForGrandReset ?? 50;
        var resets = (int)player.Attributes[Stats.Resets] + ((int)player.Attributes[Stats.GrandResets] * porGrand);
        return Config.PontosPorReset * resets;
    }

    /// <summary>O bonus de um tipo: em que atributo entra e como.</summary>
    /// <param name="tipo">O tipo (alma.json).</param>
    /// <param name="valor">O valor (numero, ou % quando o tipo e %).</param>
    /// <returns>Os pares atributo e elemento.</returns>
    public static IEnumerable<(AttributeDefinition Alvo, IElement Elemento)> Bonus(string tipo, float valor)
    {
        var pct = valor / 100f;
        switch (tipo)
        {
            case "dano":
                yield return (Stats.BaseDamageBonus, new SimpleElement(valor, AggregateType.AddRaw));
                break;
            case "exc_taxa":
                yield return (Stats.ExcellentDamageChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "exc_dano":
                yield return (ExcDano, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "crit_taxa":
                yield return (Stats.CriticalDamageChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "crit_dano":
                yield return (CritDano, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "pvm":
                yield return (DanoPvm, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "def":
                yield return (Stats.DefenseBase, new SimpleElement(valor, AggregateType.AddRaw));
                break;
            case "reflete":
                yield return (Stats.DamageReflection, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "hp_pct":
                yield return (Stats.MaximumHealth, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "hp":
                yield return (Stats.MaximumHealth, new SimpleElement(valor, AggregateType.AddRaw));
                break;
            case "reducao":
                yield return (Stats.DamageReceiveDecrement, new SimpleElement(1 - pct, AggregateType.Multiplicate));
                break;
            case "resist_exc":
                yield return (Stats.ExcellentDamageResistanceChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "absorve_exc":
                yield return (ExcAbsorve, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "resist_crit":
                yield return (Stats.CriticalDamageResistanceChance, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "absorve_crit":
                yield return (CritAbsorve, new SimpleElement(pct, AggregateType.AddRaw));
                break;
            case "sd":
                yield return (Stats.MaximumShield, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "status":
                foreach (var s in new[] { Stats.TotalStrength, Stats.TotalAgility, Stats.TotalVitality, Stats.TotalEnergy, Stats.TotalLeadership })
                {
                    yield return (s, new SimpleElement(valor, AggregateType.AddRaw));
                }

                break;
            case "zen":
                yield return (Stats.MoneyAmountRate, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "exp":
                yield return (Stats.ExperienceRate, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "exp_master":
                yield return (Stats.MasterExperienceRate, new SimpleElement(1 + pct, AggregateType.Multiplicate));
                break;
            case "regen":
                yield return (Stats.HealthRecoveryMultiplier, new SimpleElement(pct, AggregateType.AddRaw));
                break;
        }
    }

    /// <summary>O que o elemento da com esses pontos: (tipo, valor) do ponto e do maior marco alcancado.</summary>
    /// <param name="e">O elemento.</param>
    /// <param name="pontos">Os pontos nele.</param>
    /// <returns>Os pares tipo e valor.</returns>
    public static IEnumerable<(string Tipo, float Valor)> Efeito(Elemento e, int pontos)
    {
        if (pontos <= 0)
        {
            yield break;
        }

        yield return (e.Tipo, (float)(e.PorPonto * pontos));
        if (e.Marcos.LastOrDefault(m => pontos >= (int)m[0].GetDouble()) is { } alcancado)
        {
            yield return (alcancado[1].GetString() ?? string.Empty, (float)alcancado[2].GetDouble());
        }
    }

    /// <summary>O dano depois da alma (chamado no CalculateDamageAsync, depois do AttackDamageIncrease).</summary>
    /// <param name="attacker">Quem bate.</param>
    /// <param name="defender">Quem apanha.</param>
    /// <param name="dmg">O dano.</param>
    /// <param name="isPvp">Se e jogador contra jogador.</param>
    /// <param name="atributos">Excelente ou critico.</param>
    /// <returns>O dano novo.</returns>
    public static int AjustarDano(IAttacker attacker, IAttackable defender, int dmg, bool isPvp, DamageAttributes atributos)
    {
        if (dmg <= 0)
        {
            return dmg;
        }

        double f = 1;
        var aPlayer = attacker is Player;
        var dPlayer = defender is Player;
        if (aPlayer && !isPvp)
        {
            f *= 1 + attacker.Attributes[DanoPvm];
        }

        if ((atributos & DamageAttributes.Excellent) != 0)
        {
            f *= (1 + (aPlayer ? attacker.Attributes[ExcDano] : 0)) * (1 - Math.Min(0.9, dPlayer ? defender.Attributes[ExcAbsorve] : 0));
        }
        else if ((atributos & DamageAttributes.Critical) != 0)
        {
            f *= (1 + (aPlayer ? attacker.Attributes[CritDano] : 0)) * (1 - Math.Min(0.9, dPlayer ? defender.Attributes[CritAbsorve] : 0));
        }

        return f == 1 ? dmg : (int)(dmg * f);
    }

    /// <summary>Liga os bonus ao entrar no mundo (o banco manda).</summary>
    /// <param name="player">O jogador.</param>
    public static async ValueTask AplicarAsync(Player player)
    {
        if (player.SelectedCharacter is null || player.Attributes is null)
        {
            return;
        }

        Estados.TryRemove(player.SelectedCharacter.Id, out _);
        var pontos = await PontosAsync(player).ConfigureAwait(false);
        Religar(player, pontos);
    }

    /// <summary>Manda o estado: C2 FB 50 [total LE16, livres LE16, 16 x pontos].</summary>
    /// <param name="player">O jogador.</param>
    public static async ValueTask EnviarEstadoAsync(Player player)
    {
        if (player.SelectedCharacter is null)
        {
            return;
        }

        var pontos = await PontosAsync(player).ConfigureAwait(false);
        var n = Config.Elementos.Length;
        var b = new byte[9 + n];
        b[0] = 0xC2;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(1), (ushort)b.Length);
        b[3] = 0xFB;
        b[4] = 0x50;
        var total = Total(player);
        int usados;
        lock (pontos)
        {
            usados = pontos.Sum();
            for (var i = 0; i < n; i++)
            {
                b[9 + i] = (byte)pontos[i];
            }
        }

        BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(5), (ushort)Math.Min(total, ushort.MaxValue));
        BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(7), (ushort)Math.Clamp(total - usados, 0, ushort.MaxValue));
        await EnviarAsync(player, b).ConfigureAwait(false);
    }

    /// <summary>Poe pontos num elemento. Devolve o erro (null deu certo).</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="elemento">O elemento (0 a 15).</param>
    /// <param name="qtd">Quantos pontos.</param>
    /// <returns>O erro, ou null.</returns>
    public static async ValueTask<string?> PorAsync(Player player, int elemento, int qtd)
    {
        if (player.SelectedCharacter is null || elemento < 0 || elemento >= Config.Elementos.Length || qtd < 1)
        {
            return "Elemento da alma errado.";
        }

        var e = Config.Elementos[elemento];
        var pontos = await PontosAsync(player).ConfigureAwait(false);
        int novo;
        lock (pontos)
        {
            var livres = Total(player) - pontos.Sum();
            if (livres <= 0)
            {
                return "Sem pontos de alma livres: cada reset da " + Config.PontosPorReset + ".";
            }

            if (pontos[elemento] >= Config.Maximo)
            {
                return $"{e.Nome} ja esta no maximo ({Config.Maximo}).";
            }

            novo = Math.Min(Config.Maximo, pontos[elemento] + Math.Min(qtd, livres));
            pontos[elemento] = novo;
        }

        await GravarAsync(player, elemento, novo).ConfigureAwait(false);
        Religar(player, pontos);
        player.Logger.LogInformation("Alma: {0} poe {1} em {2}: {3} pontos", player.Name, qtd, e.Nome, novo);
        return null;
    }

    /// <summary>Devolve todos os pontos, pagando. Devolve o erro (null deu certo).</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="joias">Paga com Jewel of Bless da mochila (senao, zen).</param>
    /// <returns>O erro, ou null.</returns>
    public static async ValueTask<string?> RefazerAsync(Player player, bool joias)
    {
        if (player.SelectedCharacter is null || player.Inventory is not { } inv)
        {
            return "Personagem fora do jogo.";
        }

        var pontos = await PontosAsync(player).ConfigureAwait(false);
        lock (pontos)
        {
            if (pontos.Sum() == 0)
            {
                return "Nao ha pontos de alma pra devolver.";
            }
        }

        var r = Config.Refazer;
        if (joias)
        {
            var pilhas = inv.Items.Where(i => i.ItemSlot >= InventoryConstants.EquippableSlotsCount
                                              && i.Definition?.Group == r.Joia[0] && i.Definition.Number == r.Joia[1]).ToList();
            var tem = pilhas.Sum(i => Math.Max(1, (int)i.Durability));
            if (tem < r.Joias)
            {
                return $"Refazer pede {r.Joias} Jewel of Bless na mochila (tem {tem}).";
            }

            var falta = r.Joias;
            foreach (var item in pilhas)
            {
                var qtd = Math.Max(1, (int)item.Durability);
                if (qtd > falta)
                {
                    item.Durability = qtd - falta;
                    await player.InvokeViewPlugInAsync<IItemDurabilityChangedPlugIn>(p => p.ItemDurabilityChangedAsync(item, false)).ConfigureAwait(false);
                    falta = 0;
                }
                else
                {
                    var slot = item.ItemSlot;
                    await inv.RemoveItemAsync(item).ConfigureAwait(false);
                    await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
                    await player.InvokeViewPlugInAsync<IItemRemovedPlugIn>(p => p.RemoveItemAsync(slot)).ConfigureAwait(false);
                    falta -= qtd;
                }

                if (falta == 0)
                {
                    break;
                }
            }
        }
        else
        {
            if (!player.TryRemoveMoney((int)Math.Min(int.MaxValue, r.Zen)))
            {
                return $"Zen insuficiente: refazer custa {r.Zen:N0}.";
            }

            await player.InvokeViewPlugInAsync<IUpdateMoneyPlugIn>(p => p.UpdateMoneyAsync()).ConfigureAwait(false);
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        lock (pontos)
        {
            Array.Clear(pontos);
        }

        await using (var c = await AbrirAsync().ConfigureAwait(false))
        {
            await using var cmd = c.CreateCommand();
            cmd.CommandText = "delete from estudo.alma where personagem = @p";
            Param(cmd, "p", player.SelectedCharacter.Id);
            await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
        }

        Religar(player, pontos);
        player.Logger.LogInformation("Alma: {0} refez a alma ({1})", player.Name, joias ? $"{r.Joias} joias" : $"{r.Zen} zen");
        await player.ShowBlueMessageAsync("Alma refeita: todos os pontos estao livres de novo.").ConfigureAwait(false);
        return null;
    }

    /// <summary>Esquece o estado guardado (testes).</summary>
    /// <param name="personagem">O id do personagem.</param>
    public static void Esquecer(Guid personagem) => Estados.TryRemove(personagem, out _);

    // tira tudo que a alma pos e poe de novo pelos pontos de agora
    private static void Religar(Player player, int[] pontos)
    {
        if (player.Attributes is not { } attrs)
        {
            return;
        }

        var ligados = Ligados.GetValue(attrs, _ => new List<(AttributeDefinition, IElement)>());
        lock (ligados)
        {
            foreach (var (alvo, el) in ligados)
            {
                attrs.RemoveElement(el, alvo);
            }

            ligados.Clear();
            int[] copia;
            lock (pontos)
            {
                copia = (int[])pontos.Clone();
            }

            for (var i = 0; i < Config.Elementos.Length && i < copia.Length; i++)
            {
                foreach (var (tipo, valor) in Efeito(Config.Elementos[i], copia[i]))
                {
                    foreach (var (alvo, el) in Bonus(tipo, valor))
                    {
                        try
                        {
                            attrs.AddElement(el, alvo);
                            ligados.Add((alvo, el));
                        }
                        catch (Exception ex)
                        {
                            player.Logger.LogError(ex, "Alma: {0} em {1} falhou", tipo, alvo);
                        }
                    }
                }
            }

            player.Logger.LogInformation("Alma: {0} com {1} pontos em uso, {2} bonus ligados (dano base +{3}, vida max {4})", player.Name, copia.Sum(), ligados.Count, attrs[Stats.BaseDamageBonus], attrs[Stats.MaximumHealth]);
        }
    }

    private static async ValueTask EnviarAsync(Player player, byte[] b)
    {
        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, b).ConfigureAwait(false);
        }
    }

    private static async ValueTask<int[]> PontosAsync(Player player)
    {
        var pid = player.SelectedCharacter!.Id;
        if (Estados.TryGetValue(pid, out var r))
        {
            return r;
        }

        r = new int[Config.Elementos.Length];
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "select elemento, pontos from estudo.alma where personagem = @p";
        Param(cmd, "p", pid);
        await using (var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false))
        {
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                var e = l.GetInt32(0);
                if (e >= 0 && e < r.Length)
                {
                    r[e] = Math.Clamp(l.GetInt32(1), 0, Config.Maximo);
                }
            }
        }

        return Estados.GetOrAdd(pid, r);
    }

    private static async ValueTask GravarAsync(Player player, int elemento, int pontos)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "insert into estudo.alma (personagem, nome, elemento, pontos) values (@p, @n, @e, @v) "
                          + "on conflict (personagem, elemento) do update set pontos = @v, atualizado_em = now()";
        Param(cmd, "p", player.SelectedCharacter!.Id);
        Param(cmd, "n", player.SelectedCharacter.Name ?? string.Empty);
        Param(cmd, "e", elemento);
        Param(cmd, "v", pontos);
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
                    create table if not exists estudo.alma (
                        personagem uuid not null, nome text not null default '', elemento int not null,
                        pontos int not null default 0, atualizado_em timestamptz not null default now(),
                        primary key (personagem, elemento));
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
        var arquivo = Path.Combine(AppContext.BaseDirectory, "alma.json");
        if (!File.Exists(arquivo))
        {
            return new Dados();
        }

        var o = new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower, PropertyNameCaseInsensitive = true };
        return JsonSerializer.Deserialize<Dados>(File.ReadAllText(arquivo), o) ?? new Dados();
    }

    /// <summary>O alma.json.</summary>
    public sealed class Dados
    {
        /// <summary>Gets or sets os pontos por reset.</summary>
        public int PontosPorReset { get; set; } = 10;

        /// <summary>Gets or sets o maximo de pontos num elemento.</summary>
        public int Maximo { get; set; } = 100;

        /// <summary>Gets or sets o custo de refazer.</summary>
        public Custo Refazer { get; set; } = new();

        /// <summary>Gets or sets o nome e a unidade de cada tipo.</summary>
        public Dictionary<string, string[]> Tipos { get; set; } = new();

        /// <summary>Gets or sets os elementos, na ordem do id.</summary>
        public Elemento[] Elementos { get; set; } = [];
    }

    /// <summary>O custo de refazer.</summary>
    public sealed class Custo
    {
        /// <summary>Gets or sets o zen.</summary>
        public long Zen { get; set; } = 100000000;

        /// <summary>Gets or sets a joia [grupo, numero].</summary>
        public int[] Joia { get; set; } = [14, 13];

        /// <summary>Gets or sets quantas joias.</summary>
        public int Joias { get; set; } = 10;
    }

    /// <summary>Um elemento.</summary>
    public sealed class Elemento
    {
        /// <summary>Gets or sets o id (0 a 15).</summary>
        public int Id { get; set; }

        /// <summary>Gets or sets o nome.</summary>
        public string Nome { get; set; } = string.Empty;

        /// <summary>Gets or sets o tipo do bonus por ponto.</summary>
        public string Tipo { get; set; } = string.Empty;

        /// <summary>Gets or sets o valor por ponto.</summary>
        public double PorPonto { get; set; }

        /// <summary>Gets or sets os marcos: [pontos, tipo, valor].</summary>
        public JsonElement[][] Marcos { get; set; } = [];
    }
}

/// <summary>Liga os bonus da alma quando o personagem entra no mundo.</summary>
[PlugIn]
[Display(Name = "Alma", Description = "Bonus dos pontos de alma (estudo, 12/11/2026).")]
[Guid("A1A70010-5E2B-4C11-9D3A-0B7C28E4F110")]
public sealed class AlmaEntradaPlugIn : IPlayerStateChangedPlugIn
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
            await Alma.AplicarAsync(player).ConfigureAwait(false);
        }
        catch (Exception e)
        {
            player.Logger.LogError(e, "Alma: bonus nao ligou ao entrar");
        }
    }
}
