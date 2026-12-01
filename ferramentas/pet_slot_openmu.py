#!/usr/bin/env python3
"""Rodada 29: slot de pet separado da montaria (pedido do Murilo, 13/11).

Antes: um so slot de ajudante (8) pra tudo. Agora:
  slot 8   = MONTARIA: Horn of Uniria 13,2, Horn of Dinorant 13,3, Dark Horse 13,4, Horn of Fenrir 13,37
             (fica no 8 porque e o que o OpenMU usa pra montaria: skill do Fenrir/Dark Horse, voo em Icarus,
             altar do Crywolf, Dinorant automatico; nada disso muda)
  slot 239 = PET: Guardian Angel 13,0, Imp 13,1, Demon 13,64, Spirit of Guardian 13,65, Pet Rudolf 13,67,
             Pet Panda 13,80, Pet Unicorn 13,106, Pet Skeleton 13,123 (os que voam do lado e nao se monta)
Precisa do patch ferramentas/openmu-pet-slot.patch (slot 239 veste, soma o bonus e aparece pros outros).

O que faz no banco:
  1. tipo de slot novo "Companion Pet" (239) em config."ItemSlotType";
  2. os pets acima passam a usar esse tipo (a validacao do OpenMU: so entra no slot que o tipo lista);
  3. migracao: pet que ja estava vestido no slot 8 de um personagem vai pro 239 (montaria fica no 8).
Backup antes: pg_dump do banco inteiro em backup/pet-slot-antes-<data>.sql e um json com o que mudou.

Uso: python3 ferramentas/pet_slot_openmu.py                 grava
     python3 ferramentas/pet_slot_openmu.py --voltar backup/pet-slot-antes-<data>.json
Depois: reinicie o OpenMU (a configuracao so e lida na partida).
"""
import json
import os
import subprocess
import sys
import time

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
PG = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
CONFIG = "00000001-0001-0000-0000-000000000000"
TIPO_PET = "00000086-00ef-0000-0000-000000000449"     # o mesmo molde dos brincos (00ed, 00ee)
TIPO_ANTIGO = "00000086-0008-0000-0000-000000000000"  # "Pet", slot 8
SLOT_PET = 239
PETS = [(13, 0), (13, 1), (13, 64), (13, 65), (13, 67), (13, 80), (13, 106), (13, 123)]
MONTARIAS = [(13, 2), (13, 3), (13, 4), (13, 37)]


def psql(sql, linhas=True):
    env = dict(os.environ, LD_LIBRARY_PATH=PG + "/lib")
    r = subprocess.run([PG + "/bin/psql", "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At", "-v", "ON_ERROR_STOP=1",
                        "-c", sql], capture_output=True, text=True, env=env)
    if r.returncode:
        sys.exit(r.stderr)
    return [l.split("|") for l in r.stdout.splitlines() if l] if linhas else r.stdout


def q(v):
    return "NULL" if v is None else "'" + str(v).replace("'", "''") + "'"


def onde_pets():
    return " or ".join('(d."Group" = %d and d."Number" = %d)' % gn for gn in PETS)


def gravar():
    data = time.strftime("%Y%m%d-%H%M%S")
    os.makedirs(os.path.join(RAIZ, "backup"), exist_ok=True)
    dump = os.path.join(RAIZ, "backup", "pet-slot-antes-%s.sql" % data)
    env = dict(os.environ, LD_LIBRARY_PATH=PG + "/lib")
    with open(dump, "w") as f:
        r = subprocess.run([PG + "/bin/pg_dump", "-h", SOCK, "-U", "postgres", "openmu"], stdout=f, env=env)
    if r.returncode:
        sys.exit("pg_dump falhou")
    print("backup:", dump)

    antes = {"tipo_criado": False, "definicoes": [], "itens": []}
    if not psql('select 1 from config."ItemSlotType" where "Id" = %s' % q(TIPO_PET)):
        psql('insert into config."ItemSlotType" ("Id", "ItemSlots", "GameConfigurationId", "Description") values '
             "(%s, '%d', %s, 'Companion Pet');" % (q(TIPO_PET), SLOT_PET, q(CONFIG)), False)
        antes["tipo_criado"] = True
    for i, slot_id in psql('select d."Id", d."ItemSlotId" from config."ItemDefinition" d where %s' % onde_pets()):
        if slot_id != TIPO_PET:
            antes["definicoes"].append([i, slot_id])
    for i, in psql('select i."Id" from data."Item" i join config."ItemDefinition" d on d."Id" = i."DefinitionId" '
                   'join data."Character" c on c."InventoryId" = i."ItemStorageId" '
                   'where i."ItemSlot" = 8 and (%s)' % onde_pets()):
        antes["itens"].append(i)

    sql = ['update config."ItemDefinition" set "ItemSlotId" = %s where "Id" = %s;' % (q(TIPO_PET), q(i))
           for i, _ in antes["definicoes"]]
    sql += ['update data."Item" set "ItemSlot" = %d where "Id" = %s;' % (SLOT_PET, q(i)) for i in antes["itens"]]
    if sql:
        psql("begin;\n" + "\n".join(sql) + "\ncommit;", False)
    arq = os.path.join(RAIZ, "backup", "pet-slot-antes-%s.json" % data)
    json.dump(antes, open(arq, "w"), indent=1)
    print("tipo novo:", antes["tipo_criado"], "| pets trocados de slot:", len(antes["definicoes"]),
          "| itens vestidos migrados do 8 pro 239:", len(antes["itens"]))
    print("voltar com: python3 ferramentas/pet_slot_openmu.py --voltar", os.path.relpath(arq, RAIZ))


def voltar(arq):
    antes = json.load(open(arq))
    sql = ['update config."ItemDefinition" set "ItemSlotId" = %s where "Id" = %s;' % (q(s), q(i))
           for i, s in antes["definicoes"]]
    sql += ['update data."Item" set "ItemSlot" = 8 where "Id" = %s;' % q(i) for i in antes["itens"]]
    if antes["tipo_criado"]:
        sql.append('delete from config."ItemSlotType" where "Id" = %s;' % q(TIPO_PET))
    psql("begin;\n" + "\n".join(sql) + "\ncommit;", False)
    print("voltou:", len(antes["definicoes"]), "definicoes,", len(antes["itens"]), "itens")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--voltar":
        voltar(sys.argv[2])
    else:
        gravar()
