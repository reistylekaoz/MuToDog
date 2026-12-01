#!/usr/bin/env python3
"""Brinco no OpenMU daqui: o Rage Earring (Earring of Wrath), o primeiro brinco do S21, nos lados esquerdo e direito.

Precisa do patch ferramentas/openmu-brinco.patch (slots 237 e 238 vestem e somam o bonus).
Numeros do item.bmd e do itemtooltiptext.bmd do RealMU S21 (Data/Local):
  12,449 Rage Earring (Left):  Attack/Wizardry/Curse 17~20, Elemental defense 15, durabilidade 130, slot 238
  12,457 Rage Earring (Right): Attack/Wizardry/Curse 37~40, Elemental defense 25, durabilidade 130, slot 237
O S6 nao tem defesa elemental: ela vira defesa base. Sem drop de monstro (o jeito de conseguir fica pra depois);
pra testar: ferramentas/dar_item.sh ... 12 449 0 1.

Uso: python3 ferramentas/brincos_openmu.py            grava (backup em backup/brincos-antes-<data>.json)
     python3 ferramentas/brincos_openmu.py --voltar backup/brincos-antes-<data>.json
Depois: reinicie o OpenMU (a configuracao so e lida na partida).
"""
import json
import os
import subprocess
import sys
import time
import uuid

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
CONFIG = "00000001-0001-0000-0000-000000000000"
NS = uuid.UUID("5e1a0000-0000-4000-8000-000000000449")

# atributos (Stats.cs)
A = {
    "fis_min": "3e8d6a02-e973-4ae4-9df3-cddc3d3183b3",
    "fis_max": "8a918ea2-893a-48b2-a684-3e71526ca71f",
    "mag_min": "65583a02-ab94-4a17-9b79-86ecc82dc835",
    "mag_max": "44b8236a-bf5b-4082-ba8b-5deda1458d33",
    "mal_min": "b8ae2d6b-05ce-43a9-b2bb-3c32f288a043",
    "mal_max": "5e7b5b56-bb4d-4645-9593-836fe86e80ea",
    "defesa": "eb098c46-60d4-4ca6-bbd4-5b6270a1407b",
}

# grupo, numero, nome, slot, dano min, dano max, defesa
ITENS = [
    (12, 449, "Rage Earring (Left)", 238, 17, 20, 15),
    (12, 457, "Rage Earring (Right)", 237, 37, 40, 25),
]
DURABILIDADE = 130
ANEL = "00000080-000d-0008-0000-000000000000"   # Ring of Ice: as mesmas 18 classes podem usar


def psql(sql, linhas=True):
    r = subprocess.run(["psql", "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At", "-v", "ON_ERROR_STOP=1", "-c", sql],
                       capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr)
    return [l.split("|") for l in r.stdout.splitlines() if l] if linhas else r.stdout


def q(v):
    return "NULL" if v is None else "'" + str(v).replace("'", "''") + "'"


def ids(g, n, slot):
    return "00000080-%04x-%04x-0000-000000000449" % (g, n), "00000086-%04x-0000-0000-000000000449" % slot


def gravar():
    antes = {"data": time.strftime("%Y%m%d-%H%M"), "itens": []}
    sql = ["begin;"]
    for g, n, nome, slot, dmin, dmax, defesa in ITENS:
        item, tipo_slot = ids(g, n, slot)
        if psql('select 1 from config."ItemDefinition" where "Group" = %d and "Number" = %d' % (g, n)):
            print("ja existe %d,%d %s: pulo" % (g, n, nome))
            continue
        sql.append('insert into config."ItemSlotType" ("Id", "ItemSlots", "GameConfigurationId", "Description") values '
                   "(%s, '%d', %s, %s);" % (q(tipo_slot), slot, q(CONFIG), q("Earring " + ("Left" if slot == 238 else "Right"))))
        sql.append('insert into config."ItemDefinition" ("Id", "ItemSlotId", "GameConfigurationId", "Number", "Width", "Height", '
                   '"DropsFromMonsters", "IsAmmunition", "IsBoundToCharacter", "Name", "DropLevel", "MaximumItemLevel", "Durability", '
                   '"Group", "Value", "MaximumSockets", "StorageLimitPerCharacter", "IsQuestItem", "IsDroppable", '
                   '"IsPersonalStoreSellable", "IsRepairable", "IsSellableToNpc", "IsStorable", "IsTradable") values '
                   "(%s, %s, %s, %d, 1, 1, false, false, false, %s, 0, 0, %d, %d, 0, 0, 0, false, true, true, false, false, true, true);"
                   % (q(item), q(tipo_slot), q(CONFIG), n, q(nome), DURABILIDADE, g))
        sql.append('insert into config."ItemDefinitionCharacterClass" ("ItemDefinitionId", "CharacterClassId") '
                   'select %s, "CharacterClassId" from config."ItemDefinitionCharacterClass" where "ItemDefinitionId" = %s;'
                   % (q(item), q(ANEL)))
        bonus = [("fis_min", dmin), ("fis_max", dmax), ("mag_min", dmin), ("mag_max", dmax),
                 ("mal_min", dmin), ("mal_max", dmax), ("defesa", defesa)]
        for atributo, valor in bonus:
            bid = str(uuid.uuid5(NS, "%s %s" % (item, atributo)))
            sql.append('insert into config."ItemBasePowerUpDefinition" ("Id", "TargetAttributeId", "ItemDefinitionId", '
                       '"BaseValue", "AggregateType") values (%s, %s, %s, %d, 0);' % (q(bid), q(A[atributo]), q(item), valor))
        antes["itens"].append([g, n, slot])
    sql.append("commit;")
    if not antes["itens"]:
        print("nada a gravar")
        return
    os.makedirs(os.path.join(RAIZ, "backup"), exist_ok=True)
    arq = os.path.join(RAIZ, "backup", "brincos-antes-%s.json" % antes["data"])
    json.dump(antes, open(arq, "w"), indent=1)
    psql("\n".join(sql), False)
    print("gravado: %d brincos. Volta: --voltar %s" % (len(antes["itens"]), arq))


def voltar(arq):
    antes = json.load(open(arq))
    sql = ["begin;"]
    for g, n, slot in antes["itens"]:
        item, tipo_slot = ids(g, n, slot)
        sql.append('delete from data."Item" where "DefinitionId" = %s;' % q(item))
        sql.append('delete from config."ItemBasePowerUpDefinition" where "ItemDefinitionId" = %s;' % q(item))
        sql.append('delete from config."ItemDefinitionCharacterClass" where "ItemDefinitionId" = %s;' % q(item))
        sql.append('delete from config."ItemDefinition" where "Id" = %s;' % q(item))
        sql.append('delete from config."ItemSlotType" where "Id" = %s;' % q(tipo_slot))
    sql.append("commit;")
    psql("\n".join(sql), False)
    print("voltou:", arq)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--voltar":
        voltar(sys.argv[2])
    else:
        gravar()
