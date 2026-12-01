// <copyright file="EarringSlotTests.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using Microsoft.Extensions.Logging.Abstractions;
using Moq;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.PlayerActions.Items;
using MUnique.OpenMU.Persistence.InMemory;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Tests for the two earring slots (237 right, 238 left) of the season 21 earrings.
/// </summary>
[TestFixture]
public class EarringSlotTests
{
    /// <summary>
    /// Wearing the left earring adds its base power ups, taking it off removes them.
    /// </summary>
    [Test]
    public async ValueTask EarringAddsAndRemovesBonusAsync()
    {
        var player = await CreateTestPlayerAsync().ConfigureAwait(false);
        var earring = CreateItem(CreateEarring(player, InventoryConstants.EarringLeftSlot, 17, 20, 15));
        await player.Inventory!.AddItemAsync(20, earring).ConfigureAwait(false);
        var minBefore = player.Attributes![Stats.MinimumPhysBaseDmg];
        var maxBefore = player.Attributes[Stats.MaximumWizBaseDmg];
        var defBefore = player.Attributes[Stats.DefenseBase];

        var action = new MoveItemAction();
        await action.MoveItemAsync(player, 20, Storages.Inventory, InventoryConstants.EarringLeftSlot, Storages.Inventory).ConfigureAwait(false);

        Assert.That(player.Inventory.GetItem(InventoryConstants.EarringLeftSlot), Is.SameAs(earring));
        Assert.That(player.Inventory.GetItem(20), Is.Null);
        Assert.That(player.Inventory.EquippedItems, Does.Contain(earring));
        Assert.That(player.Attributes[Stats.MinimumPhysBaseDmg] - minBefore, Is.EqualTo(17));
        Assert.That(player.Attributes[Stats.MaximumWizBaseDmg] - maxBefore, Is.EqualTo(20));
        Assert.That(player.Attributes[Stats.DefenseBase] - defBefore, Is.EqualTo(15));

        await action.MoveItemAsync(player, InventoryConstants.EarringLeftSlot, Storages.Inventory, 21, Storages.Inventory).ConfigureAwait(false);

        Assert.That(player.Inventory.GetItem(21), Is.SameAs(earring));
        Assert.That(player.Inventory.GetItem(InventoryConstants.EarringLeftSlot), Is.Null);
        Assert.That(player.Attributes[Stats.MinimumPhysBaseDmg], Is.EqualTo(minBefore));
        Assert.That(player.Attributes[Stats.DefenseBase], Is.EqualTo(defBefore));
    }

    /// <summary>
    /// The left earring doesn't go into the right slot, and other items don't go into the earring slots.
    /// </summary>
    [Test]
    public async ValueTask WrongSlotIsRefusedAsync()
    {
        var player = await CreateTestPlayerAsync().ConfigureAwait(false);
        var earring = CreateItem(CreateEarring(player, InventoryConstants.EarringLeftSlot, 17, 20, 15));
        var ring = CreateItem(CreateEarring(player, 10, 1, 1, 1));
        await player.Inventory!.AddItemAsync(20, earring).ConfigureAwait(false);
        await player.Inventory.AddItemAsync(30, ring).ConfigureAwait(false);

        var action = new MoveItemAction();
        await action.MoveItemAsync(player, 20, Storages.Inventory, InventoryConstants.EarringRightSlot, Storages.Inventory).ConfigureAwait(false);
        await action.MoveItemAsync(player, 30, Storages.Inventory, InventoryConstants.EarringLeftSlot, Storages.Inventory).ConfigureAwait(false);

        Assert.That(player.Inventory.GetItem(20), Is.SameAs(earring));
        Assert.That(player.Inventory.GetItem(30), Is.SameAs(ring));
        Assert.That(player.Inventory.GetItem(InventoryConstants.EarringRightSlot), Is.Null);
        Assert.That(player.Inventory.GetItem(InventoryConstants.EarringLeftSlot), Is.Null);
    }

    /// <summary>
    /// Both earrings stay worn after leaving and entering the game again, and the bag keeps its free slots.
    /// </summary>
    [Test]
    public async ValueTask EarringsStayAfterRelogAsync()
    {
        var player = await CreateTestPlayerAsync().ConfigureAwait(false);
        var character = player.SelectedCharacter!;
        var left = CreateItem(CreateEarring(player, InventoryConstants.EarringLeftSlot, 17, 20, 15));
        var right = CreateItem(CreateEarring(player, InventoryConstants.EarringRightSlot, 37, 40, 25));
        var freeBefore = player.Inventory!.FreeSlots.Count();
        await player.Inventory.AddItemAsync(InventoryConstants.EarringLeftSlot, left).ConfigureAwait(false);
        await player.Inventory.AddItemAsync(InventoryConstants.EarringRightSlot, right).ConfigureAwait(false);
        Assert.That(player.Inventory.FreeSlots.Count(), Is.EqualTo(freeBefore));
        Assert.That(player.Inventory.CheckInvSpace(left), Is.LessThan(InventoryConstants.FirstExtensionItemSlotIndex));

        await player.RemoveFromGameAsync().ConfigureAwait(false);
        await player.SetSelectedCharacterAsync(character).ConfigureAwait(false);

        Assert.That(player.Inventory!.GetItem(InventoryConstants.EarringLeftSlot), Is.SameAs(left));
        Assert.That(player.Inventory.GetItem(InventoryConstants.EarringRightSlot), Is.SameAs(right));
        Assert.That(player.Attributes![Stats.MinimumCurseBaseDmg], Is.EqualTo(17 + 37));
        Assert.That(player.Attributes[Stats.DefenseBase], Is.EqualTo(15 + 25));
    }

