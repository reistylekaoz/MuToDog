// <copyright file="Spirit.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.IO;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.ItemCrafting;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlayerActions.Craftings;
using MUnique.OpenMU.GameLogic.PlayerActions.Items;
using MUnique.OpenMU.GameLogic.Views.Inventory;
using MUnique.OpenMU.GameLogic.Views.NPC;

/// <summary>
/// estudo (13/11/2026, rodada 29, no jeito do SpiritItem.xml da MuDream): Dragon Spirit, 5 dragoezinhos (13:450 a 454,
/// um por cor) que vestem no slot do pet. Cada nivel (0 a 27) da vida, defesa, dano, todos os status, SD % e dano PvM %;
/// a durabilidade (255) corta o bonus em faixas de 10 % (piso de dur x 10 / 255) ate 0, e o spirit nao some em 0.
/// Conserto por zen (C1 FB 61 [slot]); sobe de nivel no Chaos Machine com as joias da casa (SpiritCrafting).
/// O nivel mora no PetExperience do item (o Level do item vai ate 15 no pacote); no pacote do item ele vai no ultimo
/// byte dos sockets como 0xC0 | nivel (ItemSerializer). Os numeros moram no spirit.json do lado do servidor
/// (ferramentas/spirit.py gera ele e o do cliente). Pacotes no C1 FB (BancoJoiasHandlerPlugIn): 60 [slot] pede a ficha,
/// 61 [slot] conserta. Servidor: C1 FB 60 [slot, nivel, durabilidade, faixa (0 a 10), preco do conserto LE32].
/// </summary>
public static class Spirit
{
    private static Dados? _dados;

    /// <summary>Os numeros (le o spirit.json uma vez).</summary>
    public static Dados Config => _dados ??= Ler();

    /// <summary>Se o item e um Dragon Spirit.</summary>
    /// <param name="item">O item.</param>
    /// <returns>true se e.</returns>
    public static bool E(Item? item) => item?.Definition is { } d && Tabela(d.Group, d.Number) is not null;

    /// <summary>A tabela de bonus de um spirit (null se nao e).</summary>
    /// <param name="grupo">O grupo.</param>
    /// <param name="numero">O numero.</param>
    /// <returns>A tabela [nivel][tipo].</returns>
    public static ItemSpirit? Tabela(int grupo, int numero)
        => grupo == Config.Grupo ? Config.Itens.FirstOrDefault(i => i.Numero == numero) : null;

    /// <summary>O nivel do spirit (0 a 27).</summary>
    /// <param name="item">O item.</param>
    /// <returns>O nivel.</returns>
    public static int Nivel(Item item) => Math.Clamp(item.PetExperience, 0, Math.Max(0, Config.Niveis - 1));

    /// <summary>A faixa da durabilidade, de 0 a 10 (255 = 10, 230 = 9, 128 = 5, 25 = 0).</summary>
    /// <param name="durabilidade">A durabilidade.</param>
    /// <returns>A faixa.</returns>
    public static int Faixa(double durabilidade)
    {
        var max = Config.Durabilidade.Maxima;
        var f = Config.Durabilidade.Faixas;
        return Math.Clamp((int)Math.Floor(Math.Min(durabilidade, max) * f / max + 1e-9), 0, f);
    }

    /// <summary>O quanto do bonus vale com essa durabilidade (0 a 1, em faixas de 10 %).</summary>
    /// <param name="item">O item.</param>
    /// <returns>O fator.</returns>
    public static float Fator(Item item) => (float)Faixa(item.Durability) / Config.Durabilidade.Faixas;

    /// <summary>Os bonus (tipo, valor) do spirit no nivel e na durabilidade de agora.</summary>
    /// <param name="item">O item.</param>
    /// <returns>Os pares tipo e valor (vazio se nao e spirit).</returns>
    public static IEnumerable<(string Tipo, float Valor)> Bonus(Item item)
    {
        if (item.Definition is not { } d || Tabela(d.Group, d.Number) is not { } t)
        {
            yield break;
        }

        var linha = t.Bonus[Math.Min(Nivel(item), t.Bonus.Length - 1)];
        var fator = Fator(item);
        for (var i = 0; i < Config.Ordem.Length && i < linha.Length; i++)
        {
            yield return (Config.Ordem[i], linha[i] * fator);
        }
    }

