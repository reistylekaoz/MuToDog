// <copyright file="SkillJewelConsumeHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.ItemConsumeActions;

using System.Runtime.InteropServices;
using MUnique.OpenMU.Persistence;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Consume handler for the Jewel of Skill (14,153), a custom jewel of this server: it has a chance to add the
/// skill to a weapon which has a skill in its definition and doesn't have it yet. On a failure the jewel is consumed.
/// </summary>
[Guid("D3CBCBAC-3F92-465D-AEC0-4995D5A91E0D")]
[PlugIn]
[Display(Name = "Jewel of Skill", Description = "Has a chance to add the skill to a weapon without it.")]
public class SkillJewelConsumeHandlerPlugIn : ItemModifyConsumeHandlerPlugIn, ISupportCustomConfiguration<ChanceJewelConfiguration>, ISupportDefaultCustomConfiguration
{
    /// <summary>
    /// The identifier of the Jewel of Skill.
    /// </summary>
    public static readonly ItemIdentifier JewelOfSkill = new(153, 14);

    private readonly IRandomizer _randomizer;

    /// <summary>
    /// Initializes a new instance of the <see cref="SkillJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    public SkillJewelConsumeHandlerPlugIn()
        : this(Rand.GetRandomizer())
    {
    }

    /// <summary>
    /// Initializes a new instance of the <see cref="SkillJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    /// <param name="randomizer">The randomizer.</param>
    public SkillJewelConsumeHandlerPlugIn(IRandomizer randomizer)
    {
        this._randomizer = randomizer;
    }

    /// <inheritdoc />
    public override ItemIdentifier Key => JewelOfSkill;

    /// <inheritdoc />
    public ChanceJewelConfiguration? Configuration { get; set; }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new ChanceJewelConfiguration();

    /// <summary>
    /// Determines whether the jewel can be applied on the item.
    /// </summary>
    /// <param name="item">The item.</param>
    /// <returns><c>true</c>, if it's a weapon (groups 0 to 5) with a skill in its definition, which it doesn't have yet.</returns>
    public static bool CanTakeSkill(Item item) => item.Definition is { Group: <= 5 } && !item.HasSkill && item.CanHaveSkill();

    /// <inheritdoc />
    protected override bool ModifyItem(Item item, IContext persistenceContext)
    {
        if (!CanTakeSkill(item))
        {
            return false;
        }

        var config = this.Configuration ??= new ChanceJewelConfiguration();
        if (this._randomizer.NextRandomBool(config.SuccessRatePercentage))
        {
            item.HasSkill = true;
        }

        return true; // true doesn't mean that it was successful, just that the consumption happened.
    }
}
