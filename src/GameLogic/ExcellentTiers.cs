// <copyright file="ExcellentTiers.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>
/// Tiers dos adicionais excelentes e das opcoes de asa (estudo mu-online, aprovado pelo Murilo em 04/11/2026):
/// 1 Comum, 2 Incomum, 3 Raro, 4 Epico, 5 Lendario. O tier de cada linha fica no <see cref="ItemOptionLink.Level"/>;
/// fora de 1..5 (itens de antes dos tiers) vale Raro. O cliente Godot tem a mesma tabela em
/// godot/dados/tiers_excelentes.json, e o tier vai pro cliente nos bytes 8..10 do item (ItemSerializer).
/// </summary>
public static class ExcellentTiers
{
    /// <summary>O tier dos itens de antes.</summary>
    public const byte Rare = 3;

    /// <summary>Linhas no drop: no maximo 3 (a 4a so pela Jewel of Excellent).</summary>
    public const int MaximumDroppedLines = 3;

    /// <summary>Linhas no item: no maximo 4, a 4a so pela Jewel of Excellent (14,156).</summary>
    public const int MaximumLines = 4;

    /// <summary>Chance de cada tier por linha, em %: Comum, Incomum, Raro, Epico, Lendario.</summary>
    public static readonly int[] TierChances = { 50, 28, 15, 6, 1 };

    /// <summary>Chance de o item cair com 1, 2 ou 3 linhas, em %.</summary>
    public static readonly int[] LineCountChances = { 70, 25, 5 };

