// <copyright file="ChavesEstudo.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

/// <summary>
/// Estudo (14/11): chaves que ligam e desligam regras do servidor numa linha so.
/// </summary>
public static class ChavesEstudo
{
    /// <summary>
    /// Flechas ilimitadas: arco com Arrows (4,15), crossbow com Bolt (4,7) e a aljava (4,30) atiram sem gastar
    /// durabilidade. A municao continua obrigatoria na mao esquerda. false volta ao gasto de 1 por tiro do OpenMU.
    /// </summary>
    public const bool FlechasIlimitadas = true;

    /// <summary>
    /// Master tree: false recusa aprender ou subir skill master (as ja aprendidas continuam valendo, congeladas;
    /// os pontos de master seguem acumulando). true religa. No cliente a chave e Jogo.MASTER_TREE_LIGADA.
    /// </summary>
    public const bool MasterTreeLigada = false;
}
