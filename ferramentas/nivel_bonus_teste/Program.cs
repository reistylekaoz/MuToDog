// Prova do bonus de +13, +14 e +15 (ItemLevelBonus) no servidor: monta o item, soma os power ups num AttributeSystem e confere.
// Uso: dotnet run -c Release (com PATH e DOTNET_ROOT no ~/.dotnet)
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;

var falhas = 0;
float Medir(byte grupo, int[] slots, byte nivel, AttributeDefinition a)
{
    var def = new ItemDefinition { Group = grupo, ItemSlot = new Slot(slots) };
    var item = new Item { Definition = def, Level = nivel };
    var sys = new AttributeSystem(Array.Empty<IAttribute>(), Array.Empty<IAttribute>(), Array.Empty<AttributeRelationship>());
    var ups = ItemLevelBonus.GetPowerUps(item, sys).ToList();
    return sys[a];
}

void Confere(string nome, byte grupo, int[] slots, byte nivel, AttributeDefinition a, float esperado)
{
    var v = Medir(grupo, slots, nivel, a);
    var ok = Math.Abs(v - esperado) < 0.0001f;
    if (!ok) falhas++;
    Console.WriteLine($"{(ok ? "ok   " : "FALHA")} {nome} +{nivel} {a.Designation}: {v} (esperado {esperado})");
}

int[] arma = [0, 1], luva = [5], bota = [6], calca = [4], armadura = [3], elmo = [2], escudo = [1], anel = [10, 11], pendente = [9], brinco = [237], asa = [7];
Confere("luva", 10, luva, 12, Stats.MaximumHealth, 0);
Confere("luva", 10, luva, 13, Stats.MaximumHealth, 600);
Confere("luva", 10, luva, 14, Stats.DefenseBase, 500);
Confere("luva", 10, luva, 15, Stats.DamageReflection, 0.03f);
Confere("luva", 10, luva, 15, Stats.MaximumHealth, 600);
Confere("bota", 11, bota, 13, Stats.DefenseBase, 300);
Confere("bota", 11, bota, 14, Stats.TotalStrength, 200);
Confere("bota", 11, bota, 14, Stats.TotalLeadership, 200);
Confere("bota", 11, bota, 15, Stats.AttackDamageIncrease, 1.04f);
Confere("calca", 9, calca, 13, Stats.ExcellentDamageChance, 0.04f);
Confere("calca", 9, calca, 14, Stats.DoubleDamageChance, 0.01f);
Confere("calca", 9, calca, 15, Stats.DefenseIgnoreChance, 0.01f);
Confere("armadura", 8, armadura, 13, Stats.AttackSpeedAny, 40);
Confere("armadura", 8, armadura, 14, Stats.CriticalDamageChance, 0.05f);
Confere("armadura", 8, armadura, 15, Stats.DamageReceiveDecrement, 0.98f);
Confere("elmo", 7, elmo, 13, Stats.MaximumHealth, 600);
Confere("elmo", 7, elmo, 14, Stats.DefenseBase, 500);
Confere("elmo", 7, elmo, 15, Stats.MaximumShield, 1.08f);
Confere("escudo", 6, escudo, 13, Stats.CriticalDamageResistanceChance, 0.10f);
Confere("escudo", 6, escudo, 14, Stats.ExcellentDamageResistanceChance, 0.10f);
Confere("escudo", 6, escudo, 15, Stats.FullyReflectDamageAfterHitChance, 0.02f);
Confere("arma", 0, arma, 13, Stats.ExcellentDamageChance, 0.05f);
Confere("arma", 0, arma, 14, Stats.DefenseIgnoreChance, 0.03f);
Confere("arma", 0, arma, 15, Stats.AttackDamageIncrease, 1.08f);
Confere("cajado", 5, arma, 15, Stats.WizardryAttackDamageIncrease, 1.08f);
Confere("aljava", 4, [1], 15, Stats.AttackDamageIncrease, 1.08f);
Confere("brinco", 12, brinco, 13, Stats.DefenseBase, 300);
Confere("brinco", 12, [238], 14, Stats.ExcellentDamageChance, 0.03f);
Confere("brinco", 12, brinco, 15, Stats.DamageReceiveDecrement, 0.97f);
Confere("anel", 13, anel, 13, Stats.MaximumHealth, 300);
Confere("anel", 13, anel, 14, Stats.DefenseBase, 300);
Confere("anel", 13, anel, 15, Stats.DamageReceiveDecrement, 0.98f);
Confere("pendente", 13, pendente, 13, Stats.ExcellentDamageChance, 0.02f);
Confere("pendente", 13, pendente, 14, Stats.DefenseIgnoreChance, 0.01f);
Confere("pendente", 13, pendente, 15, Stats.DoubleDamageChance, 0.01f);
Confere("asa", 12, asa, 13, Stats.MaximumHealth, 500);
Confere("asa", 12, asa, 14, Stats.AttackDamageIncrease, 1.04f);
Confere("asa", 12, asa, 15, Stats.FinalDamageIncreasePvp, 500);
Confere("joia (grupo 14)", 14, [], 15, Stats.MaximumHealth, 0);
Console.WriteLine($"falhas: {falhas}");
return falhas;

class Slot : ItemSlotType
{
    public Slot(int[] s) => this.ItemSlots = s.ToList();
}
