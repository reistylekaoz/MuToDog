// <copyright file="ExcellentJewelConsumeHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.ItemConsumeActions;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.Persistence;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Consume handler for the Jewel of Excellent (14,156, green), a custom jewel of this server: it adds one more
/// excellent option, with its own tier (<see cref="ExcellentTiers"/>), to an excellent item, up to
/// <see cref="ExcellentTiers.MaximumLines"/> options.
/// </summary>
[Guid("917B0731-8DDA-45C2-AE54-6F06EDEC8C73")]
[PlugIn]
[Display(Name = "Jewel of Excellent", Description = "Adds one excellent option to an excellent item, up to 4.")]
public class ExcellentJewelConsumeHandlerPlugIn : ItemModifyConsumeHandlerPlugIn, ISupportCustomConfiguration<ChanceJewelConfiguration>, ISupportDefaultCustomConfiguration
{
    /// <summary>
    /// The identifier of the Jewel of Excellent.
    /// </summary>
    public static readonly ItemIdentifier JewelOfExcellent = new(156, 14);

    private readonly IRandomizer _randomizer;

    /// <summary>
    /// Initializes a new instance of the <see cref="ExcellentJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    public ExcellentJewelConsumeHandlerPlugIn()
        : this(Rand.GetRandomizer())
    {
    }

    /// <summary>
    /// Initializes a new instance of the <see cref="ExcellentJewelConsumeHandlerPlugIn"/> class.
    /// </summary>
    /// <param name="randomizer">The randomizer.</param>
    public ExcellentJewelConsumeHandlerPlugIn(IRandomizer randomizer)
    {
        this._randomizer = randomizer;
    }

    /// <inheritdoc />
    public override ItemIdentifier Key => JewelOfExcellent;

    /// <inheritdoc />
    public ChanceJewelConfiguration? Configuration { get; set; }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new ChanceJewelConfiguration { SuccessRatePercentage = 100 };

    /// <inheritdoc />
    protected override bool ModifyItem(Item item, IContext persistenceContext)
    {
        var lines = ExcellentTiers.ExcellentLines(item).Count();
        if (lines == 0 || lines >= ExcellentTiers.MaximumLines || ExcellentTiers.FreeExcellentOptions(item) is not { Count: > 0 } free)
        {
            return false;
        }

        var config = this.Configuration ??= new ChanceJewelConfiguration { SuccessRatePercentage = 100 };
        if (this._randomizer.NextRandomBool(config.SuccessRatePercentage) && free.SelectRandom(this._randomizer) is { } option)
        {
            var link = persistenceContext.CreateNew<ItemOptionLink>();
            link.ItemOption = option;
            link.Level = ExcellentTiers.RollTier(this._randomizer);
            item.ItemOptions.Add(link);
        }

        return true; // true doesn't mean that it was successful, just that the consumption happened.
    }
}