    /// <summary>Os power ups do spirit vestido (chamado no ItemPowerUpFactory.GetPowerUps).</summary>
    /// <param name="item">O item.</param>
    /// <param name="attributeHolder">Os atributos do dono.</param>
    /// <returns>Os power ups.</returns>
    public static IEnumerable<PowerUpWrapper> GetPowerUps(Item item, AttributeSystem attributeHolder)
    {
        if (item.ItemSlot != InventoryConstants.PetSlot || !E(item))
        {
            yield break;
        }

        foreach (var (tipo, valor) in Bonus(item))
        {
            if (valor == 0)
            {
                continue;
            }

            foreach (var (alvo, elemento) in Alma.Bonus(tipo, valor))
            {
                yield return new PowerUpWrapper(elemento, alvo, attributeHolder);
            }
        }
    }

    /// <summary>O preco do conserto ate 255: (255 - dur) / 255 x zen x (1 + nivel x por_nivel).</summary>
    /// <param name="item">O item.</param>
    /// <returns>O preco em zen.</returns>
    public static int PrecoConserto(Item item)
    {
        var max = Config.Durabilidade.Maxima;
        var falta = Math.Max(0, max - (int)item.Durability);
        return (int)Math.Ceiling(falta / (double)max * Config.Conserto.Zen * (1 + (Nivel(item) * Config.Conserto.PorNivel)));
    }

