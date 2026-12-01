// <copyright file="InventoryConstants.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.DataModel;

/// <summary>
/// The constants for the players inventory.
/// </summary>
public static class InventoryConstants
{
    /// <summary>
    /// The first equippable item slot index.
    /// </summary>
    public static readonly byte FirstEquippableItemSlotIndex = 0;

    /// <summary>
    /// The last equippable item slot index.
    /// </summary>
    public static readonly byte LastEquippableItemSlotIndex = 11;

    /// <summary>
    /// The equippable slots count.
    /// </summary>
    public static readonly byte EquippableSlotsCount = (byte)(LastEquippableItemSlotIndex - FirstEquippableItemSlotIndex + 1);

    /// <summary>
    /// The left hand inventory slot index.
    /// </summary>
    public static readonly byte LeftHandSlot = 0;

    /// <summary>
    /// The right hand inventory slot index.
    /// </summary>
    public static readonly byte RightHandSlot = 1;

    /// <summary>
    /// The helm inventory slot index.
    /// </summary>
    public static readonly byte HelmSlot = 2;

    /// <summary>
    /// The armor inventory slot index.
    /// </summary>
    public static readonly byte ArmorSlot = 3;

    /// <summary>
    /// The pants inventory slot index.
    /// </summary>
    public static readonly byte PantsSlot = 4;

    /// <summary>
    /// The gloves inventory slot index.
    /// </summary>
    public static readonly byte GlovesSlot = 5;

    /// <summary>
    /// The boots inventory slot index.
    /// </summary>
    public static readonly byte BootsSlot = 6;

    /// <summary>
    /// The wings inventory slot index.
    /// </summary>
    public static readonly byte WingsSlot = 7;

    /// <summary>
    /// The pet inventory slot index. Since the companion pets got their own slot (<see cref="CompanionPetSlot"/>),
    /// this one only holds the mounts (Uniria, Dinorant, Dark Horse and Fenrir).
    /// </summary>
    public static readonly byte PetSlot = 8;

    /// <summary>
    /// The slot of the companion pets which are no mount (Guardian Angel, Imp, Demon, Spirit of Guardian and the cash shop pets).
    /// It lives right after the two earrings; the 4 bits of the appearance change message make it slot 15.
    /// </summary>
    public static readonly byte CompanionPetSlot = 239;

    /// <summary>
    /// The pendant inventory slot index.
    /// </summary>
    public static readonly byte PendantSlot = 9;

    /// <summary>
    /// The right earring slot (same index as the season 21 client). It lives after the personal store, so the bag indexes of S6 stay the same.
    /// </summary>
    public static readonly byte EarringRightSlot = 237;

    /// <summary>
    /// The left earring slot (same index as the season 21 client).
    /// </summary>
    public static readonly byte EarringLeftSlot = 238;

    /// <summary>
    /// Determines whether the inventory slot holds an equipped item (slots 0 to 11, the two earrings and the companion pet).
    /// </summary>
    /// <param name="slot">The inventory slot.</param>
    /// <returns><c>true</c>, if an item in this slot is worn.</returns>
    public static bool IsEquippedSlot(int slot)
    {
        return (slot >= FirstEquippableItemSlotIndex && slot <= LastEquippableItemSlotIndex)
               || slot == EarringRightSlot
               || slot == EarringLeftSlot
               || slot == CompanionPetSlot;
    }

    /// <summary>
    /// The first ring inventory slot index.
    /// </summary>
    public static readonly byte Ring1Slot = 10;

    /// <summary>
    /// The second ring inventory slot index.
    /// </summary>
    public static readonly byte Ring2Slot = 11;

    /// <summary>
    /// The size of a row.
    /// </summary>
    public static readonly int RowSize = 8;

    /// <summary>
    /// Number of rows in the inventory.
    /// </summary>
    public static readonly byte InventoryRows = 8;

    /// <summary>
    /// The maximum number of extensions.
    /// </summary>
    public static readonly byte MaximumNumberOfExtensions = 4;

    /// <summary>
    /// The number of rows of one extension.
    /// </summary>
    public static readonly byte RowsOfOneExtension = 4;

    /// <summary>
    /// Number of rows of the inventory extension.
    /// </summary>
    public static readonly byte AllInventoryExtensionRows = (byte)(MaximumNumberOfExtensions * RowsOfOneExtension);

    /// <summary>
    /// Index of the first personal store slot.
    /// 12 = number of wearable item slots
    /// 64 = number of inventory slots.
    /// </summary>
    public static readonly byte FirstExtensionItemSlotIndex = (byte)(
        EquippableSlotsCount + // 12
        (InventoryRows * RowSize)); // 64

    /// <summary>
    /// Index of the first personal store slot.
    /// 12 = number of wearable item slots
    /// 64 = number of inventory slots
    /// 128 = number of extended inventory slots (64 are hidden in game, S6E3).
    /// </summary>
    /// <remarks>
    /// TODO: This is only valid in season 6! Before, there are no extensions and the store begins earlier.
    /// </remarks>
    public static readonly byte FirstStoreItemSlotIndex = (byte)(
        EquippableSlotsCount + // 12
        (InventoryRows * RowSize) + // 64
        (AllInventoryExtensionRows * RowSize)); // 128

    /// <summary>
    /// The number of personal store rows.
    /// </summary>
    public static readonly byte StoreRows = 4;

    /// <summary>
    /// The size of the personal store.
    /// </summary>
    public static readonly byte StoreSize = (byte)(StoreRows * RowSize);

    /// <summary>
    /// The number of temporary storage rows.
    /// </summary>
    public static readonly byte TemporaryStorageRows = 4;

    /// <summary>
    /// The number of temporary storage slots.
    /// </summary>
    public static readonly byte TemporaryStorageSize = (byte)(TemporaryStorageRows * RowSize);

    /// <summary>
    /// The number of rows in the warehouse (vault).
    /// </summary>
    public static readonly byte WarehouseRows = 15;

    /// <summary>
    /// The number of warehouse item slots.
    /// </summary>
    public static readonly byte WarehouseSize = (byte)(WarehouseRows * RowSize);

    /// <summary>
    /// Gets the size of the inventory with the specified number of extensions.
    /// </summary>
    /// <param name="numberOfExtensions">The number of inventory extensions.</param>
    /// <returns>The size of the inventory.</returns>
    public static byte GetInventorySize(int numberOfExtensions)
    {
        var size = EquippableSlotsCount +
                   (InventoryRows * RowSize) +
                   (RowsOfOneExtension * RowSize * Math.Max(Math.Min(numberOfExtensions, MaximumNumberOfExtensions), 0));

        return (byte)size;
    }
}