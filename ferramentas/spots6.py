"""Spots de 6 (08/11, pedido do Murilo: "faca um circulo mostrando os spots, cada spot com 6 mobs").
Nos mapas de caca, os nascimentos automaticos de cada monstro (config.MonsterSpawnArea, SpawnTrigger 0) viram
spots de 6: n = arredonda(total / 6) centros por k-means com peso, em cima dos pontos de nascimento de hoje (area
grande entra tile a tile, so chao andavel fora da zona segura, pelo EncTerrain.att no alfa de dados/mundoN/mapa.png),
cada centro preso num tile bom a pelo menos 5 tiles dos outros spots, e o spot e o quadrado 5 x 5 em volta dele
com Quantity 6. Monstro com menos de 4 no mapa (chefe, raro) fica como esta.
  python3 ferramentas/spots6.py ver       -> so conta e grava ferramentas/spots6/plano.json
  python3 ferramentas/spots6.py aplicar   -> backup das linhas em ferramentas/spots6/backup.csv e troca no banco
  python3 ferramentas/spots6.py voltar    -> apaga os spots novos e devolve o backup
  python3 ferramentas/spots6.py afastar 33 [ver] -> refaz os spots de um mapa ja aplicado com 2 telas entre um e outro
O servidor so le os nascimentos ao ligar: depois de aplicar ou voltar, precisa reiniciar.
Afastar (08/11, pedido do Murilo: "alguns spots ficaram muito proximos, garanta pelo menos duas telas de distancia"):
uma tela com a camera do jogo (26 m, 54 graus, abertura 35, 16:9, giro 45) cobre 29 x 21 tiles do chao; dois spots
ficam a pelo menos 2 telas no eixo da tela (|u| >= 58 ou |v| >= 42, u e v sao x e y girados 45 graus). Os spots
entram em rodadas (um de cada monstro por vez, no tile mais perto do centro dele que respeita a distancia) ate
acabar o lugar ou a cota de cada monstro."""
import json, os, random, subprocess, sys, uuid
from PIL import Image

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA = os.path.join(AQUI, "ferramentas", "spots6")
MAPAS = [0, 1, 2, 3, 4, 7, 8, 10, 33, 37, 38, 51, 56, 57, 63, 80, 81]   # mapas de caca (sem evento nem Kalima)
POR_SPOT, LADO, LONGE = 6, 2, 5
TELA_U, TELA_V, TELAS = 29.1, 21.4, 2
PERTO_DELE = 15
TELA_LORENCIA = (22.4, 17.7)   # Lorencia fica sem o VisualDream: camera a 20 m e 50 graus
os.makedirs(PASTA, exist_ok=True)


def psql(sql, entrada=None):
    r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-c", sql], env={**os.environ, "PGPASSWORD": "local"},
                       capture_output=True, text=True, input=entrada if entrada is not None else "")
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout


def consulta(sql):
    return json.loads(psql(f"select coalesce(json_agg(t), '[]') from ({sql}) t"))


ONDE = f'''a."SpawnTrigger" = 0 and d."ObjectKind" = 0 and m."Number" in ({",".join(map(str, MAPAS))})'''
FROM = '''config."MonsterSpawnArea" a join config."GameMapDefinition" m on m."Id" = a."GameMapId"
    join config."MonsterDefinition" d on d."Id" = a."MonsterDefinitionId"'''


def terreno(mapa):
    im = Image.open(os.path.join(AQUI, "godot", "dados", f"mundo{mapa + 1}", "mapa.png")).getchannel("A")
    att = im.load()
    return lambda x, y: 0 <= x < 256 and 0 <= y < 256 and (att[x, y] & 13) == 0   # 1 segura, 4 parede, 8 sem chao


