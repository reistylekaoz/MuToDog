#!/usr/bin/env python3
"""Set do Grand Master no bau da conta testgm: Venom Mist +15, Grand Viper Staff +15 e Grand Soul Shield +15, cada um com
4 linhas excelentes (tier Lendario), luck e o add no maximo; Ring of Magic, Ring of Wind, Pendant of Water (4 excelentes
e add no maximo) e os 2 Rage Earring, todos +15. Arma, escudo e armadura ganham a semente do Excellent Bonus Options.

A conta tem que estar fora do jogo (com ela dentro o servidor regrava o bau ao sair): rode antes o login de teste do
ferramentas/dar_item.sh e grave logo depois que ele entrar.
Uso: python3 ferramentas/bau_testgm_dw.py [conta]     (padrao testgm)
"""
import os
import random
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
CONTA = sys.argv[1] if len(sys.argv) > 1 else "testgm"
NIVEL = 15
TIER = 5   # 1 Comum .. 5 Lendario (ExcellentTiers.cs)

# grupo, numero, slot do bau (8 x 15), numeros das linhas excelentes, luck, semente do bonus excelente
DEFESA = [6, 4, 3, 2]       # vida, reducao de dano, reflexo, taxa de defesa
MAGIA = [6, 4, 5, 3]        # dano excelente, magia +2%, magia +nivel/20, velocidade
ITENS = [
    (7, 30, 40, DEFESA, True, True),    # Venom Mist Helm
    (9, 30, 42, DEFESA, True, True),    # Venom Mist Pants
    (10, 30, 44, DEFESA, True, True),   # Venom Mist Gloves
    (11, 30, 46, DEFESA, True, True),   # Venom Mist Boots
    (8, 30, 56, DEFESA, True, True),    # Venom Mist Armor (2 x 3)
    (6, 15, 58, DEFESA, True, True),    # Grand Soul Shield (2 x 3)
    (5, 12, 60, MAGIA, True, True),     # Grand Viper Staff (1 x 4)
    (13, 24, 61, DEFESA, False, False), # Ring of Magic
    (13, 23, 62, DEFESA, False, False), # Ring of Wind
    (13, 27, 63, MAGIA, False, False),  # Pendant of Water
    (12, 449, 69, [], False, False),    # Rage Earring (Left)
    (12, 457, 70, [], False, False),    # Rage Earring (Right)
]


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-At", "-F", "\t", "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    if r.returncode:
        sys.exit(r.stderr)
    return [l.split("\t") for l in r.stdout.splitlines()]


bau = psql(f'''select "VaultId" from data."Account" where "LoginName" = '{CONTA}' ''')[0][0]
ocupado = set()
for s, w, h in psql(f'''select i."ItemSlot", d."Width", d."Height" from data."Item" i
        join config."ItemDefinition" d on d."Id" = i."DefinitionId" where i."ItemStorageId" = '{bau}' '''):
    s, w, h = int(s), int(w), int(h)
    ocupado |= {s + a + 8 * b for a in range(w) for b in range(h)}

sql = ["begin;"]
for g, n, slot, exc, luck, semente in ITENS:
    d_id, w, h, dur = psql(f'''select "Id", "Width", "Height", "Durability" from config."ItemDefinition"
        where "Group" = {g} and "Number" = {n}''')[0]
    casas = {slot + a + 8 * b for a in range(int(w)) for b in range(int(h))}
    if casas & ocupado or slot % 8 + int(w) > 8:
        sys.exit(f"slot {slot} ocupado pro item {g},{n}")
    ocupado |= casas
    # opcoes que o item aceita: tipo (nome) e numero -> id, nivel maximo
    ops = {}
    for oid, tipo, num, nmax in psql(f'''select o."Id", t."Name", o."Number",
            coalesce((select max("Level") from config."ItemOptionOfLevel" lv where lv."IncreasableItemOptionId" = o."Id"), 0)
        from config."ItemDefinitionItemOptionDefinition" x join config."IncreasableItemOption" o
            on o."ItemOptionDefinitionId" = x."ItemOptionDefinitionId"
        join config."ItemOptionType" t on t."Id" = o."OptionTypeId" where x."ItemDefinitionId" = '{d_id}' '''):
        ops[(tipo.split("||")[0], int(num))] = (oid, int(nmax))
    pe = (random.randrange(2048) + 1) << 4 if semente else 0
    item = f"gen_random_uuid()"
    sql.append(f'''with i as (insert into data."Item" ("Id", "ItemStorageId", "DefinitionId", "ItemSlot", "Durability",
        "Level", "HasSkill", "SocketCount", "StorePrice", "PetExperience")
        values ({item}, '{bau}', '{d_id}', {slot}, {dur}, {NIVEL}, false, 0, 0, {pe}) returning "Id")
        insert into data."ItemOptionLink" ("Id", "ItemOptionId", "ItemId", "Level", "Index") select gen_random_uuid(), v.o, i."Id", v.l, 0
        from i, (values {", ".join(f"('{o}'::uuid, {l})" for o, l in
            [(ops[("Excellent Option", e)][0], TIER) for e in exc]
            + ([(ops[("Luck (Critical Damage Chance 5%)", 0)][0], 0)] if luck else [])
            + [(o, m) for (t, _), (o, m) in ops.items() if t == "Option"])
            or "(null::uuid, 0)"}) as v(o, l) where v.o is not null;''')
sql.append("commit;")
psql("\n".join(sql))
print(f"gravado no bau de {CONTA}: {len(ITENS)} itens +{NIVEL}")
for linha in psql(f'''select i."ItemSlot", split_part(d."Name", '||', 1), i."Level", count(l."Id"), i."PetExperience" >> 4
        from data."Item" i join config."ItemDefinition" d on d."Id" = i."DefinitionId"
        left join data."ItemOptionLink" l on l."ItemId" = i."Id"
        where i."ItemStorageId" = '{bau}' and i."ItemSlot" >= 40 group by 1, 2, 3, 5 order by 1'''):
    print("  slot %s  %s +%s  opcoes %s  semente %s" % tuple(linha))
