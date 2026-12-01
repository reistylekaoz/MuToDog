// <copyright file="CorruptedJewelConsumeHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.ItemConsumeActions;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.Persistence;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Consume handler for the Jewel of Corruption (14,157, dark purple), a custom jewel of this server: it rolls all
/// excellent options of an excellent item again. The item keeps how many options it has; each one gets a new option
/// (without repeating) and a new tier, and the two Excellent Bonus Options (<see cref="ExcellentBonus"/>) are rolled again.
/// </summary>
[Guid("D59738E4-010B-4F9A-8F4A-9BC7CB3797EA")]
[PlugIn]
[Display(Name = "Jewel of Corruption", Description = "Rolls all excellent options of an excellent item again.")]
public class CorruptedJewelConsumeHandlerPlugIn : ItemModifyConsumeHandlerPlugIn
{
    /// <summary>
    /// The identifier of the Jewel of Corruption.
    /// </summary>
    public static readonly ItemIdentifier JewelOfCorruption = new(157, 14);

    private readonly IRandomizer _randomizer;

    /// <summary>
    /// Initializes a new instance of the <see cref="CorruptedJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    public CorruptedJewelConsumeHandlerPlugIn()
        : this(Rand.GetRandomizer())
    {
    }

    /// <summary>
    /// Initializes a new instance of the <see cref="CorruptedJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    /// <param name="randomizer">The randomizer.</param>
    public CorruptedJewelConsumeHandlerPlugIn(IRandomizer randomizer)
    {
        this._randomizer = randomizer;
    }

    /// <inheritdoc />
    public override ItemIdentifier Key => JewelOfCorruption;

    /// <inheritdoc />
    protected override bool ModifyItem(Item item, IContext persistenceContext)
    {
        var old = ExcellentTiers.ExcellentLines(item).ToList();
        if (old.Count == 0 || ExcellentTiers.FreeExcellentOptions(item) is null)
        {
            return false;
        }

        foreach (var link in old)
        {
            item.ItemOptions.Remove(link);
        }

        for (var i = 0; i < old.Count && ExcellentTiers.FreeExcellentOptions(item) is { Count: > 0 } free; i++)
        {
            var link = persistenceContext.CreateNew<ItemOptionLink>();
            link.ItemOption = free.SelectRandom(this._randomizer);
            link.Level = ExcellentTiers.RollTier(this._randomizer);
            item.ItemOptions.Add(link);
        }

        if (item.Definition is { } definition && ExcellentBonus.CanHave(definition))
        {
            ExcellentBonus.SetSeed(item, this._randomizer.NextInt(0, ExcellentBonus.SeedCount));
        }

        return true;
    }
}
