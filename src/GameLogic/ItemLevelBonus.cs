// <copyright file="ItemLevelBonus.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>
/// The extra bonus of this server for items at +13, +14 and +15 (one more for each level, cumulative), by item type.
/// The client shows the same table in red (godot/scripts/dica_item.gd, BONUS_NIVEL).
/// </summary>
public static class ItemLevelBonus
{
    private static readonly Dictionary<Kind, (AttributeDefinition Attribute, float Value, AggregateType Aggregate)[][]> Table = new()
    {
        [Kind.Gloves] = [[Hp(600)], [Def(500)], [(Stats.DamageReflection, 0.03f, AggregateType.AddRaw)]],
        [Kind.Boots] = [[Def(300)], AllStats(200), Damage(4)],
        [Kind.Pants] = [[Chance(Stats.ExcellentDamageChance, 4)], [Chance(Stats.DoubleDamageChance, 1)], [Chance(Stats.DefenseIgnoreChance, 1)]],
        [Kind.Armor] = [[(Stats.AttackSpeedAny, 40, AggregateType.AddRaw)], [Chance(Stats.CriticalDamageChance, 5)], [Reduction(2)]],
        [Kind.Helm] = [[Hp(600)], [Def(500)], [(Stats.MaximumShield, 1.08f, AggregateType.Multiplicate)]],
        [Kind.Shield] = [[Chance(Stats.CriticalDamageResistanceChance, 10)], [Chance(Stats.ExcellentDamageResistanceChance, 10)], [Chance(Stats.FullyReflectDamageAfterHitChance, 2)]],
        [Kind.Weapon] = [[Chance(Stats.ExcellentDamageChance, 5)], [Chance(Stats.DefenseIgnoreChance, 3)], Damage(8)],
        [Kind.Earring] = [[Def(300)], [Chance(Stats.ExcellentDamageChance, 3)], [Reduction(3)]],
        [Kind.Ring] = [[Hp(300)], [Def(300)], [Reduction(2)]],
        [Kind.Pendant] = [[Chance(Stats.ExcellentDamageChance, 2)], [Chance(Stats.DefenseIgnoreChance, 1)], [Chance(Stats.DoubleDamageChance, 1)]],
        [Kind.Wings] = [[Hp(500)], Damage(4), [(Stats.FinalDamageIncreasePvp, 500, AggregateType.AddRaw)]],
    };

    internal enum Kind
    {
        None,
        Gloves,
        Boots,
        Pants,
        Armor,
        Helm,
        Shield,
        Weapon,
        Earring,
        Ring,
        Pendant,
        Wings,
    }

    /// <summary>
    /// Gets the power ups of the +13, +14 and +15 bonus of an equipped item.
    /// </summary>
    /// <param name="item">The item.</param>
    /// <param name="attributeHolder">The attribute holder.</param>
    /// <returns>The power ups; empty below +13.</returns>
    public static IEnumerable<PowerUpWrapper> GetPowerUps(Item item, AttributeSystem attributeHolder)
    {
        if (item.Level < 13 || !Table.TryGetValue(KindOf(item.Definition!), out var levels))
        {
            yield break;
        }

        for (var level = 13; level <= Math.Min((int)item.Level, 15); level++)
        {
            foreach (var (attribute, value, aggregate) in levels[level - 13])
            {
                yield return new PowerUpWrapper(new SimpleElement(value, aggregate), attribute, attributeHolder);
            }
        }
    }

    internal static Kind KindOf(ItemDefinition definition)
    {
        var slots = definition.ItemSlot?.ItemSlots ?? [];
        if (slots.Contains(InventoryConstants.EarringLeftSlot) || slots.Contains(InventoryConstants.EarringRightSlot))
        {
            return Kind.Earring;
        }

        if (slots.Contains(InventoryConstants.WingsSlot))
        {
            return Kind.Wings;
        }

        if (slots.Contains(InventoryConstants.Ring1Slot))
        {
            return Kind.Ring;
        }

        if (slots.Contains(InventoryConstants.PendantSlot))
        {
            return Kind.Pendant;
        }

        return definition.Group switch
        {
            <= 5 => Kind.Weapon, // swords, axes, maces, spears, bows, crossbows and quivers, staffs and books
            6 => Kind.Shield,
            7 => Kind.Helm,
            8 => Kind.Armor,
            9 => Kind.Pants,
            10 => Kind.Gloves,
            11 => Kind.Boots,
            _ => Kind.None,
        };
    }

    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate) Hp(float v) => (Stats.MaximumHealth, v, AggregateType.AddRaw);

    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate) Def(float v) => (Stats.DefenseBase, v, AggregateType.AddRaw);

    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate) Chance(AttributeDefinition a, float percent) => (a, percent / 100f, AggregateType.AddRaw);

    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate) Reduction(float percent) => (Stats.DamageReceiveDecrement, 1f - (percent / 100f), AggregateType.Multiplicate);

    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate)[] AllStats(float v) =>
    [
        (Stats.TotalStrength, v, AggregateType.AddRaw), (Stats.TotalAgility, v, AggregateType.AddRaw),
        (Stats.TotalVitality, v, AggregateType.AddRaw), (Stats.TotalEnergy, v, AggregateType.AddRaw),
        (Stats.TotalLeadership, v, AggregateType.AddRaw),
    ];

    // physical, wizardry and curse damage, so every class gets it
    private static (AttributeDefinition Attribute, float Value, AggregateType Aggregate)[] Damage(float percent) =>
    [
        (Stats.AttackDamageIncrease, 1f + (percent / 100f), AggregateType.Multiplicate),
        (Stats.WizardryAttackDamageIncrease, 1f + (percent / 100f), AggregateType.Multiplicate),
        (Stats.CurseAttackDamageIncrease, 1f + (percent / 100f), AggregateType.Multiplicate),
    ];
}
