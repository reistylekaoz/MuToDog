"""Dica do item (16/11, dono: "Não veio nenhum status atualizado nesses items [...] veio sem nenhum add"): o
dados/itens_bmd.json veio do Item.bmd do S6 e nao tem os itens que entraram depois (set Phoenix Soul 7..11,73,
Phoenix Soul Star 0,35 etc.). Sem a ficha, a caixa do item mostra so nome e Gear Score (DicaItem.linhas sai cedo).
Este script cria a ficha dos que faltam a partir do banco do OpenMU (dano, defesa, velocidade, requisitos, classes,
durabilidade), partindo de um item vizinho do mesmo grupo pros campos que o banco nao tem (slot, maos, tipo de ataque).
  python3 ferramentas/dica_itens_novos.py --conferir   -> gera tambem os que ja existem e conta o que bate
  python3 ferramentas/dica_itens_novos.py              -> grava os que faltam em godot/dados/itens_bmd.json
Os itens que ja existem nao mudam."""
import json, os, subprocess, sys, collections

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PG = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
ARQ = os.path.join(RAIZ, "godot", "dados", "itens_bmd.json")


def psql(sql):
    r = subprocess.run([f"{PG}/bin/psql", "-h", os.path.join(RAIZ, "sock"), "-U", "postgres", "-d", "openmu", "-At", "-F", "\t"],
                       input=sql, env={**os.environ, "PGPASSWORD": "local", "LD_LIBRARY_PATH": f"{PG}/lib"},
                       capture_output=True, text=True, check=True)
    return [l.split("\t") for l in r.stdout.splitlines() if l]


BASE = {"Minimum Physical Base Damage By Weapon": "dano_min", "Maximum Physical Base Damage By Weapon": "dano_max",
        "Base Defense": "defesa", "Defense Rate (PvM)": "bloqueio", "Attack Speed by Weapons": "velocidade",
        "Walk Speed": "andar", "Staff Rise Percentage": "magia", "Scepter Rise Percentage": "magia",
        "Book Rise Percentage": "magia", "Shield Defense (item)": "defesa", "Attack Speed Any": "velocidade"}
REQ = {"Total Strength Requirement Value": "forca", "Total Agility Requirement Value": "agilidade",
       "Total Energy Requirement Value": "energia", "Total Vitality Requirement Value": "vitalidade",
       "Total Leadership Requirement Value": "comando", "Level": "nivel_req"}
# familias na ordem do array "classes" do bmd: DW, DK, Elf, MG, DL, Summoner, RF; valor = 1a, 2a ou 3a classe
FAMILIA = {0: (0, 1), 2: (0, 2), 3: (0, 3), 4: (1, 1), 6: (1, 2), 7: (1, 3), 8: (2, 1), 10: (2, 2), 11: (2, 3),
           12: (3, 1), 13: (3, 1), 16: (4, 1), 17: (4, 1), 20: (5, 1), 22: (5, 2), 23: (5, 3), 24: (6, 1), 25: (6, 1)}

defs = {}
for g, n, larg, alt, nivel, dur, skill, did in psql('''select d."Group", d."Number", d."Width", d."Height", d."DropLevel",
    d."Durability", coalesce(s."Number", 0), d."Id" from config."ItemDefinition" d left join config."Skill" s on s."Id" = d."SkillId"
    where d."Group" <= 11'''):
    defs[did] = {"k": f"{g},{n}", "larg": int(larg), "alt": int(alt), "nivel": int(nivel), "durabilidade": int(dur),
                 "skill": int(skill)}
for did, nome, v in psql('''select b."ItemDefinitionId", a."Designation", b."BaseValue" from config."ItemBasePowerUpDefinition" b
    join config."AttributeDefinition" a on a."Id" = b."TargetAttributeId"'''):
    if did in defs and nome in BASE:
        # magia do bmd = o "rise" do banco x 2 (conferido nos 40 cajados, cetros e livros)
        defs[did][BASE[nome]] = round(float(v) * 2) if "Rise" in nome else int(float(v))
for did, nome, v in psql('''select r."ItemDefinitionId", a."Designation", r."MinimumValue" from config."AttributeRequirement" r
    join config."AttributeDefinition" a on a."Id" = r."AttributeId" where r."ItemDefinitionId" is not null'''):
    if did in defs and nome in REQ:
        defs[did][REQ[nome]] = int(v)
for did, num in psql('''select x."ItemDefinitionId", c."Number" from config."ItemDefinitionCharacterClass" x
    join config."CharacterClass" c on c."Id" = x."CharacterClassId"'''):
    if did in defs and int(num) in FAMILIA:
        f, est = FAMILIA[int(num)]
        cl = defs[did].setdefault("classes", [0] * 7)
        cl[f] = est if cl[f] == 0 else min(cl[f], est)

bmd = json.load(open(ARQ))
CAMPOS = list(BASE.values()) + list(REQ.values()) + ["larg", "alt", "nivel", "durabilidade", "skill", "classes"]


def ficha(d):
    g, n = map(int, d["k"].split(","))
    vizinhos = sorted((abs(int(k.split(",")[1]) - n), k) for k in bmd if int(k.split(",")[0]) == g and k != d["k"])
    f = dict(bmd[vizinhos[0][1]]) if vizinhos else {}
    for c in CAMPOS:
        f[c] = d.get(c, [0] * 7 if c == "classes" else 0)
    if g == 5:   # cajado: a durabilidade do bmd e a magica
        f["durabilidade_magica"], f["durabilidade"] = f["durabilidade"], 0
    return f


if "--conferir" in sys.argv:
    erra = collections.Counter(); total = 0
    for d in defs.values():
        if d["k"] in bmd:
            total += 1
            f = ficha(d)
            for c in CAMPOS:
                if f[c] != bmd[d["k"]].get(c) and not (c == "durabilidade" and d["k"].startswith("5,")):
                    erra[c] += 1
                    if erra[c] <= 3:
                        print(f"  {d['k']} {c}: banco {f[c]} bmd {bmd[d['k']].get(c)}")
    print("itens conferidos:", total, "campos que diferem:", dict(erra))
    sys.exit()

novos = {d["k"]: ficha(d) for d in defs.values() if d["k"] not in bmd}
bmd.update(novos)
json.dump(bmd, open(ARQ, "w"), ensure_ascii=False, separators=(",", ":"))
print("fichas novas:", len(novos), sorted(novos, key=lambda k: tuple(map(int, k.split(",")))))