    private static ItemDefinition CreateEarring(Player player, int slot, int min, int max, int defense)
    {
        var slotType = new Mock<ItemSlotType>();
        slotType.SetupAllProperties();
        slotType.Setup(s => s.ItemSlots).Returns(new List<int> { slot });
        var definition = new Mock<ItemDefinition>();
        definition.SetupAllProperties();
        definition.Setup(d => d.QualifiedCharacters).Returns(new List<CharacterClass> { player.SelectedCharacter!.CharacterClass! });
        definition.Setup(d => d.Requirements).Returns(new List<AttributeRequirement>());
        definition.Setup(d => d.PossibleItemSetGroups).Returns(new List<ItemSetGroup>());
        definition.Setup(d => d.PossibleItemOptions).Returns(new List<ItemOptionDefinition>());
        definition.Setup(d => d.BasePowerUpAttributes).Returns(new List<ItemBasePowerUpDefinition>
        {
            PowerUp(Stats.MinimumPhysBaseDmg, min), PowerUp(Stats.MaximumPhysBaseDmg, max),
            PowerUp(Stats.MinimumWizBaseDmg, min), PowerUp(Stats.MaximumWizBaseDmg, max),
            PowerUp(Stats.MinimumCurseBaseDmg, min), PowerUp(Stats.MaximumCurseBaseDmg, max),
            PowerUp(Stats.DefenseBase, defense),
        });
        definition.Object.ItemSlot = slotType.Object;
        definition.Object.Width = 1;
        definition.Object.Height = 1;
        definition.Object.Durability = 130;
        return definition.Object;
    }

    private static ItemBasePowerUpDefinition PowerUp(AttributeDefinition attribute, int value)
    {
        return new ItemBasePowerUpDefinition { TargetAttribute = attribute, BaseValue = value };
    }

    private static Item CreateItem(ItemDefinition definition)
    {
        var item = new Mock<Item>();
        item.SetupAllProperties();
        item.Setup(i => i.ItemOptions).Returns(new List<ItemOptionLink>());
        item.Setup(i => i.ItemSetGroups).Returns(new List<ItemOfItemSet>());
        item.Object.Definition = definition;
        item.Object.Durability = definition.Durability;
        return item.Object;
    }

    private static async ValueTask<Player> CreateTestPlayerAsync()
    {
        var gameConfig = new Mock<GameConfiguration>();
        gameConfig.SetupAllProperties();
        gameConfig.Setup(c => c.Maps).Returns(new List<GameMapDefinition>());
        gameConfig.Setup(c => c.Items).Returns(new List<ItemDefinition>());
        gameConfig.Setup(c => c.Skills).Returns(new List<Skill>());
        gameConfig.Setup(c => c.PlugInConfigurations).Returns(new List<PlugInConfiguration>());
        gameConfig.Setup(c => c.CharacterClasses).Returns(new List<CharacterClass>());
        gameConfig.Setup(c => c.Attributes).Returns(new List<AttributeDefinition>());
        gameConfig.Setup(c => c.GlobalAttributeCombinations).Returns(new List<AttributeRelationship>());
        gameConfig.Setup(c => c.GlobalBaseAttributeValues).Returns(new List<ConstValueAttribute>
        {
            new(1, Stats.MoneyAmountRate),
        });
        var map = new Mock<GameMapDefinition>();
        map.SetupAllProperties();
        map.Setup(m => m.DropItemGroups).Returns(new List<DropItemGroup>());
        map.Setup(m => m.MonsterSpawns).Returns(new List<MonsterSpawnArea>());
        map.Object.TerrainData = new byte[ushort.MaxValue + 3];
        gameConfig.Object.RecoveryInterval = int.MaxValue;
        gameConfig.Object.Maps.Add(map.Object);

        var mapInitializer = new MapInitializer(gameConfig.Object, new NullLogger<MapInitializer>(), NullDropGenerator.Instance, null);
        var gameContext = new GameContext(
            gameConfig.Object,
            new InMemoryPersistenceContextProvider(),
            mapInitializer,
            new NullLoggerFactory(),
            new PlugInManager(null, new NullLoggerFactory(), null, null),
            NullDropGenerator.Instance,
            new ConfigurationChangeMediator());
        mapInitializer.PlugInManager = gameContext.PlugInManager;
        mapInitializer.PathFinderPool = gameContext.PathFinderPool;
        return await PlayerTestHelper.CreatePlayerAsync(gameContext).ConfigureAwait(false);
    }
}
