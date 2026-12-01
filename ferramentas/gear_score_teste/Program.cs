// Prova do gear score no servidor (GearScore.cs): o score de itens montados a mao e o bonus do total, num AttributeSystem.
// Os numeros esperados sao os mesmos do teste do cliente (godot/testes/dica.gd).
// Uso: dotnet run -c Release (com PATH e DOTNET_ROOT no ~/.dotnet)
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;

var falhas = 0;
void Confere(string nome, float v, float esperado)
{
    var ok = Math.Abs(v - esperado) < 0.001f;
    if (!ok) falhas++;
    Console.WriteLine($"{(ok ? "ok   " : "FALHA")} {nome}: {v} (esperado {esperado})");
}

Def Arma(byte g, short n, float min, float max, float staffRise = 0)
{
    var d = new Def(g, n, [0, 1]);
    d.Add(Stats.MinimumPhysBaseDmgByWeapon, min);
    d.Add(Stats.MaximumPhysBaseDmgByWeapon, max);
    if (staffRise > 0) d.Add(Stats.StaffRise, staffRise);
    return d;
}

IncreasableItemOption Linha(ItemOptionType tipo, int numero) => new Opcao { OptionType = tipo, Number = numero };

var espada = Arma(0, 19, 220, 230);
Confere("Divine Sword +0 limpa", GearScore.GradeScore(new It(espada)), 225);
var sd = new It(espada, 9) { HasSkill = true };
sd.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Excellent, 1), Level = 5 });
sd.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Excellent, 2), Level = 5 });
sd.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Luck, 1) });
sd.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Option, 1), Level = 3 });
Confere("Divine Sword +9, 2 Lendario, luck, skill, +12", GearScore.GradeScore(sd), 225 + 27 + 90 + 15 + 10 + 15);
var semTier = new It(espada);
semTier.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Excellent, 1), Level = 0 });
Confere("excelente sem tier = Raro", GearScore.GradeScore(semTier), 245);
var armadura = new Def(8, 32, [3]);
armadura.Add(Stats.DefenseBase, 86);
Confere("Volcano Armor +0", GearScore.GradeScore(new It(armadura)), 215);
var anel = new Def(13, 8, [10, 11]) { DropLevel = 20 };
var ri = new It(anel, 15);
ri.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Option, 1), Level = 2 });
Confere("Ring of Ice +15, vida 2 %", GearScore.GradeScore(ri), 150);
var asa = new Def(12, 36, [7]);
asa.Add(Stats.DefenseBase, 60);
Confere("Wing of Storm +13", GearScore.GradeScore(new It(asa, 13)), 365);
var brinco = new Def(12, 457, [237]);
brinco.Add(Stats.MinimumPhysBaseDmg, 37);
brinco.Add(Stats.MaximumPhysBaseDmg, 40);
brinco.Add(Stats.DefenseBase, 25);
Confere("Rage Earring (Right)", GearScore.GradeScore(new It(brinco)), 89);
Confere("Divine Staff (magia)", GearScore.GradeScore(new It(Arma(5, 10, 153, 165, 78))), 159);
var escudo = new Def(6, 17, [1]);
escudo.Add(Stats.DefenseShield, 19);
Confere("Crimson Glory (escudo)", GearScore.GradeScore(new It(escudo)), 114);
Confere("Jewel of Bless", GearScore.GradeScore(new It(new Def(14, 13, []))), 0);
var pendente = new Def(13, 12, [9]) { DropLevel = 21 };
var pe = new It(pendente);
int[] tiers = [1, 2, 3, 4, 5, 3];
for (var i = 0; i < 6; i++) pe.Opcoes.Add(new ItemOptionLink { ItemOption = Linha(ItemOptionTypes.Excellent, i + 1), Level = tiers[i] });
Confere("Pendant of Lighting com 6 tiers", GearScore.GradeScore(pe), 175);

// o bonus do total: o print do Murilo (1760 -> +17.6 %, +2640, +7040)
var sys = new AttributeSystem(Array.Empty<IAttribute>(), Array.Empty<IAttribute>(), Array.Empty<AttributeRelationship>());
sys.AddElement(new SimpleElement(100, AggregateType.AddRaw), Stats.DefenseFinal);
sys.AddElement(new SimpleElement(1, AggregateType.AddRaw), Stats.AttackDamageIncrease);
sys.AddElement(new SimpleElement(1000, AggregateType.AddRaw), Stats.MaximumHealth);
GearScore.AddBonus(sys);
Confere("sem gear score: defesa", sys[Stats.DefenseFinal], 100);
Confere("sem gear score: vida", sys[Stats.MaximumHealth], 1000);
var gs = new SimpleElement(1760, AggregateType.AddRaw);
sys.AddElement(gs, Stats.GearScore);
Confere("1760: defesa 100 -> +17.6 %", sys[Stats.DefenseFinal], 117.6f);
Confere("1760: dano x1.176", sys[Stats.AttackDamageIncrease], 1.176f);
Confere("1760: dano magico x1.176 (sem base fica so o fator)", sys[Stats.WizardryAttackDamageIncrease], 1.176f);
Confere("1760: dano excelente +2640", sys[Stats.ExcellentDamageBonus], 2640);
Confere("1760: vida 1000 + 7040", sys[Stats.MaximumHealth], 8040);
sys.RemoveElement(gs, Stats.GearScore);
Confere("tirou o item: vida volta", sys[Stats.MaximumHealth], 1000);
Console.WriteLine($"falhas: {falhas}");
return falhas;

class Def : ItemDefinition
{
    public Def(byte g, short n, int[] slots)
    {
        this.Group = g;
        this.Number = n;
        this.ItemSlot = new Slot(slots);
        this.BasePowerUpAttributes = new List<ItemBasePowerUpDefinition>();
        this.PossibleItemOptions = new List<ItemOptionDefinition>();
    }

    public void Add(MUnique.OpenMU.AttributeSystem.AttributeDefinition a, float v)
        => this.BasePowerUpAttributes.Add(new ItemBasePowerUpDefinition { TargetAttribute = a, BaseValue = v });
}

class Slot : ItemSlotType
{
    public Slot(int[] s) => this.ItemSlots = s.ToList();
}

class It : Item
{
    public It(ItemDefinition d, byte nivel = 0)
    {
        this.Definition = d;
        this.Level = nivel;
        this.Durability = 50;
        this.ItemOptions = new List<ItemOptionLink>();
        this.ItemSetGroups = new List<ItemOfItemSet>();
    }

    public ICollection<ItemOptionLink> Opcoes => this.ItemOptions;
}

// opcao de verdade: a adicional (+4 a +28) tem a tabela por nivel; sem ela o servidor trata como opcao fixa (Dinorant)
class Opcao : IncreasableItemOption
{
    public Opcao() => this.LevelDependentOptions = new List<ItemOptionOfLevel> { new() { Level = 1 } };
}
