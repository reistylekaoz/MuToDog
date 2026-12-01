#!/usr/bin/env python3
"""Invasao dos goblins do bau no Deep Dungeon (12/11/2026, pedido do Murilo: "3 goblins em deep dungeon, cada um segurando
um bau de uma cor [...] sempre apenas um drop", "eles nascem a cada 8 horas, 2 de cada, e aparece um aviso global na tela,
e tambem quando morre avisa no global com o nome de quem matou", "odds iguais pra cada item").

Monstros 910 Green Goblin, 911 Blue Goblin, 912 Red Goblin (forca do Golden Titan, nivel 53). Cada um solta 1 item so,
sorteado por igual entre os grupos "Caixa do dourado: " ligados nele (DefaultDropGenerator, openmu-painel-dourados.patch):
  Green: ancient, Jewel of Shimmer, Jewel of Luck, Jewel of Skill                          (25% cada)
  Blue:  Jewel of Shimmer, Jewel of Luck, Jewel of Skill                                    (1/3 cada)
  Red:   Box of Kundun +5, Box of Weapon +5, Box of Necklace, Shimmer, Luck, Skill           (1/6 cada)
Invasao: GoblinInvasionPlugIn (openmu-goblins.patch), 2 de cada no Deep Dungeon (mapa 1), 30 min, as 07, 15 e 23 UTC
(04h, 12h e 20h de Brasilia). Aviso ao nascer e ao morrer (com quem matou) pra todo o servidor.

Uso: python3 ferramentas/goblins_openmu.py            grava (pode rodar de novo: apaga e grava)
     python3 ferramentas/goblins_openmu.py --ver      mostra
     python3 ferramentas/goblins_openmu.py --voltar   tira tudo
     python3 ferramentas/goblins_openmu.py --teste HH:MM   invasao de teste nessa hora UTC, todos em 100,128 (testes/goblins_vivo.sh aviso)
Depois: reinicie o OpenMU (./servidor.sh desligar; ./servidor.sh ligar-teste).
"""
import json
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
PLUGIN = "945ab955-5837-4477-81df-ee3d1c5f75ea"
PLUGIN_ID = "945ab955-0000-0000-0000-000000000001"
CONFIG = "00000001-0001-0000-0000-000000000000"
BASE = 53   # Golden Titan: atributos e tempos copiados dele
HORAS = ["07:00:00", "15:00:00", "23:00:00"]
PREFIXO = "Caixa do dourado: "

# grupos novos: chave -> (Id, descricao, item ou None, ItemType 1 = ancient)
NOVOS = {
    "shimmer": ("00000203-0097-0000-0000-000000000151", "Jewel of Shimmer", "00000080-000e-0097-0000-000000000151", 0),
    "luck": ("00000203-0098-0000-0000-000000000152", "Jewel of Luck", "00000080-000e-0098-0000-000000000152", 0),
    "skill": ("00000203-0099-0000-0000-000000000153", "Jewel of Skill", "00000080-000e-0099-0000-000000000153", 0),
    "ancient": ("00000203-00aa-0000-0000-000000000001", "Ancient", None, 1),
}
# grupos que o caixas_openmu.py ja criou
JA = {
    "kundun5": "00000202-000b-0005-0000-000000000001",
    "weapon5": "00000202-009a-0005-0000-000000000001",
    "necklace": "00000202-009b-0000-0000-000000000155",
}
JOIAS = ["shimmer", "luck", "skill"]
GOBLINS = [
    (910, "Green Goblin", ["ancient"] + JOIAS),
    (911, "Blue Goblin", JOIAS),
    (912, "Red Goblin", ["kundun5", "weapon5", "necklace"] + JOIAS),
]


def mid(n):
    return f"00000600-{n:04x}-0000-0000-000000000000"


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True, stdin=subprocess.DEVNULL,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib"), "PGPASSWORD": "local"})
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def apagar():
    ids = ", ".join(f"'{mid(n)}'" for n, _, _ in GOBLINS)
    grupos = ", ".join(f"'{g[0]}'" for g in NOVOS.values())
    return [f'''delete from config."MonsterDefinitionDropItemGroup" where "MonsterDefinitionId" in ({ids});''',
            f'''delete from config."MonsterAttribute" where "MonsterDefinitionId" in ({ids});''',
            f'''delete from config."MonsterSpawnArea" where "MonsterDefinitionId" in ({ids});''',
            f'''delete from config."MonsterDefinition" where "Id" in ({ids});''',
            f'''delete from config."DropItemGroupItemDefinition" where "DropItemGroupId" in ({grupos});''',
            f'''delete from config."DropItemGroup" where "Id" in ({grupos});''',
            f'''delete from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}';''']