def plano():
    linhas = consulta(f'''select a."Id" id, m."Number" mapa, a."GameMapId" mid, a."MonsterDefinitionId" did, d."Number" num,
        split_part(d."Designation", '||', 1) nome, a."X1" x1, a."Y1" y1, a."X2" x2, a."Y2" y2, a."Quantity" q,
        a."Direction" dir, a."MaximumHealthOverride" hp from {FROM} where {ONDE}''')
    grupos = {}
    for l in linhas:
        grupos.setdefault((l["mapa"], l["num"]), []).append(l)
    rnd = random.Random(8)
    novos, trocadas, antes, depois = [], [], 0, 0
    por_mapa = {}
    for (mapa, num), ls in sorted(grupos.items(), key=lambda g: (g[0][0], -sum(l["q"] for l in g[1]))):
        total = sum(l["q"] for l in ls)
        if total < 4:
            continue
        bom = terreno(mapa)
        pts = []   # (x, y, peso)
        for l in ls:
            x1, x2 = sorted((l["x1"], l["x2"]))
            y1, y2 = sorted((l["y1"], l["y2"]))
            tiles = [(x, y) for x in range(x1, x2 + 1) for y in range(y1, y2 + 1) if bom(x, y)]
            if not tiles:
                tiles = [((x1 + x2) // 2, (y1 + y2) // 2)]
            for x, y in tiles:
                pts.append((x, y, l["q"] / len(tiles)))
        n = max(1, round(total / POR_SPOT))
        # k-means com peso, comecando em pontos sorteados pelo peso
        cent = [(p[0], p[1]) for p in rnd.choices(pts, weights=[p[2] for p in pts], k=n)]
        for _ in range(25):
            soma = [[0.0, 0.0, 0.0] for _ in cent]
            for x, y, w in pts:
                i = min(range(n), key=lambda i: (cent[i][0] - x) ** 2 + (cent[i][1] - y) ** 2)
                soma[i][0] += x * w; soma[i][1] += y * w; soma[i][2] += w
            cent = [(s[0] / s[2], s[1] / s[2]) if s[2] else cent[i] for i, s in enumerate(soma)]
        ocupados = por_mapa.setdefault(mapa, [])
        cand = sorted({(p[0], p[1]) for p in pts})
        for cx, cy in cent:
            def nota(t):
                livres = sum(bom(t[0] + dx, t[1] + dy) for dx in range(-LADO, LADO + 1) for dy in range(-LADO, LADO + 1))
                perto = any((t[0] - o[0]) ** 2 + (t[1] - o[1]) ** 2 < LONGE ** 2 for o in ocupados)
                return (perto, livres < 12, (t[0] - cx) ** 2 + (t[1] - cy) ** 2)
            t = min(cand, key=nota)
            ocupados.append(t)
            novos.append({"mapa": mapa, "mid": ls[0]["mid"], "did": ls[0]["did"], "nome": ls[0]["nome"], "num": num,
                          "x1": max(t[0] - LADO, 0), "y1": max(t[1] - LADO, 0), "x2": min(t[0] + LADO, 255),
                          "y2": min(t[1] + LADO, 255), "dir": ls[0]["dir"], "hp": ls[0]["hp"]})
        trocadas += [l["id"] for l in ls]
        antes += total
        depois += n * POR_SPOT
    return novos, trocadas, antes, depois


def longe_tela(a, b, tela=(TELA_U, TELA_V)):
    dx, dy = a[0] - b[0], a[1] - b[1]
    return max(abs(dx + dy) / 1.4142 / tela[0], abs(dy - dx) / 1.4142 / tela[1]) >= TELAS


def afastar(mapa):
    """Spots do mapa a partir dos nascimentos de antes (backup.csv), com TELAS telas entre eles."""
    import csv
    defs = {d["id"]: d for d in consulta('''select "Id" id, "Number" num, split_part("Designation", '||', 1) nome, "ObjectKind" k from config."MonsterDefinition"''')}
    mid = consulta(f'select "Id" id from config."GameMapDefinition" where "Number" = {mapa}')[0]["id"]
    grupos = {}
    for l in csv.DictReader(open(os.path.join(PASTA, "backup.csv"))):
        d = defs[l["MonsterDefinitionId"]]
        if l["GameMapId"] == mid and l["SpawnTrigger"] == "0" and d["k"] == 0:
            grupos.setdefault(d["num"], []).append(l)
    bom = terreno(mapa)
    cand_tudo = [(x, y) for x in range(256) for y in range(256) if bom(x, y)
                 and sum(bom(x + dx, y + dy) for dx in range(-LADO, LADO + 1) for dy in range(-LADO, LADO + 1)) >= 20]
    fila = []   # (num, centro, cota, pontos de antes)
    for num, ls in grupos.items():
        q = sum(int(l["Quantity"]) for l in ls)
        if q < 4:
            continue
        pts = set()
        for l in ls:
            x1, x2 = sorted((int(l["X1"]), int(l["X2"])))
            y1, y2 = sorted((int(l["Y1"]), int(l["Y2"])))
            pts |= {(x, y) for x in range(x1, x2 + 1) for y in range(y1, y2 + 1) if bom(x, y)}
        cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
        fila.append({"num": num, "l": ls[0], "pts": pts, "c": (cx, cy), "cota": max(1, round(q / POR_SPOT)), "q": q})
    fila.sort(key=lambda g: -g["q"])
    roda = [(dx, dy) for dx in range(-PERTO_DELE, PERTO_DELE + 1) for dy in range(-PERTO_DELE, PERTO_DELE + 1)
            if dx * dx + dy * dy <= PERTO_DELE ** 2]
    for g in fila:
        zona = {(p[0] + dx, p[1] + dy) for p in g["pts"] for dx, dy in roda}
        g["perto"] = [t for t in cand_tudo if t in zona]
    tela = TELA_LORENCIA if mapa == 0 else (TELA_U, TELA_V)
    postos, novos = [], []
    rodada = 0
    while True:
        pos = len(novos)
        # 1a rodada pelo monstro de menos area (o mais apertado escolhe antes), pra todo monstro ter pelo menos 1 spot
        for g in (sorted(fila, key=lambda g: len(g["pts"])) if rodada == 0 else fila):
            if g["cota"] == 0:
                continue
            # so perto de onde ele nascia (a ate PERTO_DELE tiles), pra zona de nivel nao misturar
            livres = [t for t in g["perto"] if all(longe_tela(t, o, tela) for o in postos)]
            if not livres:
                g["cota"] = 0
                continue
            # perto dos nascimentos de antes desse monstro (e longe dos outros spots dele, pra espalhar)
            def nota(t):
                d = min((t[0] - p[0]) ** 2 + (t[1] - p[1]) ** 2 for p in g["pts"]) if g["pts"] else 0
                return (d, (t[0] - g["c"][0]) ** 2 + (t[1] - g["c"][1]) ** 2)
            t = min(livres, key=nota)
            postos.append(t)
            g["cota"] -= 1
            l = g["l"]
            novos.append({"mapa": mapa, "mid": mid, "did": l["MonsterDefinitionId"], "nome": defs[l["MonsterDefinitionId"]]["nome"],
                          "num": g["num"], "x1": max(t[0] - LADO, 0), "y1": max(t[1] - LADO, 0), "x2": min(t[0] + LADO, 255),
                          "y2": min(t[1] + LADO, 255), "dir": int(l["Direction"]),
                          "hp": int(l["MaximumHealthOverride"]) if l["MaximumHealthOverride"] else None})
        rodada += 1
        if len(novos) == pos:
            break
    # monstro sem lugar (mapa estreito, ex. Icarus) divide o spot mais perto dos nascimentos dele: 3 + 3
    for g in fila:
        if any(n["num"] == g["num"] for n in novos):
            continue
        livres = [n for n in novos if n.get("q", POR_SPOT) == POR_SPOT]
        n = min(livres, key=lambda n: min((n["x1"] + LADO - p[0]) ** 2 + (n["y1"] + LADO - p[1]) ** 2 for p in g["pts"]))
        n["q"] = POR_SPOT // 2
        l = g["l"]
        novos.append({**n, "did": l["MonsterDefinitionId"], "nome": defs[l["MonsterDefinitionId"]]["nome"], "num": g["num"],
                      "dir": int(l["Direction"]), "q": POR_SPOT - POR_SPOT // 2,
                      "hp": int(l["MaximumHealthOverride"]) if l["MaximumHealthOverride"] else None})
        print(f'{novos[-1]["nome"]} divide o spot de {n["nome"]} (3 + 3)')
    return novos


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "ver"
    if modo == "voltar":
        if not os.path.exists(os.path.join(PASTA, "backup.csv")):
            sys.exit("sem backup")
        ids = json.load(open(os.path.join(PASTA, "novos.json")))
        # \copy so roda de arquivo (-f), nao no -c
        sql = os.path.join(PASTA, "voltar.sql")
        with open(sql, "w") as f:
            f.write('begin;\ndelete from config."MonsterSpawnArea" where "Id" in (%s);\n' % ",".join("'%s'" % i for i in ids))
            f.write('\\copy config."MonsterSpawnArea" from \'%s\' with csv header\ncommit;\n' % os.path.join(PASTA, "backup.csv"))
        r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-v", "ON_ERROR_STOP=1",
                            "-f", sql], env={**os.environ, "PGPASSWORD": "local"}, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        print(r.stdout, r.stderr)
        sys.exit(r.returncode)
    if modo == "afastar":
        mapa = int(sys.argv[2])
        novos = afastar(mapa)
        plano_todo = json.load(open(os.path.join(PASTA, "plano.json")))
        ids = json.load(open(os.path.join(PASTA, "novos.json")))
        velhos = [i for i, s in zip(ids, plano_todo) if s["mapa"] == mapa]
        for s in novos:
            print(f'{s["nome"]:24} {(s["x1"] + s["x2"]) // 2:4} {(s["y1"] + s["y2"]) // 2:4} {s.get("q", POR_SPOT)}')
        lugares = len({(s["x1"], s["y1"]) for s in novos})
        print(f"mapa {mapa}: {len(velhos)} spots viram {lugares}, a {TELAS} telas um do outro, {sum(s.get('q', POR_SPOT) for s in novos)} monstros")
        if len(sys.argv) > 3:
            sys.exit(0)
        ins = []
        for s in novos:
            s["id"] = str(uuid.uuid4())
            hp = "null" if s["hp"] is None else s["hp"]
            ins.append(f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber","MaximumHealthOverride") values ('{s["id"]}','{s["did"]}','{s["mid"]}',{s["x1"]},{s["y1"]},{s["x2"]},{s["y2"]},{s["dir"]},{s.get("q", POR_SPOT)},0,0,{hp});''')
        psql('begin; delete from config."MonsterSpawnArea" where "Id" in (%s); %s commit;'
             % (",".join("'%s'" % i for i in velhos), " ".join(ins)))
        resto = [(i, s) for i, s in zip(ids, plano_todo) if s["mapa"] != mapa]
        resto += [(s.pop("id"), s) for s in novos]
        json.dump([i for i, _ in resto], open(os.path.join(PASTA, "novos.json"), "w"))
        json.dump([s for _, s in resto], open(os.path.join(PASTA, "plano.json"), "w"), ensure_ascii=False, indent=0)
        sys.exit(0)
    novos, trocadas, antes, depois = plano()
    json.dump(novos, open(os.path.join(PASTA, "plano.json"), "w"), ensure_ascii=False, indent=0)
    print(f"{len(trocadas)} linhas de nascimento viram {len(novos)} spots de {POR_SPOT}: {antes} monstros antes, {depois} depois")
    if modo != "aplicar":
        sys.exit(0)
    if os.path.exists(os.path.join(PASTA, "backup.csv")):
        sys.exit("ja aplicado (tem backup.csv): rode voltar antes")
    lista = ",".join("'%s'" % i for i in trocadas)
    sql = os.path.join(PASTA, "aplicar.sql")
    ids = []
    with open(sql, "w") as f:
        f.write('\\copy (select * from config."MonsterSpawnArea" where "Id" in (%s)) to \'%s\' with csv header\n' % (lista, os.path.join(PASTA, "backup.csv")))
        f.write('begin;\ndelete from config."MonsterSpawnArea" where "Id" in (%s);\n' % lista)
        for s in novos:
            i = str(uuid.uuid4())
            ids.append(i)
            hp = "null" if s["hp"] is None else s["hp"]
            f.write(f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber","MaximumHealthOverride") values ('{i}','{s["did"]}','{s["mid"]}',{s["x1"]},{s["y1"]},{s["x2"]},{s["y2"]},{s["dir"]},{POR_SPOT},0,0,{hp});\n''')
        f.write("commit;\n")
    r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-v", "ON_ERROR_STOP=1", "-q",
                        "-f", sql], env={**os.environ, "PGPASSWORD": "local"}, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if r.returncode:
        os.remove(os.path.join(PASTA, "backup.csv")) if os.path.exists(os.path.join(PASTA, "backup.csv")) else None
        sys.exit(r.stderr)
    json.dump(ids, open(os.path.join(PASTA, "novos.json"), "w"))
    print("aplicado; backup em", os.path.join(PASTA, "backup.csv"))
