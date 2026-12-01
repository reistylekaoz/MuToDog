#!/usr/bin/env python3
"""Tres caixas no OpenMU daqui (08/11, o Murilo: "box kundun pra sets e escudos, box weapon pra armas e box necklace
pra rings e pendants, weapon vai de +1 ate +5, necklace e unico").

- Box of Kundun +1..+5 (14,11 nivel 8 a 12): fica so com escudos e pecas de set (grupos 6 a 11).
- Box of Weapon +1..+5 (14,154 nivel 8 a 12, como a Kundun): as armas (grupos 0 a 5) que a Kundun do mesmo +N soltava.
- Box of Necklace (14,155, unica, nivel maximo 0): os aneis e pendants (grupo 13) que a Kundun soltava.
Todas soltam so excelente; o tier vem do +N (Necklace sorteia, ferramentas/openmu-caixas.patch).
Drop: cada monstro dourado (Goblin +1, Titan +2, Dragon +3, Lizard King +4, Tantallos +5) solta 1 caixa no nivel dele,
sorteada entre as 3 (1/3 cada: o grupo do dourado escolhe um dos itens possiveis por igual; a Necklace cai sem +N porque
o servidor corta o nivel no maximo da definicao).
Item: copia da 14,11 (1x1). O que sai da Kundun fica em caixas/kundun_tirados.csv pra voltar.

Uso: python3 ferramentas/caixas_openmu.py            grava
     python3 ferramentas/caixas_openmu.py --voltar   devolve a Kundun como era e tira as 2 caixas (e os itens delas)
     python3 ferramentas/caixas_openmu.py --chances  Necklace: 45 % pendant, 45 % ring, 10 % brinco (24/11;
                                                     --chances-voltar junta de novo)
Depois: reinicie o OpenMU (servidor.sh desligar e ligar-teste).
"""
import csv
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
PASTA = os.path.join(RAIZ, "ferramentas", "caixas")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
KUNDUN = "00000080-000e-000b-0000-000000000000"
WEAPON = "00000080-000e-009a-0000-000000000154"
NECKLACE = "00000080-000e-009b-0000-000000000155"
ARMAS, KUNDUN_FICA, ANEIS = (0, 1, 2, 3, 4, 5), (6, 7, 8, 9, 10, 11), (13,)
COLS = ('"ItemSlotId", "ConsumeEffectId", "SkillId", "GameConfigurationId", "Width", "Height", "DropsFromMonsters", '
        '"IsAmmunition", "IsBoundToCharacter", "DropLevel", "Durability", "Group", "Value", '
        '"MaximumSockets", "PetExperienceFormula", "StorageLimitPerCharacter", "MaximumDropLevel", "IsQuestItem", '
        '"IsDroppable", "IsPersonalStoreSellable", "IsRepairable", "IsSellableToNpc", "IsStorable", "IsTradable"')
GCOLS = ('"MonsterId", "Chance", "MinimumMonsterLevel", "MaximumMonsterLevel", "ItemLevel", "ItemType", "MoneyAmount", '
         '"MinimumLevel", "MaximumLevel", "RequiredCharacterLevel", "DropEffect"')


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True, stdin=subprocess.DEVNULL,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib"), "PGPASSWORD": "local"})
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def grupo_kundun(nivel):
    return psql(f'''select "Id" from config."ItemDropItemGroup" where "ItemDefinitionId" = '{KUNDUN}'
        and "SourceItemLevel" = {nivel} and "ItemType" = 2''')


def itens(grupo, de_grupos):
    return psql(f'''select x."ItemDefinitionId" from config."ItemDropItemGroupItemDefinition" x
        join config."ItemDefinition" d on d."Id" = x."ItemDefinitionId"
        where x."ItemDropItemGroupId" = '{grupo}' and d."Group" in ({",".join(map(str, de_grupos))})''').split()


