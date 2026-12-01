// <copyright file="CastleSiegeStateChatCommandPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.ChatCommands;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.GameLogic.CastleSiege;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A chat command for game masters of the local test server: "/csestado N" forces the castle siege
/// into the state N (0 Idle1, 1 RegisterGuild, 2 Idle2, 3 RegisterMark, 4 Idle3, 5 Notify, 6 Ready, 7 Start, 8 End, 9 EndCycle).
/// </summary>
[Guid("6C0E2B71-94D3-4A8F-B5E2-1D7A3C9F8E40")]
[PlugIn]
[Display(Name = "Castle siege state chat command", Description = "Forces the castle siege state: /csestado N")]
[ChatCommandHelp(Command, CharacterStatus.GameMaster)]
public class CastleSiegeStateChatCommandPlugIn : IChatCommandPlugIn
{
    private const string Command = "/csestado";

    /// <inheritdoc />
    public string Key => Command;

    /// <inheritdoc />
    public CharacterStatus MinCharacterStatusRequirement => CharacterStatus.GameMaster;

    /// <inheritdoc />
    public async ValueTask HandleCommandAsync(Player player, string command)
    {
        var parts = command.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length < 2 || !byte.TryParse(parts[1], out var value) || !Enum.IsDefined((CastleSiegeState)value)
            || player.GameContext.PlugInManager.GetActivePlugInsOf<IPeriodicTaskPlugIn>().OfType<CastleSiegePlugIn>().FirstOrDefault() is not { } plugIn)
        {
            await player.ShowBlueMessageAsync("/csestado 0..9").ConfigureAwait(false);
            return;
        }

        plugIn.ForceState((CastleSiegeState)value);
        await player.ShowBlueMessageAsync($"Castle siege -> {(CastleSiegeState)value}").ConfigureAwait(false);
    }
}
