#!/usr/bin/env python3
"""Tabela do Base Score de cada item, tirada do banco do servidor: godot/dados/gear_score_base.json.
A conta aqui e a do GearScore.BaseScore (C#), com os numeros que o servidor le do banco, e o cliente le a tabela
(DicaItem.gear_score): assim a caixa do item e o buff batem com o servidor mesmo nos itens que o cliente S6 nao
tem numero (0,35, pecas 44 e 73, Cape of Lord). dados/ e gerado: rode de novo depois do conversor.
Se existir o que o cliente calcula sozinho (godot/testes/gear_score_dump.gd), mostra onde ele diferia.
Tambem grava godot/dados/itens_bonus.json: os itens que podem ter os Excellent Bonus Options (ExcellentBonus.cs).
Uso: python3 ferramentas/gear_score_tabela.py
"""
import json
import os
import subprocess

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
CLIENTE = os.path.expanduser("~/.local/share/godot/app_userdata/openmu/gear_score_cliente.json")
ASA1 = {(12, 0), (12, 1), (12, 2), (12, 41)}
ASA2 = {(12, 3), (12, 4), (12, 5), (12, 6), (12, 42), (12, 49), (13, 30)}
ASA3 = {(12, 36), (12, 37), (12, 38), (12, 39), (12, 40), (12, 43), (12, 50)}


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-At", "-F", "\t", "-c", sql], capture_output=True, text=True, check=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    return [l.split("\t") for l in r.stdout.splitlines()]


itens = {}
for g, n, dl, slots in psql('select d."Group", d."Number", d."DropLevel", coalesce(s."ItemSlots", \'\') from config."ItemDefinition" d '
                            'left join config."ItemSlotType" s on s."Id" = d."ItemSlotId"'):
    itens[(int(g), int(n))] = {"dl": int(dl), "slots": [int(x) for x in slots.replace(";", ",").split(",") if x.strip().isdigit()], "a": {}}
for g, n, nome, v in psql('select d."Group", d."Number", split_part(a."Designation", \'||\', 1), b."BaseValue" from config."ItemDefinition" d '
                          'join config."ItemBasePowerUpDefinition" b on b."ItemDefinitionId" = d."Id" '
                          'join config."AttributeDefinition" a on a."Id" = b."TargetAttributeId"'):
    itens[(int(g), int(n))]["a"].setdefault(nome, float(v))


def tipo(g, n, slots):
    if 237 in slots or 238 in slots:
        return "brinco"
    if 7 in slots:
        return "asa"
    if 10 in slots:
        return "anel"
    if 9 in slots:
        return "pendente"
    if g <= 5:
        return "arma"
    return {6: "escudo", 7: "elmo", 8: "armadura", 9: "calca", 10: "luva", 11: "bota"}.get(g, "")


def arred(x):
    return int(x + 0.5)   # meio pra cima, como o round do Godot e o AwayFromZero do C# (nada aqui e negativo)


def base(g, n, d):
    a = d["a"].get
    t = tipo(g, n, d["slots"])
    if t == "arma":
        v = (a("Minimum Physical Base Damage By Weapon", 0) + a("Maximum Physical Base Damage By Weapon", 0)) / 2
        if g == 5:
            v = max(v, max(a("Staff Rise Percentage", 0), a("Book Rise Percentage", 0)) * 2)
    elif t == "escudo":
        v = a("Shield Defense (item)", 0) * 6
    elif t in ("elmo", "armadura", "calca", "luva", "bota"):
        v = a("Base Defense", 0) * 2.5
    elif t == "asa":
        ger = 1 if (g, n) in ASA1 else 2 if (g, n) in ASA2 else 3 if (g, n) in ASA3 else 0
        v = a("Base Defense", 0) * 2 + 60 * max(ger, 1)
    elif t in ("anel", "pendente"):
        v = d["dl"] * 2
    elif t == "brinco":
        v = (a("Minimum Physical Base Damage", 0) + a("Maximum Physical Base Damage", 0)) / 2 + a("Base Defense", 0) * 2
    else:
        return None
    return arred(v)


tabela = {}
for (g, n), d in sorted(itens.items()):
    s = base(g, n, d)
    if s is not None:
        tabela[f"{g},{n}"] = s
DESTINO = os.path.join(RAIZ, "godot", "dados", "gear_score_base.json")
json.dump(tabela, open(DESTINO, "w"), separators=(",", ":"), sort_keys=True)

# Excellent Bonus Options (ExcellentBonus.CanHave, IsDouble e ForDarkLord): arma, escudo e elmo a bota, sem socket e
# sem ser pet -> [2 na arma e escudo, 1 no resto; 1 se o Dark Lord (16) ou Lord Emperor (17) equipa]
dl_equipa = {(int(g), int(n)) for g, n in psql('select d."Group", d."Number" from config."ItemDefinition" d '
    'join config."ItemDefinitionCharacterClass" q on q."ItemDefinitionId" = d."Id" '
    'join config."CharacterClass" c on c."Id" = q."CharacterClassId" where c."Number" in (16, 17)')}
bonus = {}
for g, n, soc, pet in psql('select "Group", "Number", "MaximumSockets", coalesce("PetExperienceFormula", \'\') from config."ItemDefinition"'):
    g, n = int(g), int(n)
    t = tipo(g, n, itens[(g, n)]["slots"])
    if t in ("arma", "escudo", "elmo", "armadura", "calca", "luva", "bota") and int(soc) == 0 and pet == "":
        bonus["%d,%d" % (g, n)] = [2 if t in ("arma", "escudo") else 1, 1 if (g, n) in dl_equipa else 0]
json.dump(bonus, open(os.path.join(RAIZ, "godot", "dados", "itens_bonus.json"), "w"), separators=(",", ":"), sort_keys=True)
print("itens_bonus.json: %d itens (%d do Dark Lord)" % (len(bonus), sum(v[1] for v in bonus.values())))
print(f"{len(tabela)} itens em {DESTINO}")
if os.path.exists(CLIENTE):
    cliente = json.load(open(CLIENTE))
    dif = [f"{k}: servidor {v}, conta do cliente {cliente.get(k)}" for k, v in tabela.items() if cliente.get(k) != v]
    dif += [f"{k}: so o cliente tem score ({v})" for k, v in cliente.items() if k not in tabela]
    print(f"a tabela corrige {len(dif)} itens da conta do cliente:")
    for l in dif:
        print("  " + l)
