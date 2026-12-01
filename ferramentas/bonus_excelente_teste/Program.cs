// Prova dos Excellent Bonus Options no servidor (ExcellentBonus.cs): as regras em todas as 2048 sementes, os status
// no personagem, a semente no pacote do item (ItemSerializer) e a tabela que o cliente confere
// (godot/testes/bonus_excelente.gd le ../../godot/testes/bonus_excelente_servidor.json).
// Uso: dotnet run -c Release (com PATH e DOTNET_ROOT no ~/.dotnet)
using System.Text.Json;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameServer.RemoteView;
using static MUnique.OpenMU.GameLogic.ExcellentBonus;

var falhas = 0;
void Confere(string nome, bool ok, string detalhe = "")
{
    if (!ok) falhas++;
    Console.WriteLine($"{(ok ? "ok   " : "FALHA")} {nome} {detalhe}");
}

// regras em todas as sementes: 2 status diferentes, comando so no item do DL, valor dentro da faixa do tier (x2 arma e escudo)
var erros = new List<string>();
var tiers = new int[6];
var stats = new int[6];
foreach (var dobro in new[] { false, true })
foreach (var dl in new[] { false, true })
for (var s = 0; s < SeedCount; s++)
{
    var l = Lines(s, dobro, dl);
    if (l[0].Stat == l[1].Stat) erros.Add($"{s}: repetido");
    foreach (var (stat, tier, valor) in l)
    {
        if (stat == Stat.Command && !dl) erros.Add($"{s}: comando fora do DL");
        var f = (stat == Stat.AllStats ? AllStatsRange : StatRange)[tier - 1];
        var m = dobro ? 2 : 1;
        if (valor < f[0] * m || valor > f[1] * m) erros.Add($"{s}: {stat} T{tier} {valor} fora de {f[0] * m}..{f[1] * m}");
        if (!dobro && !dl) { tiers[tier]++; stats[(int)stat]++; }
    }
}
Confere("regras nas 4 x 2048 sementes", erros.Count == 0, string.Join("; ", erros.Take(5)));
Console.WriteLine($"      tiers T1..T5 em 4096 linhas: {string.Join(" ", tiers.Skip(1))} (esperado perto de 50/28/15/6/1 %)");
Console.WriteLine($"      status: {string.Join(" ", stats)} (forca agi vit ene cmd todos)");
Confere("tiers perto das chances", Math.Abs(tiers[1] - 2048) < 200 && Math.Abs(tiers[2] - 1147) < 150 && tiers[5] is > 10 and < 90);
Confere("sem comando fora do DL, os outros 5 parecidos", stats[4] == 0 && stats.Where((_, i) => i != 4).All(x => Math.Abs(x - 819) < 120));

// no personagem: armadura excelente com a semente vestida
var dk = new CharacterClass { Number = 4 };
var lorde = new CharacterClass { Number = 16 };
var armadura = new Def(8, 5, [3], dk);
var it = new It(armadura);
it.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Excellent, Number = 1 }, Level = 2 });
Confere("sem semente: sem adicionais", SeedOf(it) is null);
it.PetExperience = 3; // tier 3 da Box of Kundun
var seed = Enumerable.Range(0, SeedCount).First(x => Lines(x, false, false).Any(l => l.Stat == Stat.AllStats));
SetSeed(it, seed);
Confere("semente guardada sem tirar o tier da Kundun", SeedOf(it) == seed && (it.PetExperience & 0xF) == 3);
var linhas = Lines(seed, false, false);
var sys = new AttributeSystem(Array.Empty<IAttribute>(), Array.Empty<IAttribute>(), Array.Empty<AttributeRelationship>());
var pus = GetPowerUps(it, sys).ToList(); // o PowerUpWrapper ja entra no atributo
int Soma(Stat st) => linhas.Where(l => l.Stat == st || l.Stat == Stat.AllStats).Sum(l => l.Value);
Console.WriteLine($"      semente {seed}: {string.Join(", ", linhas)}");
Confere("forca", sys[Stats.TotalStrength] == Soma(Stat.Strength), $"{sys[Stats.TotalStrength]}");
Confere("agilidade", sys[Stats.TotalAgility] == Soma(Stat.Agility), $"{sys[Stats.TotalAgility]}");
Confere("vitalidade", sys[Stats.TotalVitality] == Soma(Stat.Vitality), $"{sys[Stats.TotalVitality]}");
Confere("energia", sys[Stats.TotalEnergy] == Soma(Stat.Energy), $"{sys[Stats.TotalEnergy]}");
var item0 = new It(armadura);
Confere("item nao excelente nao sorteia", Roll0(item0) is null);
var anel = new Def(13, 8, [10, 11], dk);
var ri = new It(anel);
ri.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Excellent, Number = 1 }, Level = 2 });
Confere("anel excelente nao tem", Roll0(ri) is null);
var asa = new Def(12, 36, [7], dk);
var wi = new It(asa);
wi.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Excellent, Number = 1 }, Level = 2 });
Confere("asa excelente nao tem", Roll0(wi) is null);
var cetro = new It(new Def(2, 13, [0, 1], lorde));
cetro.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Excellent, Number = 1 }, Level = 2 });
Confere("cetro do DL excelente sorteia", Roll0(cetro) is not null && IsDouble(cetro.Definition!) && ForDarkLord(cetro.Definition!));

