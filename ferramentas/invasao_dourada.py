#!/usr/bin/env python3
"""Invasao de dourados (08/11, o Murilo: "cada mob nasce num mapa diferente, dropando box of kundun ou weapon, +1 em
lorencia, noria e elveland, devias e dungeon +2, atlas e losttower +3, acima disso ate os mapas do level 300 +4 e +5
acima do 300, necklace dropa apenas do golden derkon, e nasce 5 deles por invasao em vulcano").

Cada tipo de dourado sorteia um mapa da faixa dele, e o servidor nao repete mapa na mesma rodada
(ferramentas/openmu-invasao-dourada.patch). O +N da caixa vem da faixa do mapa:
  +1 Lorencia, Noria, Elbeland (entrada nivel 10)      Golden Budge Dragon e Golden Goblin
  +2 Devias, Dungeon (20 a 50)                         Golden Soldier e Golden Titan
  +3 Atlans, Lost Tower (50 a 90)                      Golden Vepar e Golden Lizard King
  +4 Tarkan, Aida, Kanturu, Karutan 1 e 2, Icarus,     Golden Wheel
     Crywolf, Kanturu Relics, La Cleon (140 a 280)
  +5 Swamp of Calmness (400)                           Golden Tantallos
  Necklace: Vulcanus, 5 Golden Derkon (o Golden Dragon do OpenMU, monstro 79)
Os dourados de +1 a +5 soltam Box of Kundun ou Box of Weapon do +N (metade cada); a Box of Necklace sai so do Derkon.
Quantos de cada: os mesmos de antes (20 ou 10), o Derkon 5.

Uso: python3 ferramentas/invasao_dourada.py            grava (guarda o antes em caixas/invasao_antes.json)
     python3 ferramentas/invasao_dourada.py --ver      mostra como esta
     python3 ferramentas/invasao_dourada.py --voltar   volta o antes
Depois: reinicie o OpenMU.
"""
import json
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
ANTES = os.path.join(RAIZ, "ferramentas", "caixas", "invasao_antes.json")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
PLUGIN = "06d18a9e-2919-4c17-9dbc-6e4f7756495c"
NECKLACE = "00000080-000e-009b-0000-000000000155"
GRUPO_NECKLACE = "00000201-0e9b-0000-0000-000000000155"
FAIXA = {1: [0, 3, 51], 2: [2, 1], 3: [7, 4], 4: [8, 33, 37, 80, 81, 10, 34, 38, 57], 5: [56]}
# monstro, quantos, faixa (0 = Necklace em Vulcanus); a ordem e a do sorteio e a do aviso
MOBS = [(43, 20, 1), (78, 20, 1), (54, 20, 2), (53, 10, 2), (81, 20, 3), (80, 10, 3), (83, 20, 4), (82, 10, 5), (79, 5, 0)]
# o monstro 79 se chama Golden Derkon no jogo (o cliente troca no dados/monstros.json)
DERKON = '''update config."MonsterDefinition" set "Designation" = replace("Designation", '%s', '%s') where "Number" = 79;'''
DOURADOS = ",".join(str(m) for m, _, _ in MOBS)


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True, stdin=subprocess.DEVNULL,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib"), "PGPASSWORD": "local"})
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def config():
    return json.loads(psql(f'''select "CustomConfiguration" from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}' '''))


def grupo_da_caixa(nivel):
    """O grupo "Box of Kundun +N" que o caixas_openmu.py deixou com Kundun, Weapon e Necklace."""
    return psql(f'''select "Id" from config."DropItemGroup" where "ItemLevel" = {nivel} and "Id" in
        (select "DropItemGroupId" from config."DropItemGroupItemDefinition" where "ItemDefinitionId" = '{NECKLACE}')''')


