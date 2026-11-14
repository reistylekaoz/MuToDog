// <copyright file="TaxaDanoClasse.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

/// <summary>
/// Taxa de dano final por classe, o mesmo botao do IGCN x6 (IGC_CalcCharacter.ini, [PvMDamage] XXPvMDamageRate e
/// [PvPDamage] XXToYY_PvPDamageRate: "final damage is 10000, XXPvMDamageRate = 10, final damage will be then 1000").
/// No IGCN vem tudo em 100. Estudo mu-online, 14/11/2026 (pedido do Murilo: "o dano do RF estava muito alto em
/// comparacao com os outros"): com os mesmos status (32767) o RF tem o dano base de duas fontes (FOR/5 + VIT/12,
/// igual ao original), o mesmo multiplicador de skill do DK (50 + VIT/10 contra 200 + ENE/10) e o Killing Blow,
/// o Dragon Roar e o Chain Drive dao 4 golpes cheios por uso (o DK da 1). Medido em godot/testes/dano_classes.sh:
/// Killing Blow 10,0 mi por uso contra 0,9 mi do Death Stab. Decisao de balanceamento (nao e bug): o RF fica com 25%
/// ("os 4 golpes valem 1"), e o Killing Blow segue uns 2x o Death Stab com o mesmo equipamento.
/// </summary>
public static class TaxaDanoClasse
{
    /// <summary>Taxa em % pelo numero da classe (CharacterClass.Number); classe fora da lista fica em 100.</summary>
    private static readonly Dictionary<byte, int> Taxas = new()
    {
        { 24, 25 }, // Rage Fighter
        { 25, 25 }, // Fist Master
    };

    /// <summary>Aplica a taxa da classe do atacante no dano final (PvM e PvP).</summary>
    /// <param name="attacker">Quem bate (so jogador; pet e invocacao ficam como estao).</param>
    /// <param name="dmg">O dano final.</param>
    /// <returns>O dano com a taxa.</returns>
    public static int Aplicar(IAttacker attacker, int dmg)
    {
        if (dmg <= 1 || attacker is not Player { SelectedCharacter.CharacterClass: { } classe }
            || !Taxas.TryGetValue(classe.Number, out var taxa) || taxa == 100)
        {
            return dmg;
        }

        return Math.Max(1, (int)((long)dmg * taxa / 100));
    }
}
