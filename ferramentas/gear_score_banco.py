#!/usr/bin/env python3
"""Gear score de um personagem tirado do banco, pela conta do servidor (GearScore.cs): pra conferir o que o cliente
mostra (MuMain rodada 12: o ícone do GS vem do servidor; a caixa do item conta cada linha excelente como Raro, porque o
protocolo do MuMain não traz o tier). Mostra por item: Base, Grade do servidor (com o tier do banco) e Grade sem tier.
Uso: python3 ferramentas/gear_score_banco.py <personagem>"""
import json
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
NIVEL = [0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 35, 43, 52, 65, 80, 100]
TIER = [0, 6, 12, 20, 30, 45]
ASA1 = {"12,0", "12,1", "12,2", "12,41"}
ASA2 = {"12,3", "12,4", "12,5", "12,6", "12,42", "12,49", "13,30"}
ASA3 = {"12,36", "12,37", "12,38", "12,39", "12,40", "12,43", "12,50"}
EXC, ASA, SORTE, OPCAO = ("6487c498-58e0-48e5-b409-35d7598313fc", "55cb57a7-4fc6-47bb-9fee-84e6c4ebce95",
                          "3e3e9be8-4e16-4f27-a7cf-986d48454d76", "f193f91e-86d7-4456-add8-a3667e731303")


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu",
                        "-At", "-F", "\t", "-c", sql], capture_output=True, text=True, check=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib")})
    return [l.split("\t") for l in r.stdout.splitlines()]


nome = sys.argv[1]
base = json.load(open(os.path.join(RAIZ, "godot/dados/gear_score_base.json")))
itens = psql(f"""select i."Id", i."ItemSlot", d."Group", d."Number", split_part(d."Name", '||', 1), i."Level", i."Durability",
    i."HasSkill", exists(select 1 from data."ItemItemOfItemSet" s join config."ItemOfItemSet" o on o."Id" = s."ItemOfItemSetId"
    where s."ItemId" = i."Id" and o."AncientSetDiscriminator" <> 0)
    from data."Item" i join data."Character" c on c."InventoryId" = i."ItemStorageId"
    join config."ItemDefinition" d on d."Id" = i."DefinitionId" where c."Name" = '{nome}' and i."ItemSlot" < 12 order by 2""")
total = total_raro = 0
for iid, slot, g, n, nm, lv, dur, skill, anc in itens:
    k = f"{g},{n}"
    if k not in base:
        continue
    ops = psql(f"""select o."OptionTypeId", o."Number", l."Level" from data."ItemOptionLink" l
        join config."IncreasableItemOption" o on o."Id" = l."ItemOptionId" where l."ItemId" = '{iid}'""")
    s = base[k] + NIVEL[min(max(int(lv), 0), 15)]
    s_raro = s
    ger = 1 if k in ASA1 else 2 if k in ASA2 else 3 if k in ASA3 else 0
    if ger != 1:
        for tipo, num, nivel in ops:
            if tipo in (EXC, ASA) and 1 <= int(num) <= (4 if ger else 6):
                s += TIER[int(nivel) if 1 <= int(nivel) <= 5 else 3]
                s_raro += TIER[3]
    extra = (15 if any(o[0] == SORTE for o in ops) else 0) + (10 if skill == "t" else 0) + \
        5 * min(max(max([int(o[2]) for o in ops if o[0] == OPCAO] or [0]), 0), 7) + (25 if anc == "t" else 0)
    s += extra
    s_raro += extra
    if int(float(dur)) > 0:
        total += s
        total_raro += s_raro
    print(f"slot {slot:>2} {nm:<28} +{lv:<2} base {base[k]:>4}  grade servidor {s:>4}  grade sem tier {s_raro:>4}")
print(f"{nome}: gear score do servidor {total} (sem tier {total_raro}); defesa e dano +{total / 100:.2f}%, "
      f"dano excelente +{int(total * 1.5 + 0.001)}, vida +{total * 4}")
