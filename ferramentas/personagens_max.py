#!/usr/bin/env python3
"""Summoner e Rage Fighter maximizados numa conta de teste (pedido de 10/11: "na conta test1, crie uma summoner e um rf
maximizados, com o ultimo set, armas, asa, montaria, brincos e rings").

Cada um nasce na 3a classe (Dimension Master e Fist Master), nivel 400, master level 200 com os 200 pontos livres pra
arvore, 32767 em cada atributo, todas as skills da classe e o equipamento vestido, tudo +15: set Lilium / Phoenix Soul
com 4 linhas excelentes (tier Lendario), luck e o add no maximo; Raven Stick + Book of Lagle / 2 Phoenix Soul Star;
Wing of Dimension / Cape of Overrule com as 4 opcoes de asa; Fenrir dourada; 2 aneis, pendente e os 2 Rage Earring.

A conta tem que estar fora do jogo (com ela dentro o servidor regrava tudo ao sair): rode antes o login de teste do
ferramentas/dar_item.sh. Se a conta estiver cheia (5), passe --mover Nome1,Nome2 --para conta: os personagens vao
pra outra conta (nada se apaga; voltar e trocar o AccountId de novo).
Uso: python3 ferramentas/personagens_max.py test1 [--mover novoDw,test1Dw --para test0]
"""
import os
import random
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
NIVEL, TIER, ATRIBUTO = 15, 5, 32767
LORENCIA = "00000300-0000-0000-0000-000000000000"
DEFESA = [6, 4, 3, 2]   # vida, reducao de dano, reflexo, taxa de defesa
ATAQUE = [6, 4, 5, 3]   # dano excelente, dano +2%, dano +nivel/20, velocidade
ASA = [1, 2, 3, 4]      # ignora defesa, devolve dano, recupera vida, recupera mana

# slot: 0 mao esquerda, 1 direita, 2 elmo, 3 armadura, 4 calca, 5 luva, 6 bota, 7 asa, 8 pet, 9 pendente,
# 10 e 11 aneis, 237 brinco direito, 238 esquerdo. (grupo, numero, slot, excelentes, luck, numero do add ou None, semente)
SUMMONER = ("test1Sum", 23, [
    (5, 34, 0, ATAQUE, True, 0, True),     # Raven Stick
    (5, 23, 1, ATAQUE, True, 0, True),     # Book of Lagle
    (7, 44, 2, DEFESA, True, 0, True),     # Lilium Helm
    (8, 44, 3, DEFESA, True, 0, True),     # Lilium Armor
    (9, 44, 4, DEFESA, True, 0, True),     # Lilium Pants
    (10, 44, 5, DEFESA, True, 0, True),    # Lilium Gloves
    (11, 44, 6, DEFESA, True, 0, True),    # Lilium Boots
    (12, 43, 7, ASA, True, 3, False),      # Wing of Dimension (add de magia)
    (13, 37, 8, [], False, None, False),   # Horn of Fenrir (dourada)
    (13, 27, 9, ATAQUE, False, 0, False),  # Pendant of Water
    (13, 24, 10, DEFESA, False, 0, False), # Ring of Magic
    (13, 23, 11, DEFESA, False, 0, False), # Ring of Wind
    (12, 449, 238, [], False, None, False),  # Rage Earring (Left)
    (12, 457, 237, [], False, None, False),  # Rage Earring (Right)
])
RAGE_FIGHTER = ("test1Rf", 25, [
    (0, 35, 0, ATAQUE, True, 0, True),     # Phoenix Soul Star
    (0, 35, 1, ATAQUE, True, 0, True),     # Phoenix Soul Star
    (7, 73, 2, DEFESA, True, 0, True),     # Phoenix Soul Helmet
    (8, 73, 3, DEFESA, True, 0, True),     # Phoenix Soul Armor
    (9, 73, 4, DEFESA, True, 0, True),     # Phoenix Soul Pants
    (11, 73, 6, DEFESA, True, 0, True),    # Phoenix Soul Boots (o RF nao usa luva)
    (12, 50, 7, ASA, True, 3, False),      # Cape of Overrule (add de dano)
    (13, 37, 8, [], False, None, False),   # Horn of Fenrir (dourada)
    (13, 13, 9, ATAQUE, False, 0, False),  # Pendant of Fire
    (13, 21, 10, DEFESA, False, 0, False), # Ring of Fire
    (13, 22, 11, DEFESA, False, 0, False), # Ring of Earth
    (12, 449, 238, [], False, None, False),
    (12, 457, 237, [], False, None, False),
])
SKILLS = {23: [2, 4, 7, 11, 45, 214, 215, 217, 218, 219, 221, 222, 223, 224, 225, 230],
          25: [260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 270]}


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-At", "-F", "\t", "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    if r.returncode:
        sys.exit(r.stderr)
    return [l.split("\t") for l in r.stdout.splitlines()]


