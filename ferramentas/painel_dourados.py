#!/usr/bin/env python3
"""Painel dos dourados (08/11, o Murilo: "todos os dourados e onde cada um esta nascendo, com sua quantidade e drops
permitidos de cada um, em cada um deles um campo pra eu informar as box [...], os mapas [...] e a quantidade de mobs, e uma
tag se eles serao goldens normais ou bosses"). A pagina mora num Artifact (db: dourados/<numero> e o que ele salva,
no_ar/<numero> o que esta no servidor); este script le e grava o lado do servidor.

Cada dourado:
  {"numero": 43, "caixas": ["kundun1", "weapon1"], "mapas": [0, 3, 51], "quantidade": 20, "boss": false}
  caixas: kundun1..kundun5 (Box of Kundun +N), weapon1..weapon5 (Box of Weapon +N), necklace (Box of Necklace).
  O monstro solta UMA das caixas marcadas, sorteada por igual (DefaultDropGenerator, PrefixoCaixaDourado).
  mapas: a invasao sorteia um deles por rodada, sem repetir mapa entre os tipos (openmu-invasao-dourada.patch).
  boss: barra de 10 vidas e disputa de dano como a Sephora, o top 1 leva o drop (bosses.json, openmu-painel-dourados.patch).

Uso: python3 ferramentas/painel_dourados.py estado            JSON do que esta no servidor (vai pro no_ar)
     python3 ferramentas/painel_dourados.py aplicar <arq>     grava o que veio do painel e reinicia o OpenMU
"""
import json
import os
import re
import subprocess
import sys
import time

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOCK = os.path.join(RAIZ, "sock")
BOSSES = os.path.join(RAIZ, "openmu", "src", "Startup", "bin", "Release", "bosses.json")
P = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
PLUGIN = "06d18a9e-2919-4c17-9dbc-6e4f7756495c"
PREFIXO = "Caixa do dourado: "
DOURADOS = {43: "Golden Budge Dragon", 78: "Golden Goblin", 54: "Golden Soldier", 53: "Golden Titan", 81: "Golden Vepar",
            80: "Golden Lizard King", 83: "Golden Wheel", 82: "Golden Tantallos", 79: "Golden Derkon"}
# mapas de caca que o cliente desenha (numero do servidor)
MAPAS = [0, 3, 51, 2, 1, 4, 7, 8, 33, 37, 80, 81, 10, 34, 38, 57, 56, 63]
ITENS = {"kundun": "00000080-000e-000b-0000-000000000000", "weapon": "00000080-000e-009a-0000-000000000154",
         "necklace": "00000080-000e-009b-0000-000000000155"}
NOME_MAPA = {37: "Kanturu", 38: "Kanturu Relics", 57: "La Cleon", 51: "Elbeland", 34: "Crywolf", 56: "Swamp of Calmness"}
NOMES_CAIXA = {"kundun": "Box of Kundun", "weapon": "Box of Weapon", "necklace": "Box of Necklace"}


def caixas_validas():
    return [f"{t}{n}" for t in ("kundun", "weapon") for n in range(1, 6)] + ["necklace"]


def grupo_id(caixa):
    """Um grupo fixo por caixa (o dourado aponta pros que ele solta)."""
    if caixa == "necklace":
        return "00000202-009b-0000-0000-000000000155"
    return f"00000202-{'000b' if caixa.startswith('kundun') else '009a'}-000{caixa[-1]}-0000-000000000001"