def gravar(teste=None):
    for chave, g in JA.items():
        if not psql(f'''select 1 from config."DropItemGroup" where "Id" = '{g}' '''):
            sys.exit(f"falta o grupo {chave}: rode ferramentas/caixas_openmu.py e painel_dourados.py antes")
    sql = ["begin;"] + apagar()
    for chave, (gid, nome, item, tipo) in NOVOS.items():
        sql.append(f'''insert into config."DropItemGroup" ("Id", "GameConfigurationId", "Description", "Chance", "ItemType")
            values ('{gid}', '{CONFIG}', '{PREFIXO}{nome}', 1, {tipo});''')
        if item:
            sql.append(f'''insert into config."DropItemGroupItemDefinition" values ('{gid}', '{item}');''')
    for n, nome, drops in GOBLINS:
        sql.append(f'''insert into config."MonsterDefinition" ("Id", "GameConfigurationId", "Number", "Designation", "MoveRange", "AttackRange",
                "ViewRange", "MoveDelay", "AttackDelay", "RespawnDelay", "Attribute", "NumberOfMaximumItemDrops", "NpcWindow", "ObjectKind",
                "IntelligenceTypeName")
            select '{mid(n)}', "GameConfigurationId", {n}, '{nome}', "MoveRange", "AttackRange", "ViewRange", "MoveDelay", "AttackDelay",
                "RespawnDelay", "Attribute", 1, "NpcWindow", "ObjectKind", "IntelligenceTypeName"
            from config."MonsterDefinition" where "Number" = {BASE};''')
        sql.append(f'''insert into config."MonsterAttribute" ("Id", "AttributeDefinitionId", "MonsterDefinitionId", "Value")
            select gen_random_uuid(), a."AttributeDefinitionId", '{mid(n)}', a."Value" from config."MonsterAttribute" a
            join config."MonsterDefinition" d on d."Id" = a."MonsterDefinitionId" where d."Number" = {BASE};''')
        for d in drops:
            g = NOVOS[d][0] if d in NOVOS else JA[d]
            sql.append(f'''insert into config."MonsterDefinitionDropItemGroup" values ('{mid(n)}', '{g}');''')
    cfg = {"$id": "", "ForceSingleMap": True,
           "Mobs": {"$id": "", "$values": [{"$id": "", "MonsterId": n, "Count": 2, "MapIds": {"$id": "", "$values": [1]},
                                            "MapStrategy": 0, "AnnounceDeath": True, "IsSpawnOnAllMaps": False,
                                            "X": 100 if teste else None, "Y": 128 if teste else None}
                                           for n, _, _ in GOBLINS]},
           "PreStartMessageDelay": "00:00:03", "TaskDuration": "00:30:00",
           "StartMessage": "[{mapName}] Treasure Goblins invasion!",
           "EndMessage": "[{mapName}] The Treasure Goblins have escaped.",
           "Timetable": {"$id": "", "$values": [teste + ":00"] if teste else HORAS}, "AllowedServerIds": {"$id": "", "$values": []}}
    texto = json.dumps(cfg, indent=2).replace("'", "''")
    sql.append(f'''insert into config."PlugInConfiguration" ("Id", "GameConfigurationId", "TypeId", "IsActive", "CustomConfiguration")
        values ('{PLUGIN_ID}', '{CONFIG}', '{PLUGIN}', true, '{texto}');''')
    sql.append("commit;")
    psql("\n".join(sql))
    ver()


def ver():
    for n, _, _ in GOBLINS:
        print(psql(f'''select d."Number" || ' ' || d."Designation" || ' (nivel ' || coalesce((select a."Value"::int::text from config."MonsterAttribute" a
            join config."AttributeDefinition" x on x."Id" = a."AttributeDefinitionId" where a."MonsterDefinitionId" = d."Id" and x."Designation" = 'Level'), '?')
            || ', 1 drop): ' || coalesce((select string_agg(replace(split_part(g."Description", '|', 1), '{PREFIXO}', ''), ', ' order by g."Description")
            from config."MonsterDefinitionDropItemGroup" y join config."DropItemGroup" g on g."Id" = y."DropItemGroupId"
            where y."MonsterDefinitionId" = d."Id"), 'nada') from config."MonsterDefinition" d where d."Number" = {n}''') or f"{n} nao gravado")
    c = psql(f'''select "IsActive" || ' ' || "CustomConfiguration" from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}' ''')
    if c:
        ativo, j = c.split(" ", 1)
        j = json.loads(j)
        print("invasao:", "ligada" if ativo == "true" else "desligada", "· horas UTC", ", ".join(j["Timetable"]["$values"]),
              "·", ", ".join(f'{m["Count"]}x {m["MonsterId"]}' for m in j["Mobs"]["$values"]), "no mapa 1")


if __name__ == "__main__":
    if "--voltar" in sys.argv:
        psql("\n".join(["begin;"] + apagar() + ["commit;"]))
        print("tirado")
    elif "--ver" in sys.argv:
        ver()
    elif "--teste" in sys.argv:
        gravar(sys.argv[sys.argv.index("--teste") + 1])
    else:
        gravar()