def item_sql(storage, g, n, slot, exc, luck, add, semente):
    d_id, dur, skill = psql(f'''select "Id", "Durability", "SkillId" is not null from config."ItemDefinition"
        where "Group" = {g} and "Number" = {n}''')[0]
    ops = {}
    for oid, tipo, num, nmax in psql(f'''select o."Id", t."Name", o."Number",
            coalesce((select max("Level") from config."ItemOptionOfLevel" lv where lv."IncreasableItemOptionId" = o."Id"), 0)
        from config."ItemDefinitionItemOptionDefinition" x join config."IncreasableItemOption" o
            on o."ItemOptionDefinitionId" = x."ItemOptionDefinitionId"
        join config."ItemOptionType" t on t."Id" = o."OptionTypeId" where x."ItemDefinitionId" = '{d_id}' '''):
        ops.setdefault((tipo.split("||")[0], int(num)), []).append((oid, int(nmax)))
    links = []
    for e in exc:
        tipo = "Wing Option" if ("Wing Option", e) in ops else "Excellent Option"
        links.append((ops[(tipo, e)][0][0], TIER))
    if luck:
        links.append((ops[("Luck (Critical Damage Chance 5%)", 0)][0][0], 0))
    if add is not None:
        o, m = ops[("Option", add)][0]
        links.append((o, m))
    if (g, n) == (13, 37):   # Fenrir dourada: as 4 linhas do Gold Fenrir
        links += [(o, 0) for o, _ in ops[("Gold Fenrir Option", 4)]]
    pe = (random.randrange(2048) + 1) << 4 if semente else 0
    nivel = 0 if g == 13 and n == 37 else NIVEL
    vals = ", ".join(f"('{o}'::uuid, {l})" for o, l in links) or "(null::uuid, 0)"
    return f'''with i as (insert into data."Item" ("Id", "ItemStorageId", "DefinitionId", "ItemSlot", "Durability",
        "Level", "HasSkill", "SocketCount", "StorePrice", "PetExperience")
        values (gen_random_uuid(), '{storage}', '{d_id}', {slot}, {dur}, {nivel}, {skill == "t"}, 0, 0, {pe}) returning "Id")
        insert into data."ItemOptionLink" ("Id", "ItemOptionId", "ItemId", "Level", "Index") select gen_random_uuid(), v.o, i."Id", v.l, 0
        from i, (values {vals}) as v(o, l) where v.o is not null;'''


def main():
    a = sys.argv[1:]
    conta = a[0]
    conta_id = psql(f'''select "Id" from data."Account" where "LoginName" = '{conta}' ''')[0][0]
    sql = ["begin;"]
    if "--mover" in a:
        nomes = a[a.index("--mover") + 1].split(",")
        destino = a[a.index("--para") + 1]
        dest_id = psql(f'''select "Id" from data."Account" where "LoginName" = '{destino}' ''')[0][0]
        livres = sorted(set(range(5)) - {int(s) for (s,) in psql(
            f'''select "CharacterSlot" from data."Character" where "AccountId" = '{dest_id}' ''')})
        if len(livres) < len(nomes):
            sys.exit(f"{destino} so tem {len(livres)} vaga(s)")
        for nome, s in zip(nomes, livres):
            sql.append(f'''update data."Character" set "AccountId" = '{dest_id}', "CharacterSlot" = {s}
                where "Name" = '{nome}' and "AccountId" = '{conta_id}';''')
            print(f"{nome} vai pra {destino}, slot {s}")
    ocupados = {int(s) for (s,) in psql(f'''select "CharacterSlot" from data."Character" where "AccountId" = '{conta_id}'
        and "Name" not in ({",".join(f"'{n}'" for n in (a[a.index("--mover") + 1].split(",") if "--mover" in a else ["-"]))})''')}
    livres = sorted(set(range(5)) - ocupados)
    for (nome, classe, itens), slot in zip((SUMMONER, RAGE_FIGHTER), livres):
        if psql(f'''select 1 from data."Character" where lower("Name") = lower('{nome}')'''):
            sys.exit(f"{nome} ja existe")
        cls = psql(f'''select "Id" from config."CharacterClass" where "Number" = {classe}''')[0][0]
        inv = psql("select gen_random_uuid()")[0][0]
        pid = psql("select gen_random_uuid()")[0][0]
        sql.append(f'''insert into data."ItemStorage" ("Id", "Money") values ('{inv}', 2000000000);''')
        sql.append(f'''insert into data."Character" ("Id", "CharacterClassId", "CurrentMapId", "InventoryId", "AccountId",
            "Name", "CharacterSlot", "CreateDate", "Experience", "MasterExperience", "LevelUpPoints", "MasterLevelUpPoints",
            "PositionX", "PositionY", "PlayerKillCount", "StateRemainingSeconds", "State", "CharacterStatus", "Pose",
            "UsedFruitPoints", "UsedNegFruitPoints", "InventoryExtensions", "IsStoreOpened")
            values ('{pid}', '{cls}', '{LORENCIA}', '{inv}', '{conta_id}', '{nome}', {slot}, now(), 3822148080, 0, 0, 200,
            {137 + slot}, 128, 0, 0, 0, 0, 0, 0, 0, 0, false);''')
        valores = {"Level": 400, "Master Level": 200, "Base Strength": ATRIBUTO, "Base Agility": ATRIBUTO,
                   "Base Vitality": ATRIBUTO, "Base Energy": ATRIBUTO, "Points per Level up": 7 if classe == 25 else 5,
                   "Resets": 0, "Current Health": 999999, "Current Mana": 999999, "Current Shield": 999999,
                   "Current Ability": 999999}   # o servidor corta a vida/mana no maximo ao entrar
        for nome_attr, v in valores.items():
            sql.append(f'''insert into data."StatAttribute" ("Id", "DefinitionId", "CharacterId", "Value")
                select gen_random_uuid(), "Id", '{pid}', {v} from config."AttributeDefinition"
                where split_part("Designation", '||', 1) = '{nome_attr}';''')
        sql.append(f'''insert into data."SkillEntry" ("Id", "SkillId", "CharacterId", "Level")
            select gen_random_uuid(), "Id", '{pid}', 0 from config."Skill" where "Number" in ({",".join(map(str, SKILLS[classe]))});''')
        for it in itens:
            sql.append(item_sql(inv, *it))
        print(f"{nome}: slot {slot}, {len(itens)} itens vestidos")
    sql.append("commit;")
    psql("\n".join(sql))


main()
