// <copyright file="GrandResetAction.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Resets;

using System.Buffers.Binary;
using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlayerActions;
using MUnique.OpenMU.GameLogic.PlugIns.ChatCommands;
using MUnique.OpenMU.GameLogic.Views.Login;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Grand reset: with <see cref="ResetConfiguration.ResetsForGrandReset"/> resets and the reset level, the resets go
/// back to 0, the grand resets go up by 1 and each grand reset keeps <see cref="ResetConfiguration.PointsPerGrandReset"/>
/// points for good. Up to <see cref="ResetConfiguration.GrandResetLimit"/>.
/// </summary>
public class GrandResetAction
{
    private readonly LogoutAction _logoutAction = new();

    /// <summary>
    /// The points the grand resets of the player keep (added to the points of every reset).
    /// </summary>
    public static int BonusPoints(Player player, ResetConfiguration configuration)
    {
        return (int)player.Attributes![Stats.GrandResets] * Math.Max(0, configuration.PointsPerGrandReset);
    }

    /// <summary>
    /// C1 FB 34 pro cliente (janela Reset System e o botao do canto): ligado, resets, limite, nivel, zen e pontos do
    /// proximo reset; grand resets, limite, resets pedidos, zen e pontos do proximo grand reset. Little endian.
    /// </summary>
    public static async ValueTask EnviarEstadoAsync(Player player)
    {
        if (player.Attributes is null || DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        var c = player.GameContext.FeaturePlugIns.GetPlugIn<ResetFeaturePlugIn>()?.Configuration;
        var b = new byte[31];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFB;
        b[3] = 0x34;
        if (c is not null)
        {
            var resets = (int)player.Attributes[Stats.Resets];
            var grand = (int)player.Attributes[Stats.GrandResets];
            var p = ResetProgressionCalculator.Calculate(resets, (int)player.Attributes[Stats.PointsPerReset], c);
            b[4] = 1;
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(5), (ushort)resets);
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(7), (ushort)(c.ResetLimit ?? 0));
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(9), (ushort)c.RequiredLevel);
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(11), (uint)p.RequiredZen);
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(15), (uint)(p.TotalPointsAfterReset + BonusPoints(player, c)));
            b[19] = (byte)grand;
            b[20] = (byte)Math.Max(0, c.GrandResetLimit);
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(21), (ushort)c.ResetsForGrandReset);
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(23), (uint)(Math.Max(0, c.GrandResetMoney) * (grand + 1)));
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(27), (uint)((grand + 1) * Math.Max(0, c.PointsPerGrandReset)));
        }

        await enviar(player, b).ConfigureAwait(false);
    }

    /// <summary>
    /// Does the grand reset of the player, or tells why not.
    /// </summary>
    public async ValueTask GrandResetAsync(Player player)
    {
        var configuration = player.GameContext.FeaturePlugIns.GetPlugIn<ResetFeaturePlugIn>()?.Configuration;
        if (configuration is null || configuration.GrandResetLimit <= 0)
        {
            await player.ShowBlueMessageAsync("O grand reset esta desligado neste servidor.").ConfigureAwait(false);
            return;
        }

        if (player.Attributes is null || player.SelectedCharacter is null)
        {
            return;
        }

        if (player.PlayerState.CurrentState != PlayerState.EnteredWorld)
        {
            await player.ShowBlueMessageAsync("Feche as janelas antes do grand reset.").ConfigureAwait(false);
            return;
        }

        var grandResets = (int)player.Attributes[Stats.GrandResets];
        var resets = (int)player.Attributes[Stats.Resets];
        if (grandResets >= configuration.GrandResetLimit)
        {
            await player.ShowBlueMessageAsync($"Voce ja tem os {configuration.GrandResetLimit} grand resets do servidor.").ConfigureAwait(false);
            return;
        }

        if (resets < configuration.ResetsForGrandReset)
        {
            await player.ShowBlueMessageAsync($"Grand reset pede {configuration.ResetsForGrandReset} resets (voce tem {resets}).").ConfigureAwait(false);
            return;
        }

        if (player.Level < configuration.RequiredLevel)
        {
            await player.ShowBlueMessageAsync($"Grand reset pede o nivel {configuration.RequiredLevel}.").ConfigureAwait(false);
            return;
        }

        var zen = Math.Max(0, configuration.GrandResetMoney) * (grandResets + 1);
        if (zen > 0 && !player.TryRemoveMoney(zen))
        {
            await player.ShowBlueMessageAsync($"Grand reset custa {zen:N0} de zen.").ConfigureAwait(false);
            return;
        }

        player.Attributes[Stats.GrandResets] = grandResets + 1;
        player.Attributes[Stats.Resets] = 0;
        player.Attributes[Stats.Level] = configuration.LevelAfterReset;
        player.SelectedCharacter.Experience = 0;
        if (configuration.ResetStats)
        {
            player.SelectedCharacter.CharacterClass!.StatAttributes
                .Where(s => s.IncreasableByPlayer)
                .ForEach(s => player.Attributes[s.Attribute] = s.BaseValue);
        }

        player.SelectedCharacter.LevelUpPoints = BonusPoints(player, configuration);
        player.Logger.LogInformation("Grand reset {grandReset} de {name}", grandResets + 1, player.SelectedCharacter.Name);

        var homeMapDef = player.SelectedCharacter.CharacterClass!.HomeMap;
        if (configuration.MoveHome && homeMapDef is { }
            && await player.GameContext.GetMapAsync((ushort)homeMapDef.Number).ConfigureAwait(false) is { SafeZoneSpawnGate: { } spawnGate })
        {
            player.SelectedCharacter.PositionX = (byte)Rand.NextInt(spawnGate.X1, spawnGate.X2);
            player.SelectedCharacter.PositionY = (byte)Rand.NextInt(spawnGate.Y1, spawnGate.Y2);
            player.SelectedCharacter.CurrentMap = spawnGate.Map;
        }

        await this._logoutAction.LogoutAsync(player, LogoutType.BackToCharacterSelection).ConfigureAwait(false);
    }
}

/// <summary>
/// /grandreset: does the grand reset.
/// </summary>
[Guid("C4E8A2F1-5B3D-4C6E-8F9A-1B2C3D4E5F60")]
[PlugIn]
[Display(Name = "Grand reset chat command", Description = "/grandreset: resets back to 0, +1 grand reset, points kept for good.")]
[ChatCommandHelp(Command)]
public class GrandResetChatCommandPlugIn : IChatCommandPlugIn
{
    private const string Command = "/grandreset";

    /// <inheritdoc />
    public string Key => Command;

    /// <inheritdoc />
    public CharacterStatus MinCharacterStatusRequirement => CharacterStatus.Normal;

    /// <inheritdoc />
    public ValueTask HandleCommandAsync(Player player, string command) => new GrandResetAction().GrandResetAsync(player);
}