def gravar():
    if psql(f'''select 1 from config."DropItemGroup" where "Id" = '{GRUPO_NECKLACE}' '''):
        sys.exit("ja gravado (rode --voltar antes)")
    os.makedirs(os.path.dirname(ANTES), exist_ok=True)
    grupos = {n: grupo_da_caixa(7 + n) for n in range(1, 6)}
    if not all(grupos.values()):
        sys.exit("faltam os grupos das caixas: rode ferramentas/caixas_openmu.py antes")
    ligacoes = psql(f'''select m."Number" || ' ' || y."DropItemGroupId" from config."MonsterDefinitionDropItemGroup" y
        join config."MonsterDefinition" m on m."Id" = y."MonsterDefinitionId" where m."Number" in ({DOURADOS})''').splitlines()
    descricoes = {g: psql(f'''select "Description" from config."DropItemGroup" where "Id" = '{g}' ''') for g in grupos.values()}
    json.dump({"config": config(), "ligacoes": ligacoes, "grupos": grupos, "descricoes": descricoes},
              open(ANTES, "w"), ensure_ascii=False, indent=1)

    cfg = config()
    cfg["Mobs"]["$values"] = [{"$id": "", "MonsterId": m, "Count": n, "MapIds": {"$id": "", "$values": FAIXA.get(f, [63])},
                               "MapStrategy": 0, "AnnounceDeath": f == 0, "IsSpawnOnAllMaps": False, "X": None, "Y": None}
                              for m, n, f in MOBS]
    texto = json.dumps(cfg, ensure_ascii=False, indent=2).replace("'", "''")
    sql = ["begin;",
           f'''update config."PlugInConfiguration" set "CustomConfiguration" = '{texto}' where "TypeId" = '{PLUGIN}';''',
           f'''delete from config."MonsterDefinitionDropItemGroup" where "MonsterDefinitionId" in
               (select "Id" from config."MonsterDefinition" where "Number" in ({DOURADOS}));''']
    for n, g in grupos.items():
        sql += [f'''delete from config."DropItemGroupItemDefinition" where "DropItemGroupId" = '{g}' and "ItemDefinitionId" = '{NECKLACE}';''',
                f'''update config."DropItemGroup" set "Description" = 'Dourado +{n}: Box of Kundun ou Box of Weapon +{n}' where "Id" = '{g}';''']
    sql += [f'''insert into config."DropItemGroup" ("Id", "MonsterId", "GameConfigurationId", "Description", "Chance",
                "MinimumMonsterLevel", "MaximumMonsterLevel", "ItemLevel", "ItemType")
                select '{GRUPO_NECKLACE}', "MonsterId", "GameConfigurationId", 'Golden Derkon: Box of Necklace', "Chance",
                "MinimumMonsterLevel", "MaximumMonsterLevel", null, "ItemType" from config."DropItemGroup" where "Id" = '{grupos[1]}';''',
            f'''insert into config."DropItemGroupItemDefinition" values ('{GRUPO_NECKLACE}', '{NECKLACE}');''']
    sql.append(DERKON % ("Golden Dragon||", "Golden Derkon||"))
    for m, _, f in MOBS:
        g = grupos[f] if f else GRUPO_NECKLACE
        sql.append(f'''insert into config."MonsterDefinitionDropItemGroup" select "Id", '{g}' from config."MonsterDefinition" where "Number" = {m};''')
    sql.append("commit;")
    psql("\n".join(sql))
    ver()


def ver():
    nomes = dict(l.split("|", 1) for l in psql('''select "Number", split_part("Name", '|', 1) from config."GameMapDefinition"''').splitlines())
    for mob in config()["Mobs"]["$values"]:
        m = mob["MonsterId"]
        nome = psql(f'''select split_part("Designation", '|', 1) from config."MonsterDefinition" where "Number" = {m}''')
        drop = psql(f'''select split_part(g."Description", '|', 1) || ' (nivel ' || coalesce(g."ItemLevel"::text, '-') || ', chance '
            || g."Chance" || ': ' || (select string_agg(split_part(d."Name", '|', 1), ', ') from config."DropItemGroupItemDefinition" x
            join config."ItemDefinition" d on d."Id" = x."ItemDefinitionId" where x."DropItemGroupId" = g."Id") || ')'
            from config."MonsterDefinitionDropItemGroup" y join config."DropItemGroup" g on g."Id" = y."DropItemGroupId"
            join config."MonsterDefinition" m on m."Id" = y."MonsterDefinitionId" where m."Number" = {m}''')
        mapas = ", ".join(nomes.get(str(i), str(i)) for i in mob["MapIds"]["$values"])
        print(f'{mob["Count"]:>2} x {nome}: {mapas} -> {drop or "sem caixa"}')
    print("Necklace em:", psql(f'''select string_agg(distinct split_part(g."Description", '|', 1), '; ') from config."DropItemGroupItemDefinition" x
        join config."DropItemGroup" g on g."Id" = x."DropItemGroupId" where x."ItemDefinitionId" = '{NECKLACE}' '''))


def voltar():
    a = json.load(open(ANTES))
    texto = json.dumps(a["config"], ensure_ascii=False, indent=2).replace("'", "''")
    sql = ["begin;",
           f'''update config."PlugInConfiguration" set "CustomConfiguration" = '{texto}' where "TypeId" = '{PLUGIN}';''',
           f'''delete from config."MonsterDefinitionDropItemGroup" where "MonsterDefinitionId" in
               (select "Id" from config."MonsterDefinition" where "Number" in ({DOURADOS}));''',
           f'''delete from config."DropItemGroupItemDefinition" where "DropItemGroupId" = '{GRUPO_NECKLACE}';''',
           f'''delete from config."DropItemGroup" where "Id" = '{GRUPO_NECKLACE}';''']
    for g in a["grupos"].values():
        d = a["descricoes"][g].replace("'", "''")
        sql += [f'''insert into config."DropItemGroupItemDefinition" values ('{g}', '{NECKLACE}') on conflict do nothing;''',
                f'''update config."DropItemGroup" set "Description" = '{d}' where "Id" = '{g}';''']
    for linha in a["ligacoes"]:
        m, g = linha.split()
        sql.append(f'''insert into config."MonsterDefinitionDropItemGroup" select "Id", '{g}' from config."MonsterDefinition" where "Number" = {m};''')
    sql.append(DERKON % ("Golden Derkon||", "Golden Dragon||"))
    sql.append("commit;")
    psql("\n".join(sql))
    print("voltou o antes")
    ver()


if __name__ == "__main__":
    voltar() if "--voltar" in sys.argv else ver() if "--ver" in sys.argv else gravar()
