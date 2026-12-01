// <copyright file="DungeonEtapasSpawnGatePlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Dungeon das 3 etapas no Dungeon original (mapa 90, 16/11): quem morre na instancia volta pro inicio do andar dentro
/// dela (o portao de entrada do mapa 90; o contexto da a posicao). No Hardcore e fora da instancia vale o SafezoneMap
/// do mapa 90, que e o Deep Dungeon.
/// </summary>
[PlugIn]
[Display(Name = "Dungeon das 3 etapas: renascer na instancia", Description = "Quem morre na Dungeon das 3 etapas volta pro inicio do andar.")]
[Guid("6F0B9C2E-3A41-4D7B-9E15-2C8D4A6B7E90")]
public class DungeonEtapasSpawnGatePlugIn : IPlayerSpawnGateSelectionPlugIn
{
    /// <summary>
    /// O numero do mapa do Dungeon original (ferramentas/dungeon_mapa_original.py).
    /// </summary>
    public const int Mapa = 90;

    /// <inheritdoc />
    public ValueTask SelectSpawnGateAsync(Player player, SpawnGateSelectionArgs args)
    {
        if (args.Gate is null
            && player.CurrentMiniGame is DungeonEtapasContext { IsEventRunning: true } ctx
            && ctx.Dificuldade != DungeonEtapasContext.Hardcore
            && player.CurrentMap?.Definition.Number == Mapa
            && player.CurrentMap.Definition.ExitGates.FirstOrDefault() is { } portao)
        {
            args.Gate = portao;
        }

        return ValueTask.CompletedTask;
    }
}