    private static readonly Dictionary<AttributeDefinition, (Kind Kind, float[] Values)> Excellent = new()
    {
        { Stats.ManaAfterMonsterKillMultiplier, (Kind.Divisor, new[] { 16f, 12, 8, 6, 4 }) },
        { Stats.HealthAfterMonsterKillMultiplier, (Kind.Divisor, new[] { 16f, 12, 8, 6, 4 }) },
        { Stats.AttackSpeedAny, (Kind.Add, new[] { 15f, 20, 25, 30, 40 }) },
        { Stats.PhysicalBaseDmgIncrease, (Kind.PercentMultiplicate, new[] { 5f, 6, 7, 8, 10 }) },
        { Stats.WizardryBaseDmgIncrease, (Kind.PercentMultiplicate, new[] { 5f, 6, 7, 8, 10 }) },
        { Stats.PhysicalBaseDmg, (Kind.LevelDivisor, new[] { 40f, 30, 20, 15, 10 }) },
        { Stats.WizardryBaseDmg, (Kind.LevelDivisor, new[] { 40f, 30, 20, 15, 10 }) },
        { Stats.ExcellentDamageChance, (Kind.Percent, new[] { 5f, 6, 7, 8, 10 }) },
        { Stats.MoneyAmountRate, (Kind.PercentMultiplicate, new[] { 5f, 10, 15, 20, 25 }) },
        { Stats.DefenseRatePvm, (Kind.PercentMultiplicate, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.DamageReflection, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.ArmorDamageDecrease, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.MaximumMana, (Kind.PercentMultiplicate, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.MaximumHealth, (Kind.PercentMultiplicate, new[] { 1f, 2, 3, 4, 5 }) },
    };

    private static readonly Dictionary<AttributeDefinition, (Kind Kind, float[] Values)> Wing = new()
    {
        { Stats.MaximumHealth, (Kind.AddPlusItemLevel, new[] { 25f, 50, 75, 100, 125 }) },
        { Stats.MaximumMana, (Kind.AddPlusItemLevel, new[] { 25f, 50, 75, 100, 125 }) },
        { Stats.TotalLeadership, (Kind.AddPlusItemLevel, new[] { 5f, 10, 15, 20, 25 }) },
        { Stats.DefenseIgnoreChance, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.FullyReflectDamageAfterHitChance, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.FullyRecoverHealthAfterHitChance, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
        { Stats.FullyRecoverManaAfterHitChance, (Kind.Percent, new[] { 1f, 2, 3, 4, 5 }) },
    };

    private enum Kind
    {
        /// <summary>Soma o numero.</summary>
        Add,

        /// <summary>Soma numero / 100 (chance).</summary>
        Percent,

        /// <summary>Multiplica por 1 + numero / 100.</summary>
        PercentMultiplicate,

        /// <summary>Soma 1 / numero (vida e mana ao matar).</summary>
        Divisor,

        /// <summary>Soma o nivel total / numero.</summary>
        LevelDivisor,

        /// <summary>Soma o numero + 5 por nivel do item (asas e capa).</summary>
        AddPlusItemLevel,
    }

    /// <summary>
    /// As linhas excelentes do item.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <returns>As linhas.</returns>
    public static IEnumerable<ItemOptionLink> ExcellentLines(Item item)
        => item.ItemOptions.Where(o => object.Equals(o.ItemOption?.OptionType, ItemOptionTypes.Excellent));

    /// <summary>
    /// As opcoes excelentes que o item pode ganhar e ainda nao tem (Jewel of Excellent e Jewel of Corruption),
    /// ou null quando o item nao tem opcao excelente.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <returns>As opcoes livres.</returns>
    public static IList<IncreasableItemOption>? FreeExcellentOptions(Item item)
        => item.Definition?.PossibleItemOptions
            .FirstOrDefault(o => o.PossibleOptions.Any(p => object.Equals(p.OptionType, ItemOptionTypes.Excellent)))?
            .PossibleOptions
            .Where(p => object.Equals(p.OptionType, ItemOptionTypes.Excellent) && item.ItemOptions.All(o => !object.Equals(o.ItemOption, p)))
            .ToList();

    /// <summary>
    /// O tier da linha: 1..5, ou Raro pros itens de antes.
    /// </summary>
    /// <param name="link">A linha do item.</param>
    /// <returns>O tier.</returns>
    public static byte TierOf(ItemOptionLink link) => link.Level is >= 1 and <= 5 ? (byte)link.Level : Rare;

    /// <summary>
    /// Se a opcao tem tier (excelente ou opcao de asa).
    /// </summary>
    /// <param name="option">A opcao.</param>
    /// <returns>Se tem tier.</returns>
    public static bool HasTier(IncreasableItemOption? option)
        => option?.PowerUpDefinition?.TargetAttribute is { } target
           && ((option.OptionType == ItemOptionTypes.Excellent && Excellent.ContainsKey(target))
               || (option.OptionType == ItemOptionTypes.Wing && Wing.ContainsKey(target)));

    /// <summary>
    /// Sorteia o tier de uma linha nova.
    /// </summary>
    /// <param name="randomizer">O sorteador.</param>
    /// <returns>O tier, 1..5.</returns>
    public static byte RollTier(IRandomizer randomizer) => (byte)(Roll(randomizer, TierChances) + 1);

    /// <summary>
    /// Sorteia quantas linhas o item cai (1..3).
    /// </summary>
    /// <param name="randomizer">O sorteador.</param>
    /// <returns>A quantidade.</returns>
    public static int RollLineCount(IRandomizer randomizer) => Roll(randomizer, LineCountChances) + 1;

    /// <summary>
    /// Os power ups da linha no tier dela, ou null quando a opcao nao tem tier.
    /// </summary>
    /// <param name="link">A linha.</param>
    /// <param name="item">O item.</param>
    /// <param name="attributeHolder">Os atributos do personagem.</param>
    /// <returns>Os power ups.</returns>
    public static IReadOnlyList<PowerUpWrapper>? CreatePowerUps(ItemOptionLink link, Item item, AttributeSystem attributeHolder)
    {
        var option = link.ItemOption;
        if (!HasTier(option))
        {
            return null;
        }

        var target = option!.PowerUpDefinition!.TargetAttribute!;
        var (kind, values) = option.OptionType == ItemOptionTypes.Wing ? Wing[target] : Excellent[target];
        var v = values[TierOf(link) - 1];

        // as mesmas excecoes do ItemPowerUpFactory pras opcoes excelentes de dano
        AggregateType? aggregateOverride = null;
        if (option.OptionType == ItemOptionTypes.Excellent)
        {
            if (item.ItemSlot == InventoryConstants.PendantSlot && target == Stats.PhysicalBaseDmg)
            {
                aggregateOverride = AggregateType.AddFinal;
            }
            else if (target == Stats.PhysicalBaseDmgIncrease
                     && item.Definition!.BasePowerUpAttributes.Any(pu => pu.TargetAttribute == Stats.DoubleWieldWeaponCount))
            {
                aggregateOverride = AggregateType.AddRaw;
            }
        }

        if (kind == Kind.LevelDivisor)
        {
            var relationship = new AttributeRelationship(target, 1f / v, Stats.TotalLevel);
            return new[] { new PowerUpWrapper(attributeHolder.CreateRelatedAttribute(relationship, attributeHolder, AggregateType.AddRaw), target, attributeHolder, aggregateOverride) };
        }

        var element = kind switch
        {
            Kind.Add => new SimpleElement(v, AggregateType.AddRaw),
            Kind.Percent => new SimpleElement(v / 100f, AggregateType.AddRaw),
            Kind.PercentMultiplicate => new SimpleElement(1f + (v / 100f), AggregateType.Multiplicate),
            Kind.Divisor => new SimpleElement(1f / v, AggregateType.AddRaw),
            Kind.AddPlusItemLevel => new SimpleElement(v + (5f * item.Level), AggregateType.AddRaw),
            _ => throw new ArgumentOutOfRangeException(nameof(link)),
        };
        return new[] { new PowerUpWrapper(element, target, attributeHolder, aggregateOverride) };
    }

    private static int Roll(IRandomizer randomizer, int[] chances)
    {
        var x = randomizer.NextDouble() * chances.Sum();
        for (var i = 0; i < chances.Length; i++)
        {
            x -= chances[i];
            if (x < 0)
            {
                return i;
            }
        }

        return chances.Length - 1;
    }
}
