// <copyright file="LuckJewelConsumeHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.ItemConsumeActions;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.Persistence;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Consume handler for the Jewel of Luck (14,152), a custom jewel of this server: it has a chance to add the
/// luck option to an item which can have luck and doesn't have it yet. On a failure the jewel is consumed.
/// </summary>
[Guid("6F509FBC-8CFF-4929-8A46-5072FE9407DE")]
[PlugIn]
[Display(Name = "Jewel of Luck", Description = "Has a chance to add luck to an item without luck.")]
public class LuckJewelConsumeHandlerPlugIn : ItemModifyConsumeHandlerPlugIn, ISupportCustomConfiguration<ChanceJewelConfiguration>, ISupportDefaultCustomConfiguration
{
    /// <summary>
    /// The identifier of the Jewel of Luck.
    /// </summary>
    public static readonly ItemIdentifier JewelOfLuck = new(152, 14);

    private readonly IRandomizer _randomizer;

    /// <summary>
    /// Initializes a new instance of the <see cref="LuckJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    public LuckJewelConsumeHandlerPlugIn()
        : this(Rand.GetRandomizer())
    {
    }

    /// <summary>
    /// Initializes a new instance of the <see cref="LuckJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    /// <param name="randomizer">The randomizer.</param>
    public LuckJewelConsumeHandlerPlugIn(IRandomizer randomizer)
    {
        this._randomizer = randomizer;
    }

    /// <inheritdoc />
    public override ItemIdentifier Key => JewelOfLuck;

    /// <inheritdoc />
    public ChanceJewelConfiguration? Configuration { get; set; }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new ChanceJewelConfiguration();

    /// <summary>
    /// Gets the luck option which the item can have, or <c>null</c>, if it can't take the jewel.
    /// </summary>
    /// <param name="item">The item.</param>
    /// <returns>The luck option of the item definition, if the item can have luck and doesn't have it yet.</returns>
    public static IncreasableItemOption? LuckOptionFor(Item item)
    {
        if (item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Luck))
        {
            return null;
        }

        return item.Definition?.PossibleItemOptions
            .SelectMany(o => o.PossibleOptions)
            .FirstOrDefault(o => o.OptionType == ItemOptionTypes.Luck);
    }

    /// <inheritdoc />
    protected override bool ModifyItem(Item item, IContext persistenceContext)
    {
        if (LuckOptionFor(item) is not { } luck)
        {
            return false;
        }

        var config = this.Configuration ??= new ChanceJewelConfiguration();
        if (this._randomizer.NextRandomBool(config.SuccessRatePercentage))
        {
            var link = persistenceContext.CreateNew<ItemOptionLink>();
            link.ItemOption = luck;
            item.ItemOptions.Add(link);
        }

        return true; // true doesn't mean that it was successful, just that the consumption happened.
    }
}

/// <summary>
/// Configuration of the jewels with a chance (<see cref="LuckJewelConsumeHandlerPlugIn"/>, <see cref="SkillJewelConsumeHandlerPlugIn"/>).
/// </summary>
public class ChanceJewelConfiguration
{
    /// <summary>
    /// Gets or sets the success rate in percent. On a failure the jewel is consumed and the item stays.
    /// </summary>
    public byte SuccessRatePercentage { get; set; } = 50;
}
