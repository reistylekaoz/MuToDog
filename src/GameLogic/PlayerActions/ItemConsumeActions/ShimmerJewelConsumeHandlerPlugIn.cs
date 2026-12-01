// <copyright file="ShimmerJewelConsumeHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.ItemConsumeActions;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.Persistence;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Consume handler for the Jewel of Shimmer (14,151), a custom jewel of this server: it upgrades
/// earrings, rings and pendants by one level, from +0 up to +15. Transformation rings and the rings
/// whose level selects a variant (Wizard's Ring, Moonstone Pendant) are not accepted.
/// The bonus of each level is defined separately.
/// </summary>
[Guid("FB04007A-6379-47CE-A626-AE5342E06EEB")]
[PlugIn]
[Display(Name = "Jewel of Shimmer", Description = "Upgrades earrings, rings and pendants from +0 to +15.")]
public class ShimmerJewelConsumeHandlerPlugIn : ItemModifyConsumeHandlerPlugIn, ISupportCustomConfiguration<ShimmerJewelConfiguration>, ISupportDefaultCustomConfiguration
{
    /// <summary>
    /// The identifier of the Jewel of Shimmer.
    /// </summary>
    public static readonly ItemIdentifier JewelOfShimmer = new(151, 14);

    private static readonly HashSet<(byte Group, short Number)> ExcludedItems =
    [
        (13, 10), (13, 20), (13, 38), (13, 39), (13, 40), (13, 41), (13, 42), (13, 68), (13, 76), (13, 122),
    ];

    private readonly IRandomizer _randomizer;

    /// <summary>
    /// Initializes a new instance of the <see cref="ShimmerJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    public ShimmerJewelConsumeHandlerPlugIn()
        : this(Rand.GetRandomizer())
    {
    }

    /// <summary>
    /// Initializes a new instance of the <see cref="ShimmerJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    /// <param name="randomizer">The randomizer.</param>
    public ShimmerJewelConsumeHandlerPlugIn(IRandomizer randomizer)
    {
        this._randomizer = randomizer;
    }

    /// <inheritdoc />
    public override ItemIdentifier Key => JewelOfShimmer;

    /// <inheritdoc />
    public ShimmerJewelConfiguration? Configuration { get; set; }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new ShimmerJewelConfiguration();

    /// <summary>
    /// Determines whether the jewel can be applied on the item definition.
    /// </summary>
    /// <param name="definition">The item definition.</param>
    /// <returns><c>true</c>, if it's an earring, ring or pendant which can take the jewel.</returns>
    public static bool IsJewelry(ItemDefinition? definition)
    {
        if (definition?.ItemSlot is not { } slotType || ExcludedItems.Contains((definition.Group, definition.Number)))
        {
            return false;
        }

        return slotType.ItemSlots.Any(s => s == InventoryConstants.PendantSlot
                                           || s == InventoryConstants.Ring1Slot
                                           || s == InventoryConstants.Ring2Slot
                                           || s == InventoryConstants.EarringLeftSlot
                                           || s == InventoryConstants.EarringRightSlot);
    }

    /// <inheritdoc />
    protected override bool ModifyItem(Item item, IContext persistenceContext)
    {
        var config = this.Configuration ??= new ShimmerJewelConfiguration();
        if (!IsJewelry(item.Definition) || item.Level >= config.MaximumLevel)
        {
            return false;
        }

        if (this._randomizer.NextRandomBool(config.SuccessRatePercentage))
        {
            item.Level++;
        }

        return true; // true doesn't mean that it was successful, just that the consumption happened.
    }
}

/// <summary>
/// Configuration of the <see cref="ShimmerJewelConsumeHandlerPlugIn"/>.
/// </summary>
public class ShimmerJewelConfiguration
{
    /// <summary>
    /// Gets or sets the success rate in percent. On a failure the jewel is consumed and the level stays.
    /// </summary>
    public byte SuccessRatePercentage { get; set; } = 100;

    /// <summary>
    /// Gets or sets the highest level an item can reach with the jewel.
    /// </summary>
    public byte MaximumLevel { get; set; } = 15;
}
