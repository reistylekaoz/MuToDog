// <copyright file="GearScore.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>
/// Gear score of this server (05/11/2026): every equipped item adds its grade score to <see cref="Stats.GearScore"/>,
/// and the total gives a permanent bonus. The same numbers are in the client (dica_item.gd, gear_score), keep both equal.
/// Base score: the item at +0 without options. Grade score: base + level + excellent/wing lines by tier + luck + skill
/// + option level + ancient.
/// Bonus with the coefficient c (0.10): defense and damage +GS * c / 10 %, excellent damage +GS * c * 15,
/// maximum life +GS * c * 40 (1760 of gear score: +17.6 %, +2640, +7040).
/// </summary>
public static class GearScore
{
    /// <summary>
    /// The coefficient of the bonus.
    /// </summary>
    public const float Coefficient = 0.10f;

    private const int LuckScore = 15;

    private const int SkillScore = 10;

    private const int OptionScore = 5;

    private const int AncientScore = 25;

    private static readonly int[] LevelScore = [0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 35, 43, 52, 65, 80, 100];

    private static readonly int[] TierScore = [0, 6, 12, 20, 30, 45];

    private static readonly HashSet<(byte Group, short Number)> Wings1 = [(12, 0), (12, 1), (12, 2), (12, 41)];

    private static readonly HashSet<(byte Group, short Number)> Wings2 = [(12, 3), (12, 4), (12, 5), (12, 6), (12, 42), (12, 49), (13, 30)];

    private static readonly HashSet<(byte Group, short Number)> Wings3 = [(12, 36), (12, 37), (12, 38), (12, 39), (12, 40), (12, 43), (12, 50)];

    /// <summary>
    /// Gets the base score of the item definition, or <c>null</c> if it has no score (jewels, potions, pets).
    /// </summary>
    /// <param name="definition">The item definition.</param>
    /// <returns>The base score.</returns>
    public static int? BaseScore(ItemDefinition definition)
    {
        var kind = ItemLevelBonus.KindOf(definition);
        double value;
        switch (kind)
        {
            case ItemLevelBonus.Kind.Weapon:
                value = (Base(definition, Stats.MinimumPhysBaseDmgByWeapon) + Base(definition, Stats.MaximumPhysBaseDmgByWeapon)) / 2.0;
                if (definition.Group == 5)
                {
                    value = Math.Max(value, Math.Max(Base(definition, Stats.StaffRise), Base(definition, Stats.BookRise)) * 2.0);
                }

                break;
            case ItemLevelBonus.Kind.Shield:
                value = Base(definition, Stats.DefenseShield) * 6.0;
                break;
            case ItemLevelBonus.Kind.Helm or ItemLevelBonus.Kind.Armor or ItemLevelBonus.Kind.Pants or ItemLevelBonus.Kind.Gloves or ItemLevelBonus.Kind.Boots:
                value = Base(definition, Stats.DefenseBase) * 2.5;
                break;
            case ItemLevelBonus.Kind.Wings:
                value = (Base(definition, Stats.DefenseBase) * 2.0) + (60 * Math.Max(WingGeneration(definition), 1));
                break;
            case ItemLevelBonus.Kind.Ring or ItemLevelBonus.Kind.Pendant:
                value = definition.DropLevel * 2.0;
                break;
            case ItemLevelBonus.Kind.Earring:
                value = ((Base(definition, Stats.MinimumPhysBaseDmg) + Base(definition, Stats.MaximumPhysBaseDmg)) / 2.0) + (Base(definition, Stats.DefenseBase) * 2);
                break;
            default:
                return null;
        }

        return (int)Math.Round(value, MidpointRounding.AwayFromZero);
    }

    /// <summary>
    /// Gets the grade score of the item (0 if it has no score).
    /// </summary>
    /// <param name="item">The item.</param>
    /// <returns>The grade score.</returns>
    public static int GradeScore(Item item)
    {
        if (item.Definition is not { } definition || BaseScore(definition) is not { } score)
        {
            return 0;
        }

        score += LevelScore[Math.Clamp((int)item.Level, 0, 15)];
        var generation = ItemLevelBonus.KindOf(definition) == ItemLevelBonus.Kind.Wings ? WingGeneration(definition) : 0;
        if (generation != 1)
        {
            var lines = generation > 0 ? 4 : 6;
            foreach (var link in item.ItemOptions)
            {
                if (link.ItemOption is { } line
                    && (line.OptionType == ItemOptionTypes.Excellent || line.OptionType == ItemOptionTypes.Wing)
                    && line.Number >= 1 && line.Number <= lines)
                {
                    score += TierScore[ExcellentTiers.TierOf(link)];
                }
            }
        }

        if (item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Luck))
        {
            score += LuckScore;
        }

        if (item.HasSkill)
        {
            score += SkillScore;
        }

        var option = item.ItemOptions.FirstOrDefault(o => o.ItemOption?.OptionType == ItemOptionTypes.Option && !o.ItemOption.IsFixedOption());
        score += OptionScore * Math.Clamp(option?.Level ?? 0, 0, 7);
        if (item.ItemSetGroups.Any(s => s.AncientSetDiscriminator != 0))
        {
            score += AncientScore;
        }

        return score;
    }

    /// <summary>
    /// Gets the power up of the item: its grade score added to <see cref="Stats.GearScore"/>.
    /// </summary>
    /// <param name="item">The equipped item.</param>
    /// <param name="attributeHolder">The attribute holder.</param>
    /// <returns>The power up, if the item has a score.</returns>
    public static IEnumerable<PowerUpWrapper> GetPowerUps(Item item, AttributeSystem attributeHolder)
    {
        var score = GradeScore(item);
        if (score > 0)
        {
            yield return new PowerUpWrapper(new SimpleElement(score, AggregateType.AddRaw), Stats.GearScore, attributeHolder);
        }
    }

    /// <summary>
    /// Adds the permanent bonus of the gear score to the attribute system of a character.
    /// </summary>
    /// <param name="attributes">The attribute system of the character.</param>
    public static void AddBonus(AttributeSystem attributes)
    {
        attributes.AddAttributeRelationship(new AttributeRelationship(Stats.GearScoreIncrease, Coefficient / 1000f, Stats.GearScore), attributes, AggregateType.AddRaw);
        foreach (var target in new[] { Stats.DefenseFinal, Stats.AttackDamageIncrease, Stats.WizardryAttackDamageIncrease, Stats.CurseAttackDamageIncrease })
        {
            attributes.AddAttributeRelationship(new AttributeRelationship(target, 1f, Stats.GearScoreIncrease, InputOperator.Add), attributes, AggregateType.Multiplicate);
        }

        attributes.AddAttributeRelationship(new AttributeRelationship(Stats.ExcellentDamageBonus, Coefficient * 15f, Stats.GearScore), attributes, AggregateType.AddRaw);
        attributes.AddAttributeRelationship(new AttributeRelationship(Stats.MaximumHealth, Coefficient * 40f, Stats.GearScore), attributes, AggregateType.AddRaw);
    }

    private static int WingGeneration(ItemDefinition definition)
    {
        var key = (definition.Group, definition.Number);
        return Wings1.Contains(key) ? 1 : Wings2.Contains(key) ? 2 : Wings3.Contains(key) ? 3 : 0;
    }

    private static float Base(ItemDefinition definition, AttributeDefinition attribute)
        => definition.BasePowerUpAttributes.FirstOrDefault(p => p.TargetAttribute == attribute)?.BaseValue ?? 0;
}
