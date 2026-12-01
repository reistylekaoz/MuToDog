// <copyright file="ExcellentBonus.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>
/// Excellent Bonus Options (estudo mu-online, pedido do Murilo em 05/11/2026): todo item excelente de arma, escudo
/// ou armadura (elmo a bota) tem 2 status a mais, diferentes, cada um com o seu tier (as chances de
/// <see cref="ExcellentTiers.TierChances"/>). Status: forca, agilidade, vitalidade, energia, comando (so em item que o
/// Dark Lord equipa) e todos os status. Arma e escudo valem o dobro.
/// O item guarda so uma semente (0..2047) no <see cref="Item.PetExperience"/>, bits 4 em diante (os bits 0..3 sao o
/// tier da Box of Kundun); as 2 linhas saem da semente por <see cref="Lines"/>. O cliente Godot recebe a semente nos
/// bits livres do item (ItemSerializer) e faz a mesma conta (godot/scripts/dica_item.gd, bonus_excelente).
/// </summary>
public static class ExcellentBonus
{
    /// <summary>Quantas sementes existem (11 bits).</summary>
    public const int SeedCount = 2048;

    /// <summary>Faixa de cada tier pra um status, sem o dobro da arma e do escudo.</summary>
    public static readonly int[][] StatRange = [[25, 50], [50, 100], [75, 150], [125, 250], [150, 300]];

    /// <summary>Faixa de cada tier pra todos os status.</summary>
    public static readonly int[][] AllStatsRange = [[5, 15], [15, 30], [25, 50], [35, 75], [50, 100]];

    /// <summary>
    /// Os status que a linha pode dar.
    /// </summary>
    public enum Stat
    {
        /// <summary>Forca.</summary>
        Strength,

        /// <summary>Agilidade.</summary>
        Agility,

        /// <summary>Vitalidade.</summary>
        Vitality,

        /// <summary>Energia.</summary>
        Energy,

        /// <summary>Comando (so item do Dark Lord).</summary>
        Command,

        /// <summary>Todos os status (forca, agilidade, vitalidade, energia e comando).</summary>
        AllStats,
    }

    /// <summary>
    /// Se a definicao pode ter os adicionais: arma, escudo ou armadura, sem socket e sem ser pet.
    /// </summary>
    /// <param name="definition">A definicao.</param>
    /// <returns>Se pode.</returns>
    public static bool CanHave(ItemDefinition definition)
        => definition.PetExperienceFormula is null
           && definition.MaximumSockets == 0
           && ItemLevelBonus.KindOf(definition) is ItemLevelBonus.Kind.Weapon or ItemLevelBonus.Kind.Shield
               or ItemLevelBonus.Kind.Helm or ItemLevelBonus.Kind.Armor or ItemLevelBonus.Kind.Pants
               or ItemLevelBonus.Kind.Gloves or ItemLevelBonus.Kind.Boots;

    /// <summary>
    /// Se vale o dobro (arma e escudo).
    /// </summary>
    /// <param name="definition">A definicao.</param>
    /// <returns>Se vale o dobro.</returns>
    public static bool IsDouble(ItemDefinition definition)
        => ItemLevelBonus.KindOf(definition) is ItemLevelBonus.Kind.Weapon or ItemLevelBonus.Kind.Shield;

    /// <summary>
    /// Se o Dark Lord (ou Lord Emperor) equipa: so ai o comando pode vir.
    /// </summary>
    /// <param name="definition">A definicao.</param>
    /// <returns>Se o Dark Lord equipa.</returns>
    public static bool ForDarkLord(ItemDefinition definition)
        => definition.QualifiedCharacters.Any(c => c.Number is 16 or 17);

    /// <summary>
    /// A semente do item, ou null se ele nao tem os adicionais.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <returns>A semente, 0..2047.</returns>
    public static int? SeedOf(Item item)
    {
        if (item.Definition is not { } definition || !CanHave(definition) || !item.IsExcellent())
        {
            return null;
        }

        var stored = item.PetExperience >> 4;
        return stored is >= 1 and <= SeedCount ? stored - 1 : null;
    }