    /// <summary>Conserta o spirit do slot da mochila (vestido ou nao). Devolve o erro (null deu certo).</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="slot">O slot.</param>
    /// <returns>O erro, ou null.</returns>
    public static async ValueTask<string?> ConsertarAsync(Player player, byte slot)
    {
        if (player.Inventory?.GetItem(slot) is not { } item || !E(item))
        {
            return "Nao ha Dragon Spirit nesse lugar.";
        }

        var antes = (int)item.Durability;
        if (antes >= Config.Durabilidade.Maxima)
        {
            return "O Dragon Spirit ja esta inteiro.";
        }

        var preco = PrecoConserto(item);
        if (!player.TryRemoveMoney(preco))
        {
            return $"Zen insuficiente: o conserto custa {preco:N0}.";
        }

        await player.InvokeViewPlugInAsync<IUpdateMoneyPlugIn>(p => p.UpdateMoneyAsync()).ConfigureAwait(false);
        item.Durability = Config.Durabilidade.Maxima;
        await player.InvokeViewPlugInAsync<IItemDurabilityChangedPlugIn>(p => p.ItemDurabilityChangedAsync(item, false)).ConfigureAwait(false);
        if (slot == InventoryConstants.PetSlot && player.Inventory.AsInventoryStorage is { } inv)
        {
            await inv.RaiseEquippedItemsChangedAsync(item, true, true).ConfigureAwait(false);
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        player.Logger.LogInformation("Spirit: {0} consertou {1} de {2} pra {3} por {4} zen", player.Name, item.Definition!.Name.ValueInNeutralLanguage, antes, (int)item.Durability, preco);
        await player.ShowBlueMessageAsync($"Dragon Spirit consertado por {preco:N0} zen.").ConfigureAwait(false);
        return null;
    }

    /// <summary>Manda a ficha do spirit do slot: C1 FB 60 [slot, nivel, durabilidade, faixa, preco LE32] e escreve no log.</summary>
    /// <param name="player">O jogador.</param>
    /// <param name="slot">O slot.</param>
    public static async ValueTask EnviarAsync(Player player, byte slot)
    {
        var item = player.Inventory?.GetItem(slot);
        var b = new byte[12];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFB;
        b[3] = 0x60;
        b[4] = slot;
        if (E(item))
        {
            b[5] = (byte)Nivel(item!);
            b[6] = (byte)Math.Clamp((int)item!.Durability, 0, 255);
            b[7] = (byte)Faixa(item.Durability);
            BitConverter.TryWriteBytes(b.AsSpan(8), PrecoConserto(item));
            if (player.Attributes is { } a)
            {
                var bonus = string.Join(" ", Bonus(item).Select(x => $"{x.Tipo} +{x.Valor:0.##}"));
                player.Logger.LogInformation(
                    "Spirit: {0} slot {1} {2} nivel {3} dur {4} ({5}%): {6} · dano base +{7}, forca {8}, vida max {9}, sd max {10}, defesa base {11}",
                    player.Name,
                    slot,
                    item.Definition!.Name.ValueInNeutralLanguage,
                    b[5],
                    b[6],
                    b[7] * 10,
                    slot == InventoryConstants.PetSlot ? bonus : "(na mochila, sem bonus)",
                    a[Stats.BaseDamageBonus],
                    a[Stats.TotalStrength],
                    a[Stats.MaximumHealth],
                    a[Stats.MaximumShield],
                    a[Stats.DefenseBase]);
            }
        }
        else if (player.Attributes is { } a)
        {
            b[5] = 0xFF;
            player.Logger.LogInformation(
                "Spirit: {0} slot {1} sem spirit · dano base +{2}, forca {3}, vida max {4}, sd max {5}, defesa base {6}",
                player.Name,
                slot,
                a[Stats.BaseDamageBonus],
                a[Stats.TotalStrength],
                a[Stats.MaximumHealth],
                a[Stats.MaximumShield],
                a[Stats.DefenseBase]);
        }

        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, b).ConfigureAwait(false);
        }
    }

    /// <summary>O quanto o spirit gasta: o dano por ponto de durabilidade e DamagePerOnePetDurability x isso.</summary>
    /// <returns>O divisor.</returns>
    public static double Desgaste() => Math.Max(1, Config.Desgaste);

    private static Dados Ler()
    {
        var arquivo = Path.Combine(AppContext.BaseDirectory, "spirit.json");
        if (!File.Exists(arquivo))
        {
            return new Dados();
        }

        var o = new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower, PropertyNameCaseInsensitive = true };
        return JsonSerializer.Deserialize<Dados>(File.ReadAllText(arquivo), o) ?? new Dados();
    }

    /// <summary>O spirit.json.</summary>
    public sealed class Dados
    {
        /// <summary>Gets or sets o grupo dos itens.</summary>
        public int Grupo { get; set; } = 13;

        /// <summary>Gets or sets quantos niveis (0 a niveis - 1).</summary>
        public int Niveis { get; set; } = 28;

        /// <summary>Gets or sets a ordem dos tipos em cada linha da tabela.</summary>
        public string[] Ordem { get; set; } = [];

        /// <summary>Gets or sets os itens.</summary>
        public ItemSpirit[] Itens { get; set; } = [];

        /// <summary>Gets or sets a durabilidade.</summary>
        public Dur Durabilidade { get; set; } = new();

        /// <summary>Gets or sets o conserto.</summary>
        public Preco Conserto { get; set; } = new();

        /// <summary>Gets or sets o desgaste (dano por ponto = DamagePerOnePetDurability x desgaste).</summary>
        public double Desgaste { get; set; } = 20;

        /// <summary>Gets or sets as joias da receita [grupo, numero]: Shimmer, Luck e Skill.</summary>
        public int[][] Joias { get; set; } = [];

        /// <summary>Gets or sets as receitas, de cada nivel pro proximo.</summary>
        public Receita[] Receitas { get; set; } = [];
    }

    /// <summary>Um spirit.</summary>
    public sealed class ItemSpirit
    {
        /// <summary>Gets or sets o numero do item.</summary>
        public int Numero { get; set; }

        /// <summary>Gets or sets o nome.</summary>
        public string Nome { get; set; } = string.Empty;

        /// <summary>Gets or sets a tabela [nivel][tipo na ordem].</summary>
        public float[][] Bonus { get; set; } = [];
    }

    /// <summary>A durabilidade.</summary>
    public sealed class Dur
    {
        /// <summary>Gets or sets a maxima.</summary>
        public int Maxima { get; set; } = 255;

        /// <summary>Gets or sets quantas faixas.</summary>
        public int Faixas { get; set; } = 10;
    }

    /// <summary>O preco do conserto.</summary>
    public sealed class Preco
    {
        /// <summary>Gets or sets o zen de 0 a 255 no nivel 0.</summary>
        public double Zen { get; set; } = 500000;

        /// <summary>Gets or sets quanto cada nivel soma (fracao).</summary>
        public double PorNivel { get; set; } = 0.2;
    }

    /// <summary>A receita de um nivel pro proximo.</summary>
    public sealed class Receita
    {
        /// <summary>Gets or sets o nivel de onde sobe.</summary>
        public int De { get; set; }

        /// <summary>Gets or sets quantas de cada joia (na ordem de Dados.Joias).</summary>
        public int[] Joias { get; set; } = [];

        /// <summary>Gets or sets o zen.</summary>
        public int Zen { get; set; }

        /// <summary>Gets or sets a chance em %.</summary>
        public int Taxa { get; set; }
    }
}

