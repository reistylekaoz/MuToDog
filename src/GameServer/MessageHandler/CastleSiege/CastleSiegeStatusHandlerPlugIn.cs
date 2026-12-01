// <copyright file="CastleSiegeStatusHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameServer.MessageHandler.CastleSiege;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameServer.RemoteView;
using MUnique.OpenMU.Network.Packets.ClientToServer;
using MUnique.OpenMU.Network.Packets.ServerToClient;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Handles the castle siege status request (C1 B2 00), which the client sends after the guardsman window (0x0D) opened.
/// </summary>
[PlugIn]
[Display(Name = "Castle Siege status handler", Description = "Answers C1 B2 00 with the siege state, the dates and the castle owner.")]
[Guid("2F4B8C1D-6E3A-4B7F-9D05-8A1C3E6B5F72")]
[BelongsToGroup(CastleSiegeGroupHandlerPlugIn.GroupKey)]
internal class CastleSiegeStatusHandlerPlugIn : ISubPacketHandlerPlugIn
{
    /// <inheritdoc/>
    public bool IsEncryptionExpected => false;

    /// <inheritdoc/>
    public byte Key => CastleSiegeStatusRequest.SubCode;

    /// <inheritdoc/>
    public async ValueTask HandlePacketAsync(Player player, Memory<byte> packet)
    {
        var context = CastleSiegeHandlerContext.Get(player);
        if (context is not { Configuration.Enabled: true })
        {
            await (player as RemotePlayer)!.Connection.SendCastleSiegeStatusResponseAsync(0, default(MUnique.OpenMU.Network.Packets.ServerToClient.CastleSiegeState), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, string.Empty, string.Empty, 0).ConfigureAwait(false);
            return;
        }

        // siege start: the start of the Start state of this cycle (walks the schedule from the current state)
        var siegeStart = context.StateStartTimeUtc;
        if (context.CurrentState < MUnique.OpenMU.DataModel.Configuration.CastleSiegeState.Start)
        {
            siegeStart = context.StateEndTimeUtc;
            var state = context.Schedule.GetNextState(context.CurrentState);
            for (var i = 0; i < 10 && state != MUnique.OpenMU.DataModel.Configuration.CastleSiegeState.Start; i++)
            {
                siegeStart += context.Schedule.GetDuration(state);
                state = context.Schedule.GetNextState(state);
            }
        }

        var guildName = string.Empty;
        if (context.SiegeData is { IsOccupied: true, OwnerGuildId: { } ownerGuildId } && player.GameContext is IGameServerContext gameServerContext)
        {
            guildName = await gameServerContext.GuildServer.GetPersistentGuildNameAsync(ownerGuildId).ConfigureAwait(false) ?? string.Empty;
        }

        var start = context.StateStartTimeUtc.ToLocalTime();
        var end = context.StateEndTimeUtc.ToLocalTime();
        var siege = siegeStart.ToLocalTime();
        var remaining = (uint)Math.Max(0, (context.StateEndTimeUtc - DateTime.UtcNow).TotalSeconds);
        await (player as RemotePlayer)!.Connection.SendCastleSiegeStatusResponseAsync(
            1,
            (MUnique.OpenMU.Network.Packets.ServerToClient.CastleSiegeState)(byte)context.CurrentState,
            (ushort)start.Year, (byte)start.Month, (byte)start.Day, (byte)start.Hour, (byte)start.Minute,
            (ushort)end.Year, (byte)end.Month, (byte)end.Day, (byte)end.Hour, (byte)end.Minute,
            (ushort)siege.Year, (byte)siege.Month, (byte)siege.Day, (byte)siege.Hour, (byte)siege.Minute,
            guildName,
            string.Empty,
            remaining).ConfigureAwait(false);
    }
}
