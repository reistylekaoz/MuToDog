// <copyright file="ExcellentTiersTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using Moq;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Attributes;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>
/// Tiers dos adicionais excelentes e das opcoes de asa (estudo mu-online, 04/11/2026).
/// </summary>
[TestFixture]
public class ExcellentTiersTest
{
    /// <summary>
    /// Velocidade de ataque: +15, +20, +25, +30, +40 do Comum ao Lendario; nivel fora de 1..5 vale Raro (+25).
    /// </summary>
    /// <param name="tier">O tier gravado na linha.</param>
    /// <param name="expected">O valor esperado.</param>
    [TestCase(1, 15f)]
    [TestCase(2, 20f)]
    [TestCase(3, 25f)]
    [TestCase(4, 30f)]
    [TestCase(5, 40f)]
    [TestCase(0, 25f)]
    public void AttackSpeed(int tier, float expected)
    {
        var item = this.GetItem(0);
        var link = this.GetLink(ItemOptionTypes.Excellent, Stats.AttackSpeedAny, tier);
        var result = ExcellentTiers.CreatePowerUps(link, item, this.GetAttributeSystem());
        Assert.That(result, Is.Not.Null);
        Assert.That(result!.Single().Value, Is.EqualTo(expected));
        Assert.That(result!.Single().AggregateType, Is.EqualTo(AggregateType.AddRaw));
    }

    /// <summary>
    /// Vida maxima excelente: multiplica por 1 + tier%.
    /// </summary>
    [Test]
    public void MaximumHealthPercent()
    {
        var link = this.GetLink(ItemOptionTypes.Excellent, Stats.MaximumHealth, 5);
        var result = ExcellentTiers.CreatePowerUps(link, this.GetItem(0), this.GetAttributeSystem())!.Single();
        Assert.That(result.Value, Is.EqualTo(1.05f).Within(0.0001f));
        Assert.That(result.AggregateType, Is.EqualTo(AggregateType.Multiplicate));
    }

    /// <summary>
    /// Chance de dano excelente: soma tier% como fracao.
    /// </summary>
    [Test]
    public void ExcellentDamageChance()
    {
        var link = this.GetLink(ItemOptionTypes.Excellent, Stats.ExcellentDamageChance, 2);
        var result = ExcellentTiers.CreatePowerUps(link, this.GetItem(0), this.GetAttributeSystem())!.Single();
        Assert.That(result.Value, Is.EqualTo(0.06f).Within(0.0001f));
    }

    /// <summary>
    /// Vida da asa de 2a: valor do tier + 5 por nivel do item (Incomum +11 = 50 + 55).
    /// </summary>
    [Test]
    public void WingHealthPlusItemLevel()
    {
        var link = this.GetLink(ItemOptionTypes.Wing, Stats.MaximumHealth, 2);
        var result = ExcellentTiers.CreatePowerUps(link, this.GetItem(11), this.GetAttributeSystem())!.Single();
        Assert.That(result.Value, Is.EqualTo(105f));
    }

    /// <summary>
    /// Opcao sem tier (a +4 normal) segue pelo caminho antigo.
    /// </summary>
    [Test]
    public void NormalOptionHasNoTier()
    {
        var link = this.GetLink(ItemOptionTypes.Option, Stats.MaximumHealth, 1);
        Assert.That(ExcellentTiers.CreatePowerUps(link, this.GetItem(0), this.GetAttributeSystem()), Is.Null);
    }

    /// <summary>
    /// O sorteio segue as chances aprovadas (50, 28, 15, 6, 1 por linha; 70, 25, 5 pra 1, 2, 3 linhas).
    /// </summary>
    [Test]
    public void RollFollowsChances()
    {
        var randomizer = Rand.GetRandomizer();
        const int n = 200_000;
        var tiers = new int[6];
        var lines = new int[4];
        for (var i = 0; i < n; i++)
        {
            tiers[ExcellentTiers.RollTier(randomizer)]++;
            lines[ExcellentTiers.RollLineCount(randomizer)]++;
        }

        TestContext.Out.WriteLine($"tiers: {string.Join(", ", tiers.Skip(1).Select(t => (100.0 * t / n).ToString("0.00")))}");
        TestContext.Out.WriteLine($"linhas: {string.Join(", ", lines.Skip(1).Select(t => (100.0 * t / n).ToString("0.00")))}");
        for (var t = 1; t <= 5; t++)
        {
            Assert.That(100.0 * tiers[t] / n, Is.EqualTo(ExcellentTiers.TierChances[t - 1]).Within(0.5));
        }

        for (var l = 1; l <= 3; l++)
        {
            Assert.That(100.0 * lines[l] / n, Is.EqualTo(ExcellentTiers.LineCountChances[l - 1]).Within(0.5));
        }
    }

    private ItemOptionLink GetLink(ItemOptionType type, AttributeDefinition target, int tier)
    {
        var option = new IncreasableItemOption
        {
            OptionType = type,
            Number = 1,
            PowerUpDefinition = new PowerUpDefinition { TargetAttribute = target },
        };
        return new ItemOptionLink { ItemOption = option, Level = tier };
    }

    private Item GetItem(byte level)
    {
        var definition = new Mock<ItemDefinition>();
        definition.Setup(d => d.BasePowerUpAttributes).Returns(new List<ItemBasePowerUpDefinition>());
        var item = new Mock<Item>();
        item.SetupAllProperties();
        item.Object.Definition = definition.Object;
        item.Object.ItemSlot = 0;
        item.Object.Level = level;
        return item.Object;
    }

    private AttributeSystem GetAttributeSystem() => new(Enumerable.Empty<IAttribute>(), Enumerable.Empty<IAttribute>(), Enumerable.Empty<AttributeRelationship>());
}