    /// <summary>
    /// Sorteia a semente do item excelente que ainda nao tem (drop, Box of Kundun, Chaos Machine, comando do GM).
    /// </summary>
    /// <param name="item">O item.</param>
    /// <param name="randomizer">O sorteador.</param>
    public static void Roll(Item item, IRandomizer randomizer)
    {
        if (item.Definition is { } definition && CanHave(definition) && item.IsExcellent() && SeedOf(item) is null)
        {
            SetSeed(item, randomizer.NextInt(0, SeedCount));
        }
    }

    /// <summary>
    /// Grava a semente sem mexer no tier da Box of Kundun.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <param name="seed">A semente, 0..2047.</param>
    public static void SetSeed(Item item, int seed) => item.PetExperience = (item.PetExperience & 0xF) | ((seed + 1) << 4);

    /// <summary>
    /// As 2 linhas da semente: status, tier (1..5) e valor.
    /// </summary>
    /// <param name="seed">A semente.</param>
    /// <param name="isDouble">Arma ou escudo.</param>
    /// <param name="forDarkLord">Item que o Dark Lord equipa.</param>
    /// <returns>As 2 linhas.</returns>
    public static (Stat Stat, int Tier, int Value)[] Lines(int seed, bool isDouble, bool forDarkLord)
    {
        var stats = new List<Stat> { Stat.Strength, Stat.Agility, Stat.Vitality, Stat.Energy };
        if (forDarkLord)
        {
            stats.Add(Stat.Command);
        }

        stats.Add(Stat.AllStats);
        var result = new (Stat, int, int)[2];
        for (var k = 0; k < 2; k++)
        {
            var stat = stats[(int)(Hash(seed, k) % (uint)stats.Count)];
            stats.Remove(stat);
            var tier = TierOf(Hash(seed, 2 + k) % 100);
            var range = (stat == Stat.AllStats ? AllStatsRange : StatRange)[tier - 1];
            var (low, high) = isDouble ? (range[0] * 2, range[1] * 2) : (range[0], range[1]);
            result[k] = (stat, tier, low + (int)(Hash(seed, 4 + k) % (uint)(high - low + 1)));
        }

        return result;
    }

    /// <summary>
    /// Os status que o item vestido da.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <param name="attributeHolder">Os atributos do personagem.</param>
    /// <returns>Os power ups.</returns>
    public static IEnumerable<PowerUpWrapper> GetPowerUps(Item item, AttributeSystem attributeHolder)
    {
        if (SeedOf(item) is not { } seed)
        {
            yield break;
        }

        foreach (var (stat, _, value) in Lines(seed, IsDouble(item.Definition!), ForDarkLord(item.Definition!)))
        {
            foreach (var target in Targets(stat))
            {
                yield return new PowerUpWrapper(new SimpleElement(value, AggregateType.AddRaw), target, attributeHolder);
            }
        }
    }

    /// <summary>
    /// O hash que sorteia as linhas; o cliente tem o mesmo (dica_item.gd, _hash_bonus).
    /// </summary>
    /// <param name="seed">A semente.</param>
    /// <param name="index">Qual sorteio.</param>
    /// <returns>O numero.</returns>
    public static uint Hash(int seed, int index)
    {
        unchecked
        {
            var x = ((uint)seed * 0x9E3779B1u) + ((uint)index * 0x85EBCA77u);
            x ^= x >> 15;
            x *= 0x2C1B3C6Du;
            x ^= x >> 12;
            x *= 0x297A2D39u;
            x ^= x >> 15;
            return x;
        }
    }

    private static int TierOf(uint roll)
    {
        var x = (int)roll;
        for (var i = 0; i < ExcellentTiers.TierChances.Length; i++)
        {
            x -= ExcellentTiers.TierChances[i];
            if (x < 0)
            {
                return i + 1;
            }
        }

        return ExcellentTiers.TierChances.Length;
    }

    private static AttributeDefinition[] Targets(Stat stat) => stat switch
    {
        Stat.Strength => [Stats.TotalStrength],
        Stat.Agility => [Stats.TotalAgility],
        Stat.Vitality => [Stats.TotalVitality],
        Stat.Energy => [Stats.TotalEnergy],
        Stat.Command => [Stats.TotalLeadership],
        _ => [Stats.TotalStrength, Stats.TotalAgility, Stats.TotalVitality, Stats.TotalEnergy, Stats.TotalLeadership],
    };
}