def gravar():
    if psql(f'''select 1 from config."ItemDefinition" where "Id" = '{WEAPON}' '''):
        sys.exit("ja gravado (rode --voltar antes)")
    os.makedirs(PASTA, exist_ok=True)
    sql = ["begin;"]
    for item, numero, nome, maximo in [(WEAPON, 154, "Box of Weapon", 15), (NECKLACE, 155, "Box of Necklace", 0)]:
        sql.append(f'''insert into config."ItemDefinition" ("Id", "Number", "Name", "MaximumItemLevel", {COLS})
            select '{item}', {numero}, '{nome}', {maximo}, {COLS} from config."ItemDefinition" where "Id" = '{KUNDUN}';''')
    tirados, aneis = [], []
    for nivel in range(8, 13):
        g = grupo_kundun(nivel)
        armas = itens(g, ARMAS)
        aneis += [a for a in itens(g, ANEIS) if a not in aneis]
        novo = f"00000200-0e9a-{nivel:04x}-0000-000000000154"
        sql.append(f'''insert into config."ItemDropItemGroup" ("Id", "ItemDefinitionId", "Description", "SourceItemLevel", {GCOLS})
            select '{novo}', '{WEAPON}', 'Box of Weapon +{nivel - 7}', {nivel}, {GCOLS} from config."ItemDropItemGroup" where "Id" = '{g}';''')
        sql += [f'''insert into config."ItemDropItemGroupItemDefinition" values ('{novo}', '{a}');''' for a in armas]
        fora = [i for i in itens(g, ARMAS + ANEIS)]
        tirados += [(g, i) for i in fora]
        sql.append(f'''delete from config."ItemDropItemGroupItemDefinition" where "ItemDropItemGroupId" = '{g}'
            and "ItemDefinitionId" in ({",".join(f"'{i}'" for i in fora)});''')
    g = grupo_kundun(10)
    novo = "00000200-0e9b-0000-0000-000000000155"
    sql.append(f'''insert into config."ItemDropItemGroup" ("Id", "ItemDefinitionId", "Description", "SourceItemLevel", {GCOLS})
        select '{novo}', '{NECKLACE}', 'Box of Necklace', 0, {GCOLS} from config."ItemDropItemGroup" where "Id" = '{g}';''')
    sql += [f'''insert into config."ItemDropItemGroupItemDefinition" values ('{novo}', '{a}');''' for a in aneis]
    # dourados: o grupo "Box of Kundun +N" do monstro passa a ter as 3 caixas
    for d in psql(f'''select "DropItemGroupId" from config."DropItemGroupItemDefinition" x join config."DropItemGroup" g
            on g."Id" = x."DropItemGroupId" where x."ItemDefinitionId" = '{KUNDUN}' and g."ItemLevel" between 8 and 12''').split():
        sql += [f'''insert into config."DropItemGroupItemDefinition" values ('{d}', '{WEAPON}'), ('{d}', '{NECKLACE}');''']
    sql.append("commit;")
    with open(os.path.join(PASTA, "kundun_tirados.csv"), "w", newline="") as f:
        csv.writer(f).writerows([("grupo", "item")] + tirados)
    psql("\n".join(sql))
    conferir()


def conferir():
    for item, nome in [(KUNDUN, "Kundun"), (WEAPON, "Weapon"), (NECKLACE, "Necklace")]:
        print(nome, psql(f'''select string_agg(n, ' · ' order by l) from (select g."SourceItemLevel" l,
            g."SourceItemLevel" || ': ' || count(*) || ' itens, grupos ' || string_agg(distinct d."Group"::text, ',') n
            from config."ItemDropItemGroup" g join config."ItemDropItemGroupItemDefinition" x on x."ItemDropItemGroupId" = g."Id"
            join config."ItemDefinition" d on d."Id" = x."ItemDefinitionId"
            where g."ItemDefinitionId" = '{item}' and g."ItemType" = 2 group by 1) t'''))
    print("dourados:", psql(f'''select string_agg(g."ItemLevel" || '=' || n, ' ' order by g."ItemLevel") from (select
        x."DropItemGroupId", count(*) n from config."DropItemGroupItemDefinition" x where x."ItemDefinitionId" in
        ('{KUNDUN}', '{WEAPON}', '{NECKLACE}') group by 1) t join config."DropItemGroup" g on g."Id" = t."DropItemGroupId"
        where g."ItemLevel" between 8 and 12'''), "(caixas por grupo)")


def voltar():
    arq = os.path.join(PASTA, "kundun_tirados.csv")
    linhas = list(csv.reader(open(arq)))[1:] if os.path.exists(arq) else []
    sql = ["begin;"]
    sql += [f'''insert into config."ItemDropItemGroupItemDefinition" values ('{g}', '{i}') on conflict do nothing;''' for g, i in linhas]
    for item in (WEAPON, NECKLACE):
        sql += [f'''delete from config."DropItemGroupItemDefinition" where "ItemDefinitionId" = '{item}';''',
                f'''delete from config."ItemDropItemGroupItemDefinition" where "ItemDropItemGroupId" in
                    (select "Id" from config."ItemDropItemGroup" where "ItemDefinitionId" = '{item}');''',
                f'''delete from config."ItemDropItemGroup" where "ItemDefinitionId" = '{item}';''',
                f'''delete from data."Item" where "DefinitionId" = '{item}';''',
                f'''delete from config."ItemDefinition" where "Id" = '{item}';''']
    sql.append("commit;")
    psql("\n".join(sql))
    print("voltou:", len(linhas), "itens de volta na Kundun, Weapon e Necklace fora")
    conferir()


