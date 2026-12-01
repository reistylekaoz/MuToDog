// <copyright file="GoblinInvasionPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.InvasionEvents;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (12/11/2026, pedido do Murilo): invasao dos goblins do bau no Deep Dungeon. A cada 8 horas nascem 2 Green,
/// 2 Blue e 2 Red Goblin (monstros 910 a 912, ferramentas/goblins_openmu.py), com aviso global ao nascer e, ao morrer,
/// aviso global com o nome de quem matou. Cada um solta um item so (grupos "Caixa do dourado: ", DefaultDropGenerator).
/// </summary>
[PlugIn]
[Display(Name = "Goblin Invasion", Description = "Invasao dos goblins do bau no Deep Dungeon (estudo).")]
[Guid("945AB955-5837-4477-81DF-EE3D1C5F75EA")]
public sealed class GoblinInvasionPlugIn : SimpleInvasionPlugIn
{
    /// <summary>Numero do Deep Dungeon (o mapa 1, antigo Dungeon).</summary>
    public const ushort DeepDungeon = 1;

    /// <summary>
    /// Initializes a new instance of the <see cref="GoblinInvasionPlugIn"/> class.
    /// </summary>
    public GoblinInvasionPlugIn()
        : base(() => new PeriodicInvasionConfiguration
        {
            TaskDuration = TimeSpan.FromMinutes(30),
            PreStartMessageDelay = TimeSpan.FromSeconds(3),
            StartMessage = "[{mapName}] Treasure Goblins invasion!",
            EndMessage = "[{mapName}] The Treasure Goblins have escaped.",
            Timetable = PeriodicTaskConfiguration.GenerateTimeSequence(TimeSpan.FromHours(8)).ToList(),
            Mobs =
            [
                new(910, 2, [DeepDungeon], SpawnMapStrategy.RandomMap) { AnnounceDeath = true },
                new(911, 2, [DeepDungeon], SpawnMapStrategy.RandomMap) { AnnounceDeath = true },
                new(912, 2, [DeepDungeon], SpawnMapStrategy.RandomMap) { AnnounceDeath = true },
            ],
        })
    {
    }
}
