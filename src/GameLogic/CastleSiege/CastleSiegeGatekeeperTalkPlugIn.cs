// <copyright file="CastleSiegeGatekeeperTalkPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.CastleSiege;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.CastleSiege;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (rodada 25): no S6 quem abre a entrada da Land of Trials e o Gatekeeper (NPC 220, CNewUIGatemanWindow
/// pelo C1 B9 03); o Guardsman (224) abre a janela de inscricao (rodada 21). Mesma conta do Guardsman original.
/// </summary>
[PlugIn]
[Guid("C5B2D9A4-0F41-4C36-A7E2-91D3E8F06B17")]
public sealed class CastleSiegeGatekeeperTalkPlugIn : IPlayerTalkToNpcPlugIn
{
    /// <summary>
    /// The number of the gatekeeper NPC.
    /// </summary>
    public const short GatekeeperNumber = 220;

    private readonly CastleSiegeTaxProvider _taxProvider = new();

    /// <inheritdoc />
    public async ValueTask PlayerTalksToNpcAsync(Player player, NonPlayerCharacter npc, NpcTalkEventArgs eventArgs)
    {
        if (npc.Definition.Number != GatekeeperNumber)
        {
            return;
        }

        var context = CastleSiegeContextResolver.GetContext(player);
        if (context is not { Configuration.Enabled: true }
            || player.CurrentMap?.Definition.Number != context.Configuration.CastleSiegeMapDefinition?.Number)
        {
            return;
        }

        eventArgs.HasBeenHandled = true;
        eventArgs.LeavesDialogOpen = true;
        var isOwnerMaster = await this._taxProvider.IsOwnerGuildMasterAsync(player, context).ConfigureAwait(false);
        var isExempt = isOwnerMaster
                       || await this._taxProvider.IsExemptAsync(player, context).ConfigureAwait(false);
        var accessType = !context.SiegeData.IsOccupied
            ? CastleSiegeHuntZoneAccessType.Failed
            : isOwnerMaster
                ? CastleSiegeHuntZoneAccessType.OwnerGuildMaster
                : isExempt
                    ? CastleSiegeHuntZoneAccessType.OwnerAllianceMember
                    : CastleSiegeHuntZoneAccessType.Guest;
        var configuredFee = Math.Clamp(context.SiegeData.TaxHunt, 0, CastleSiegeTaxProvider.MaximumHuntTax);
        var fee = accessType is CastleSiegeHuntZoneAccessType.Guest
            or CastleSiegeHuntZoneAccessType.OwnerGuildMaster
            ? configuredFee
            : 0;
        await player.InvokeViewPlugInAsync<ICastleSiegeHuntZoneGuardInfoPlugIn>(
                view => view.ShowHuntZoneGuardInfoAsync(
                    accessType,
                    context.SiegeData.IsHuntZoneEnabled,
                    fee,
                    CastleSiegeTaxProvider.MaximumHuntTax,
                    CastleSiegeTaxProvider.HuntTaxStep))
            .ConfigureAwait(false);
    }
}