NECK_GRUPO = "00000200-0e9b-0000-0000-000000000155"
NECK_ANEIS = "00000200-0e9b-0001-0000-000000000155"
NECK_BRINCOS = "00000200-0e9b-0002-0000-000000000155"
BRINCOS = (449, 457)  # Rage Earring (Left) e (Right)


def chances():
    """24/11 (Murilo: "na minha box necklace so dropou pendant, coloque a odd de 45 pendant, 45 ring e 10% de earring"):
    o grupo da Necklace fica com os pendants (0,45), um grupo novo com os aneis (0,45) e outro com os brincos (0,10).
    O servidor sorteia o grupo pela chance (DefaultDropGenerator.SelectRandomGroup) e o item dentro dele por igual."""
    if psql(f'''select 1 from config."ItemDropItemGroup" where "Id" = '{NECK_ANEIS}' '''):
        sys.exit("ja gravado (rode --chances-voltar antes)")
    aneis = psql(f'''select x."ItemDefinitionId" from config."ItemDropItemGroupItemDefinition" x join config."ItemDefinition" d
        on d."Id" = x."ItemDefinitionId" where x."ItemDropItemGroupId" = '{NECK_GRUPO}' and d."Name" like 'Ring%' ''').split()
    brincos = psql(f'''select "Id" from config."ItemDefinition" where "Group" = 12 and "Number" in {BRINCOS}''').split()
    sql = ["begin;", f'''update config."ItemDropItemGroup" set "Chance" = 0.45, "Description" = 'Box of Necklace: pendants'
        where "Id" = '{NECK_GRUPO}';''']
    for novo, nome, chance, lista in [(NECK_ANEIS, "aneis", 0.45, aneis), (NECK_BRINCOS, "brincos", 0.10, brincos)]:
        cols = GCOLS.replace('"Chance"', str(chance))
        sql.append(f'''insert into config."ItemDropItemGroup" ("Id", "ItemDefinitionId", "Description", "SourceItemLevel", {GCOLS})
            select '{novo}', "ItemDefinitionId", 'Box of Necklace: {nome}', 0, {cols}
            from config."ItemDropItemGroup" where "Id" = '{NECK_GRUPO}';''')
        sql += [f'''insert into config."ItemDropItemGroupItemDefinition" values ('{novo}', '{i}');''' for i in lista]
    sql.append(f'''delete from config."ItemDropItemGroupItemDefinition" where "ItemDropItemGroupId" = '{NECK_GRUPO}'
        and "ItemDefinitionId" in ({",".join(f"'{i}'" for i in aneis)});''')
    sql.append("commit;")
    psql("\n".join(sql))
    ver_chances()


def chances_voltar():
    sql = ["begin;", f'''insert into config."ItemDropItemGroupItemDefinition" select '{NECK_GRUPO}', "ItemDefinitionId"
        from config."ItemDropItemGroupItemDefinition" where "ItemDropItemGroupId" = '{NECK_ANEIS}';''']
    for g in (NECK_ANEIS, NECK_BRINCOS):
        sql += [f'''delete from config."ItemDropItemGroupItemDefinition" where "ItemDropItemGroupId" = '{g}';''',
                f'''delete from config."ItemDropItemGroup" where "Id" = '{g}';''']
    sql += [f'''update config."ItemDropItemGroup" set "Chance" = 1, "Description" = 'Box of Necklace'
        where "Id" = '{NECK_GRUPO}';''', "commit;"]
    psql("\n".join(sql))
    ver_chances()


def ver_chances():
    print(psql(f'''select g."Description" || ' ' || g."Chance" || ': ' || string_agg(split_part(d."Name", '||', 1), ', ' order by d."Number")
        from config."ItemDropItemGroup" g join config."ItemDropItemGroupItemDefinition" x on x."ItemDropItemGroupId" = g."Id"
        join config."ItemDefinition" d on d."Id" = x."ItemDefinitionId" where g."ItemDefinitionId" = '{NECKLACE}'
        group by g."Description", g."Chance" order by 1'''))


if __name__ == "__main__":
    if "--chances" in sys.argv:
        chances()
        sys.exit()
    if "--chances-voltar" in sys.argv:
        chances_voltar()
        sys.exit()
    voltar() if "--voltar" in sys.argv else conferir() if "--ver" in sys.argv else gravar()
