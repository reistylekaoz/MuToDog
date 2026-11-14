// <copyright file="AuraForca.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Buffers.Binary;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.Views;

/// <summary>
/// Estudo (14/11/2026): aura por forca. O degrau vem do gear score (<see cref="Stats.GearScore"/>, ver <see cref="GearScore"/>):
/// abaixo de 500 sem aura; 1 a partir de 500, 2 de 1000, 3 de 1500, 4 de 2000, 5 de 2800, 6 de 3800, 7 de 4600
/// (o cliente tem a mesma tabela em scripts/aura.gd, Aura.DEGRAUS).
/// Servidor manda C1 09 FB 70 [id BE16 (como quem recebe ve o jogador)] [degrau 0-7] [GS LE16] [0 0] pra quem ve o jogador
/// quando ele entra no campo de visao (NewPlayersInScopePlugIn, o proprio incluso) e de novo pra todos quando ele troca
/// equipamento (InventoryStorage).
/// </summary>
public static class AuraForca
{
    /// <summary>Subcodigo do C1 FB.</summary>
    public const byte Codigo = 0x70;

    /// <summary>GS minimo de cada degrau (1 a 7).</summary>
    public static readonly int[] Degraus = [0, 500, 1000, 1500, 2000, 2800, 3800, 4600];

    /// <summary>O gear score do jogador agora.</summary>
    /// <param name="player">O jogador.</param>
    /// <returns>O gear score.</returns>
    public static int GsDe(Player player) => (int)(player.Attributes?[Stats.GearScore] ?? 0);

    /// <summary>O degrau da aura (0 a 7) de um gear score.</summary>
    /// <param name="gs">O gear score.</param>
    /// <returns>O degrau.</returns>
    public static int DegrauDe(int gs)
    {
        var d = 0;
        for (var i = 1; i < Degraus.Length; i++)
        {
            if (gs >= Degraus[i])
            {
                d = i;
            }
        }

        return d;
    }

    /// <summary>Monta o pacote do jogador <paramref name="alvo"/> como <paramref name="quemVe"/> enxerga.</summary>
    /// <param name="alvo">O jogador da aura.</param>
    /// <param name="quemVe">Quem recebe.</param>
    /// <returns>O pacote.</returns>
    public static byte[] Pacote(Player alvo, Player quemVe)
    {
        var gs = GsDe(alvo);
        var b = new byte[11];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFB;
        b[3] = Codigo;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(4), alvo.GetId(quemVe));
        b[6] = (byte)DegrauDe(gs);
        BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(7), (ushort)Math.Clamp(gs, 0, ushort.MaxValue));
        return b;
    }

    /// <summary>Manda a aura de <paramref name="alvo"/> pra <paramref name="quemVe"/>.</summary>
    /// <param name="quemVe">Quem recebe.</param>
    /// <param name="alvo">O jogador da aura.</param>
    /// <returns>A tarefa.</returns>
    public static async ValueTask EnviarAsync(Player quemVe, Player alvo)
    {
        if (DisputaDano.EnviarCru is not { } enviar || alvo.SelectedCharacter is null)
        {
            return;
        }

        try
        {
            await enviar(quemVe, Pacote(alvo, quemVe)).ConfigureAwait(false);
        }
        catch
        {
            // conexao caiu: nada a fazer
        }
    }

    /// <summary>Manda a aura de <paramref name="alvo"/> pra ele e pra todos que veem ele (trocou equipamento).</summary>
    /// <param name="alvo">O jogador da aura.</param>
    /// <returns>A tarefa.</returns>
    public static async ValueTask AvisarAsync(Player alvo)
    {
        if (alvo.SelectedCharacter is null || alvo.CurrentMap is null)
        {
            return;
        }

        var viuSi = false;
        await alvo.ForEachObservingAsync<Player>(
            p =>
            {
                viuSi |= p == alvo;
                return EnviarAsync(p, alvo);
            },
            true).ConfigureAwait(false);
        if (!viuSi)
        {
            await EnviarAsync(alvo, alvo).ConfigureAwait(false);
        }
    }
}