def psql(sql):
    r = subprocess.run([os.path.join(P, "bin", "psql"), "-h", SOCK, "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], capture_output=True, text=True, stdin=subprocess.DEVNULL,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(P, "lib"), "PGPASSWORD": "local"})
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout.strip()


def config():
    return json.loads(psql(f'''select "CustomConfiguration" from config."PlugInConfiguration" where "TypeId" = '{PLUGIN}' '''))


def nomes_mapas():
    return {int(n): nome for n, nome in (l.split("|", 1) for l in psql(
        '''select distinct on ("Number") "Number", split_part("Name", '|', 1) from config."GameMapDefinition" order by "Number"''').splitlines())}


def ultima_invasao():
    """Onde cada dourado nasceu na ultima invasao desde que o OpenMU ligou (os 3 servidores de jogo juntos)."""
    try:
        linhas = [l for l in open(os.path.join(RAIZ, "openmu.log"), errors="replace") if "Invasao:" in l and "GoldenInvasion" in l]
    except OSError:
        return "", {}
    if not linhas:
        return "", {}
    minuto = linhas[-1][:16]
    vistos = {}
    for l in linhas:
        if l.startswith(minuto):
            m = re.search(r'Invasao: \d+ x "([^"]+)" em "([^"]+)"', l)
            if m:
                vistos.setdefault(m.group(1), [])
                if m.group(2) not in vistos[m.group(1)]:
                    vistos[m.group(1)].append(m.group(2))
    return minuto, vistos


def estado():
    mobs = {m["MonsterId"]: m for m in config()["Mobs"]["$values"]}
    bosses = set(json.load(open(BOSSES))) if os.path.exists(BOSSES) else set()
    quando, vistos = ultima_invasao()
    nomes = nomes_mapas()
    saida = []
    for numero, nome in DOURADOS.items():
        m = mobs.get(numero, {})
        caixas = []
        for linha in psql(f'''select g."Id" || '|' || split_part(g."Description", '|', 1) from config."MonsterDefinitionDropItemGroup" y
                join config."DropItemGroup" g on g."Id" = y."DropItemGroupId" join config."MonsterDefinition" d on d."Id" = y."MonsterDefinitionId"
                where d."Number" = {numero}''').splitlines():
            gid, desc = linha.split("|", 1)
            achou = [c for c in caixas_validas() if grupo_id(c) == gid]
            caixas += achou or [desc]   # grupo antigo (de antes do painel): vai o nome dele
        saida.append({"numero": numero, "nome": nome, "caixas": caixas, "mapas": m.get("MapIds", {}).get("$values", []),
                      "quantidade": m.get("Count", 0), "boss": numero in bosses,
                      "ultima": vistos.get(nome, []), "ultima_quando": quando})
    vida = dict(l.split("|") for l in psql(f'''select m."Number" || '|' || s."Value" from config."MonsterDefinition" m
        join config."MonsterAttribute" s on s."MonsterDefinitionId" = m."Id" join config."AttributeDefinition" a on a."Id" = s."AttributeDefinitionId"
        where a."Designation" = 'Maximum Health' and m."Number" in ({",".join(map(str, DOURADOS))})''').splitlines())
    for d in saida:
        d["vida"] = int(float(vida.get(str(d["numero"]), 0)))
    return {"dourados": saida, "mapas": [{"numero": n, "nome": NOME_MAPA.get(n, nomes.get(n, str(n)))} for n in MAPAS]}


def validar(lista):
    erros = []
    for d in lista:
        n = d.get("numero")
        if n not in DOURADOS:
            erros.append(f"monstro {n} nao e dourado")
            continue
        if not d.get("caixas") or any(c not in caixas_validas() for c in d["caixas"]):
            erros.append(f"{DOURADOS[n]}: caixas {d.get('caixas')}")
        if not d.get("mapas") or any(m not in MAPAS for m in d["mapas"]):
            erros.append(f"{DOURADOS[n]}: mapas {d.get('mapas')}")
        if not isinstance(d.get("quantidade"), int) or not 1 <= d["quantidade"] <= 254:
            erros.append(f"{DOURADOS[n]}: quantidade {d.get('quantidade')}")
    if erros:
        sys.exit("recusado: " + "; ".join(erros))


def aplicar(arquivo):
    lista = json.load(open(arquivo))
    lista = lista.get("dourados", lista) if isinstance(lista, dict) else lista
    validar(lista)
    base = psql(f'''select "GameConfigurationId" || '|' || "ItemType" from config."DropItemGroup"
        where "Id" in (select "DropItemGroupId" from config."DropItemGroupItemDefinition" where "ItemDefinitionId" = '{ITENS["kundun"]}') limit 1''')
    conf, tipo = base.split("|")
    sql = ["begin;"]
    for c in caixas_validas():
        t = re.sub(r"\d", "", c)
        nivel = "null" if t == "necklace" else 7 + int(c[-1])
        nome = PREFIXO + NOMES_CAIXA[t] + ("" if t == "necklace" else f" +{c[-1]}")
        sql += [f'''insert into config."DropItemGroup" ("Id", "GameConfigurationId", "Description", "Chance", "ItemLevel", "ItemType")
                    values ('{grupo_id(c)}', '{conf}', '{nome}', 1, {nivel}, {tipo}) on conflict ("Id") do nothing;''',
                f'''insert into config."DropItemGroupItemDefinition" values ('{grupo_id(c)}', '{ITENS[t]}') on conflict do nothing;''']
    numeros = ",".join(str(d["numero"]) for d in lista)
    sql.append(f'''delete from config."MonsterDefinitionDropItemGroup" where "MonsterDefinitionId" in
        (select "Id" from config."MonsterDefinition" where "Number" in ({numeros}));''')
    for d in lista:
        for c in d["caixas"]:
            sql.append(f'''insert into config."MonsterDefinitionDropItemGroup" select "Id", '{grupo_id(c)}' from config."MonsterDefinition" where "Number" = {d["numero"]};''')
    cfg = config()
    antigos = {m["MonsterId"]: m for m in cfg["Mobs"]["$values"]}
    cfg["Mobs"]["$values"] = [{**antigos.get(d["numero"], {"$id": "", "MapStrategy": 0, "IsSpawnOnAllMaps": False, "X": None, "Y": None}),
                               "MonsterId": d["numero"], "Count": d["quantidade"], "MapIds": {"$id": "", "$values": d["mapas"]},
                               "AnnounceDeath": d["numero"] == 79 or bool(d.get("boss"))} for d in lista]
    texto = json.dumps(cfg, ensure_ascii=False, indent=2).replace("'", "''")
    sql += [f'''update config."PlugInConfiguration" set "CustomConfiguration" = '{texto}' where "TypeId" = '{PLUGIN}';''', "commit;"]
    psql("\n".join(sql))
    json.dump(sorted(d["numero"] for d in lista if d.get("boss")), open(BOSSES, "w"))
    reiniciar()
    print(json.dumps(estado(), ensure_ascii=False, indent=1))


def reiniciar():
    """O vigia religa o OpenMU uns 10 s depois que ele cai; SIGTERM demora, entao vai o -9."""
    padrao = "dotnet [M]Unique.OpenMU.Startup.dll"
    antes = subprocess.run(["pgrep", "-u", os.environ["USER"], "-f", padrao], capture_output=True, text=True).stdout.split()
    subprocess.run(["pkill", "-9", "-u", os.environ["USER"], "-f", padrao])
    for _ in range(60):
        time.sleep(3)
        agora = subprocess.run(["pgrep", "-u", os.environ["USER"], "-f", padrao], capture_output=True, text=True).stdout.split()
        if agora and agora != antes:
            time.sleep(25)
            print("OpenMU religado, pid", agora[0], file=sys.stderr)
            return
    sys.exit("o OpenMU nao voltou em 3 minutos: ./servidor.sh ligar-teste")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "aplicar":
        aplicar(sys.argv[2])
    else:
        print(json.dumps(estado(), ensure_ascii=False, indent=1))