/// <summary>
/// Sobe o Dragon Spirit um nivel no Chaos Machine (estudo, rodada 29): o spirit e as joias da casa da receita do nivel
/// dele (spirit.json, exatamente essas quantidades, pilhas somadas), mais o zen. Deu certo: nivel + 1. Falhou: o spirit
/// fica como estava e as joias somem.
/// </summary>
public class SpiritCrafting : BaseItemCraftingHandler
{
    /// <inheritdoc />
    public override CraftingResult? TryGetRequiredItems(Player player, out IList<CraftingRequiredItemLink> items, out byte successRateByItems)
    {
        successRateByItems = 0;
        items = new List<CraftingRequiredItemLink>();
        var entrada = player.TemporaryStorage?.Items.ToList() ?? [];
        var spirits = entrada.Where(Spirit.E).ToList();
        if (spirits.Count == 0)
        {
            return CraftingResult.LackingMixItems;
        }

        if (spirits.Count > 1)
        {
            return CraftingResult.TooManyItems;
        }

        var spirit = spirits[0];
        var nivel = Spirit.Nivel(spirit);
        if (nivel >= Spirit.Config.Niveis - 1 || Spirit.Config.Receitas.FirstOrDefault(r => r.De == nivel) is not { } receita)
        {
            return CraftingResult.IncorrectMixItems;
        }

        entrada.Remove(spirit);
        items.Add(new CraftingRequiredItemLink(spirit.GetAsEnumerable(), new TransientItemCraftingRequiredItem
        {
            PossibleItems = { spirit.Definition! }, MinimumAmount = 1, MaximumAmount = 1, Reference = 1,
            SuccessResult = MixResult.StaysAsIs, FailResult = MixResult.StaysAsIs,
        }));
        for (var i = 0; i < Spirit.Config.Joias.Length && i < receita.Joias.Length; i++)
        {
            var (g, n) = (Spirit.Config.Joias[i][0], Spirit.Config.Joias[i][1]);
            var pilhas = entrada.Where(x => x.Definition?.Group == g && x.Definition.Number == n).ToList();
            var tem = pilhas.Sum(x => Math.Max(1, (int)x.Durability));
            if (tem < receita.Joias[i])
            {
                return CraftingResult.LackingMixItems;
            }

            if (tem > receita.Joias[i])
            {
                return CraftingResult.TooManyItems;
            }

            pilhas.ForEach(x => entrada.Remove(x));
            if (pilhas.Count > 0)
            {
                items.Add(new CraftingRequiredItemLink(pilhas, new TransientItemCraftingRequiredItem
                {
                    PossibleItems = { pilhas[0].Definition! }, MinimumAmount = (byte)pilhas.Count, MaximumAmount = (byte)pilhas.Count,
                }));
            }
        }

        if (entrada.Count > 0)
        {
            return CraftingResult.TooManyItems;
        }

        successRateByItems = (byte)Math.Clamp(receita.Taxa, 0, 100);
        return null;
    }

    /// <inheritdoc />
    protected override int GetPrice(byte successRate, IList<CraftingRequiredItemLink> requiredItems)
    {
        var spirit = requiredItems.First(i => i.ItemRequirement.Reference == 1).Items.First();
        return Spirit.Config.Receitas.FirstOrDefault(r => r.De == Spirit.Nivel(spirit))?.Zen ?? 0;
    }

    /// <inheritdoc />
    protected override ValueTask<List<Item>> CreateOrModifyResultItemsAsync(IList<CraftingRequiredItemLink> requiredItems, Player player, byte socketSlot, byte successRate)
    {
        var spirit = requiredItems.First(i => i.ItemRequirement.Reference == 1).Items.First();
        var antes = Spirit.Nivel(spirit);
        spirit.PetExperience = antes + 1;
        player.Logger.LogInformation("Spirit: {0} subiu {1} do nivel {2} pro {3} (chance {4}%)", player.Name, spirit.Definition!.Name.ValueInNeutralLanguage, antes, spirit.PetExperience, successRate);
        return ValueTask.FromResult(new List<Item> { spirit });
    }
}
