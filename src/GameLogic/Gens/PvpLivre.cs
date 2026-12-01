// <copyright file="PvpLivre.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Gens;

/// <summary>
/// Mapas de PvP livre (08/11, o Murilo: "vulcano é free pvp sem pk"): qualquer um entra, com ou sem gens,
/// e matar ali nao deixa PK nem liga a legitima defesa. Os pontos de contribuicao do gens seguem como eram.
/// </summary>
public static class PvpLivre
{
    /// <summary>
    /// Os mapas (Vulcanus, 63).
    /// </summary>
    public static readonly IReadOnlySet<short> Mapas = new HashSet<short> { 63 };

    /// <summary>
    /// Os dois estao no mesmo mapa de PvP livre.
    /// </summary>
    /// <param name="atacante">Quem ataca.</param>
    /// <param name="alvo">Quem apanha.</param>
    /// <returns>Se a morte fica sem PK.</returns>
    public static bool Vale(Player atacante, Player alvo)
        => atacante.CurrentMap is { } mapa
           && mapa == alvo.CurrentMap
           && Mapas.Contains(mapa.Definition.Number);
}
