// <copyright file="ItemBoxDroppedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.Items;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.Character;
using MUnique.OpenMU.Pathfinding;
using MUnique.OpenMU.PlugIns;
using static MUnique.OpenMU.GameLogic.PlugIns.IItemDropPlugIn;

/// <summary>
/// This plugin handles the drop of an item box, e.g. box of kundun.
/// </summary>
[PlugIn]
[Display(Name = nameof(MUnique.OpenMU.GameLogic.Properties.PlugInResources.ItemBoxDroppedPlugIn_Name), Description = nameof(MUnique.OpenMU.GameLogic.Properties.PlugInResources.ItemBoxDroppedPlugIn_Description), ResourceType = typeof(MUnique.OpenMU.GameLogic.Properties.PlugInResources))]
[Guid("3D15D55D-EEFE-4B5F-89B1-6934AB3F0BEE")]
public sealed class ItemBoxDroppedPlugIn : IItemDropPlugIn
{
    /// <inheritdoc />
    public async ValueTask HandleItemDropAsync(Player player, Item sourceItem, Point target, ItemDropArguments cancelArgs)
    {
        if (sourceItem.Definition!.DropItems.Count <= 0
            || sourceItem.Definition!.DropItems.Where(di => di.SourceItemLevel == sourceItem.Level) is not { } itemDropGroups)
        {
            return;
        }

        cancelArgs.WasHandled = true;
        if (itemDropGroups.Any(g => g.RequiredCharacterLevel > player.Level))
        {
            cancelArgs.Success = false;
            return;
        }

        cancelArgs.Success = true;
        var (item, droppedMoneyAmount, dropEffect) = player.GameContext.DropGenerator.GenerateItemDrop(itemDropGroups);
        if (droppedMoneyAmount is not null)
        {
            var droppedMoney = new DroppedMoney(droppedMoneyAmount.Value, player.Position, player.CurrentMap!);
            await player.CurrentMap!.AddAsync(droppedMoney).ConfigureAwait(false);
        }

        if (item is not null)
        {
            // o item excelente guarda o tier no PetExperience, que fica sem uso em item que nao e pet
            if (TierDaCaixa(sourceItem) is { } tier
                && item.Definition?.PetExperienceFormula is null
                && item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Excellent))
            {
                item.PetExperience = (item.PetExperience & ~0xF) | tier; // os bits de cima sao a semente do ExcellentBonus
            }

            var droppedItem = new DroppedItem(item, player.Position, player.CurrentMap!, player);
            await player.CurrentMap!.AddAsync(droppedItem).ConfigureAwait(false);
        }

        if (dropEffect is not ItemDropEffect.Undefined)
        {
            await this.ShowDropEffectAsync(player, dropEffect).ConfigureAwait(false);
        }
    }

    /// <summary>
    /// Tier do excelente que sai da caixa: Box of Kundun +1..+5 (14,11 nivel 8 a 12) e Box of Weapon +1..+5 (14,154 nivel 8 a 12)
    /// valem o +N; a Box of Necklace (14,155) e unica e sorteia 1 a 5 (35, 30, 20, 10 e 5 %).
    /// </summary>
    internal static int? TierDaCaixa(Item caixa)
    {
        var d = caixa.Definition!;
        if (d.Group != 14)
        {
            return null;
        }

        if (d.Number is 11 or 154 && caixa.Level is >= 8 and <= 12)
        {
            return caixa.Level - 7;
        }

        if (d.Number == 155)
        {
            var r = Random.Shared.Next(100);
            return r < 35 ? 1 : r < 65 ? 2 : r < 85 ? 3 : r < 95 ? 4 : 5;
        }

        return null;
    }

    private async ValueTask ShowDropEffectAsync(Player player, ItemDropEffect dropEffect)
    {
        if (dropEffect == ItemDropEffect.Swirl)
        {
            await player.InvokeViewPlugInAsync<IShowEffectPlugIn>(p => p.ShowEffectAsync(player, IShowEffectPlugIn.EffectType.Swirl)).ConfigureAwait(false);
        }
        else
        {
            await player.InvokeViewPlugInAsync<IShowItemDropEffectPlugIn>(p => p.ShowEffectAsync(dropEffect, player.Position)).ConfigureAwait(false);
        }
    }
}