// pacote do item: semente e tier da Kundun nos bits livres, tiers das linhas intactos
var bytes = new byte[12];
new ItemSerializer().SerializeItem(bytes, it);
var b = (bytes[8] << 16) | (bytes[9] << 8) | bytes[10];
var v = ((b >> 18) << 8) | bytes[11];
Console.WriteLine($"      bytes 7..11: {Convert.ToHexString(bytes, 7, 5)}");
Confere("pacote: byte 7 = 0xFF (sem socket)", bytes[7] == 0xFF);
Confere("pacote: semente e tier da Kundun", (v & 0x7FF) == seed && (v >> 11) == 3 && (b >> 18) != 0x3F);
Confere("pacote: as 6 linhas de tier intactas (7 = sem tier: a opcao de teste nao tem efeito)", (b & 0x3FFFF) == 0x3FFFF);
var sem = new byte[12];
it.PetExperience = 3;
new ItemSerializer().SerializeItem(sem, it);
Confere("pacote sem semente: 0xE3 como antes", sem[11] == 0xE3 && (sem[8] >> 2) == 0x3F);

// tabela pro cliente: 64 sementes em cada combinacao
var tabela = new List<object>();
foreach (var dobro in new[] { false, true })
foreach (var dl in new[] { false, true })
for (var s = 0; s < SeedCount; s += 32)
    tabela.Add(new { semente = s, dobro, dl, linhas = Lines(s, dobro, dl).Select(l => new[] { (int)l.Stat, l.Tier, l.Value }) });
File.WriteAllText("../../godot/testes/bonus_excelente_servidor.json", JsonSerializer.Serialize(tabela));
Console.WriteLine($"      tabela pro cliente: {tabela.Count} casos");
Console.WriteLine($"falhas: {falhas}");
return falhas;

int? Roll0(Item i)
{
    Roll(i, new Fixo());
    return SeedOf(i);
}

class Fixo : IRandomizer
{
    public bool NextRandomBool() => true;
    public bool NextRandomBool(int percent) => true;
    public bool NextRandomBool(int chance, int basis) => true;
    public bool NextRandomBool(double chance) => true;
    public int NextInt(int min, int max) => 777;
    public int NextInt(uint min, uint max) => 777;
    public uint NextUInt(uint min, uint max) => 777;
    public double NextDouble() => 0.5;
}

class Def : ItemDefinition
{
    public Def(byte g, short n, int[] slots, CharacterClass classe)
    {
        this.Group = g;
        this.Number = n;
        this.Durability = 50;
        this.ItemSlot = new Slot(slots);
        this.BasePowerUpAttributes = new List<ItemBasePowerUpDefinition>();
        this.PossibleItemOptions = new List<ItemOptionDefinition>();
        this.QualifiedCharacters = new List<CharacterClass> { classe };
    }
}

class Slot : ItemSlotType
{
    public Slot(int[] s) => this.ItemSlots = s.ToList();
}

class It : Item
{
    public It(ItemDefinition d)
    {
        this.Definition = d;
        this.Durability = 50;
        this.ItemOptions = new List<ItemOptionLink>();
        this.ItemSetGroups = new List<ItemOfItemSet>();
    }
}
