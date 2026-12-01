"""Spots no lugar dos do MuDream (11/11, pedido do Murilo: "consegue visualizar a localizacao dos spots do mudream e replicar?").
O Murilo tira print do Tab (minimapa) no MuDream; cada marca "XP" e um spot. O minimapa deles e desenhado deitado no
chao: tela = P0 + s * diag(1, k) * giro(th) * diag(1, -1) * (tile - T0), com T0 = onde o jogador esta (canto de cima
do print) e P0 = a seta dele na tela. Em Elveland (print de 11/11, 1587 x 934): th 42, k 0,6, s 2,75 (o contorno do
nosso mapa cai em cima do deles). Lost Tower (print 1618 x 957, o mapa inteiro, andares batendo com o nosso terreno):
th 45,25, s 2,41, k 0,66; e o mais confiavel, vale pros outros mapas (Devias: s 2,38 nos prints de 944 de altura). A
coordenada do canto pode vir atrasada: em Devias um dos 3 prints caiu 13 tiles fora, igual em todas as marcas
repetidas; corrija pelo desvio medio das marcas que aparecem em 2 prints. Quem converte as marcas em tiles e o caderno de 11/11; aqui entram os tiles prontos.
  python3 ferramentas/spots_mudream.py ver 51 ferramentas/spots_mudream/mapa51.json     -> mostra o plano
  python3 ferramentas/spots_mudream.py aplicar 51 ferramentas/spots_mudream/mapa51.json -> backup do mapa e troca
  python3 ferramentas/spots_mudream.py voltar 51                                         -> devolve o backup
Cada marca vira um spot 5 x 5 com 6 (o padrao dos spots6). O monstro de cada spot e o do nosso spot mais perto (a
faixa de nivel nao mistura); todo monstro que tinha spot fica com pelo menos 1 (o mais perto dele). Tile ruim
(parede, zona segura, sem chao) anda pro tile bom mais perto. Mexe so em SpawnTrigger 0 de monstro (ObjectKind 0)
do mapa; NPC, evento e chefe raro (< 4 no mapa) ficam. O servidor so le os nascimentos ao ligar: reinicie depois.
Os ids dos spots trocados saem do ferramentas/spots6/novos.json e plano.json (os novos entram la), pra o
spots6.py voltar seguir valendo."""
import csv, json, os, subprocess, sys, uuid
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spots6 import AQUI, psql, consulta, terreno, POR_SPOT, LADO, PASTA as PASTA6

PASTA = os.path.join(AQUI, "ferramentas", "spots_mudream")
os.makedirs(PASTA, exist_ok=True)


def atuais(mapa):
    return consulta(f'''select a."Id" id, a."GameMapId" mid, a."MonsterDefinitionId" did, d."Number" num,
        split_part(d."Designation", '||', 1) nome, a."X1" x1, a."Y1" y1, a."X2" x2, a."Y2" y2, a."Quantity" q,
        a."Direction" dir, a."MaximumHealthOverride" hp
        from config."MonsterSpawnArea" a join config."GameMapDefinition" m on m."Id" = a."GameMapId"
        join config."MonsterDefinition" d on d."Id" = a."MonsterDefinitionId"
        where m."Number" = {mapa} and a."SpawnTrigger" = 0 and d."ObjectKind" = 0''')


def plano(mapa, marcas):
    linhas = atuais(mapa)
    total = {}
    for l in linhas:
        total[l["num"]] = total.get(l["num"], 0) + l["q"]
    trocar = [l for l in linhas if total[l["num"]] >= 4]
    if not trocar:
        sys.exit("mapa sem spot de monstro")
    bom = terreno(mapa)
    livres5 = lambda x, y: sum(bom(x + dx, y + dy) for dx in range(-LADO, LADO + 1) for dy in range(-LADO, LADO + 1))
    bons = [(x, y) for x in range(256) for y in range(256) if bom(x, y) and livres5(x, y) >= 20]
    centro = lambda l: ((l["x1"] + l["x2"]) / 2, (l["y1"] + l["y2"]) / 2)
    d2 = lambda a, b: (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2
    lugares = []
    for x, y in marcas:
        t = (x, y) if (x, y) in set(bons) else min(bons, key=lambda b: d2(b, (x, y)))
        lugares.append({"marca": (x, y), "t": t, "andou": round(d2(t, (x, y)) ** 0.5, 1)})
    # monstro do spot nosso mais perto; depois quem ficou sem spot pega a marca mais perto dele (se ela nao for a
    # unica do monstro dono)
    # pedaco de chao ligado andando (andares do Lost Tower, ilhas): o monstro vem de um spot nosso do mesmo pedaco
    comp = {}
    for x, y in bons:
        if (x, y) in comp:
            continue
        comp[(x, y)] = (x, y)
        pilha = [(x, y)]
        while pilha:
            a, b = pilha.pop()
            for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                if 0 <= c < 256 and 0 <= d < 256 and bom(c, d) and (c, d) not in comp:
                    comp[(c, d)] = (x, y)
                    pilha.append((c, d))
    pedaco = lambda pt: comp.get(min(comp, key=lambda b: d2(b, pt))) if tuple(pt) not in comp else comp[tuple(pt)]
    ped_l = {l["id"]: pedaco((round(centro(l)[0]), round(centro(l)[1]))) for l in trocar}
    for p in lugares:
        mesmo = [l for l in trocar if ped_l[l["id"]] == comp.get(p["t"])]
        p["l"] = min(mesmo or trocar, key=lambda l: d2(centro(l), p["t"]))
    for num in sorted({l["num"] for l in trocar}):
        if any(p["l"]["num"] == num for p in lugares):
            continue
        dele = [l for l in trocar if l["num"] == num]
        cont = {}
        for p in lugares:
            cont[p["l"]["num"]] = cont.get(p["l"]["num"], 0) + 1
        cand = [p for p in lugares if cont[p["l"]["num"]] > 1]
        if not cand:
            print(f"sem marca sobrando pra {dele[0]['nome']}: fica sem spot")
            continue
        cand = [p for p in cand if comp.get(p["t"]) in {ped_l[l["id"]] for l in dele}] or cand
        p = min(cand, key=lambda p: min(d2(centro(l), p["t"]) for l in dele))
        p["l"] = min(dele, key=lambda l: d2(centro(l), p["t"]))
    return trocar, lugares


def mostrar(trocar, lugares):
    for p in sorted(lugares, key=lambda p: p["t"]):
        extra = f'  (marca {p["marca"][0]},{p["marca"][1]} andou {p["andou"]})' if p["andou"] else ""
        print(f'{p["l"]["nome"]:22} {p["t"][0]:4} {p["t"][1]:4}{extra}')
    antes = {}
    for l in trocar:
        antes[l["nome"]] = antes.get(l["nome"], 0) + 1
    depois = {}
    for p in lugares:
        depois[p["l"]["nome"]] = depois.get(p["l"]["nome"], 0) + 1
    print("spots por monstro (antes -> depois):", ", ".join(f"{n} {antes[n]} -> {depois.get(n, 0)}" for n in sorted(antes)))
    print(f"{len(trocar)} spots ({sum(l['q'] for l in trocar)} monstros) viram {len(lugares)} ({len(lugares) * POR_SPOT} monstros)")


def aplicar(mapa, trocar, lugares):
    bk = os.path.join(PASTA, f"backup_mapa{mapa}.csv")
    if os.path.exists(bk):
        sys.exit(f"ja aplicado no mapa {mapa} (tem {bk}): rode voltar antes")
    ids_velhos = [l["id"] for l in trocar]
    novos = []
    for p in lugares:
        l, t = p["l"], p["t"]
        novos.append({"id": str(uuid.uuid4()), "mapa": mapa, "mid": l["mid"], "did": l["did"], "nome": l["nome"], "num": l["num"],
                      "x1": max(t[0] - LADO, 0), "y1": max(t[1] - LADO, 0), "x2": min(t[0] + LADO, 255), "y2": min(t[1] + LADO, 255),
                      "dir": l["dir"], "hp": l["hp"]})
    sql = os.path.join(PASTA, "aplicar.sql")
    lista = ",".join("'%s'" % i for i in ids_velhos)
    with open(sql, "w") as f:
        f.write('\\copy (select * from config."MonsterSpawnArea" where "Id" in (%s)) to \'%s\' with csv header\n' % (lista, bk))
        f.write('begin;\ndelete from config."MonsterSpawnArea" where "Id" in (%s);\n' % lista)
        for s in novos:
            hp = "null" if s["hp"] is None else s["hp"]
            f.write(f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber","MaximumHealthOverride") values ('{s["id"]}','{s["did"]}','{s["mid"]}',{s["x1"]},{s["y1"]},{s["x2"]},{s["y2"]},{s["dir"]},{POR_SPOT},0,0,{hp});\n''')
        f.write("commit;\n")
    r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-v", "ON_ERROR_STOP=1", "-q",
                        "-f", sql], env={**os.environ, "PGPASSWORD": "local"}, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if r.returncode:
        if os.path.exists(bk):
            os.remove(bk)
        sys.exit(r.stderr)
    json.dump([s["id"] for s in novos], open(os.path.join(PASTA, f"novos_mapa{mapa}.json"), "w"))
    _trocar_no_spots6(ids_velhos, novos)
    print("aplicado; backup em", bk)


def _trocar_no_spots6(saem, entram):
    """Os spots do spots6 que sairam dao lugar aos novos no novos.json/plano.json dele."""
    fn, fp = os.path.join(PASTA6, "novos.json"), os.path.join(PASTA6, "plano.json")
    if not os.path.exists(fn):
        return
    ids, pl = json.load(open(fn)), json.load(open(fp))
    resto = [(i, s) for i, s in zip(ids, pl) if i not in set(saem)]
    resto += [(s["id"], {k: v for k, v in s.items() if k != "id"}) for s in entram]
    json.dump([i for i, _ in resto], open(fn, "w"))
    json.dump([s for _, s in resto], open(fp, "w"), ensure_ascii=False, indent=0)


def voltar(mapa):
    bk = os.path.join(PASTA, f"backup_mapa{mapa}.csv")
    fn = os.path.join(PASTA, f"novos_mapa{mapa}.json")
    if not os.path.exists(bk):
        sys.exit("sem backup desse mapa")
    ids = json.load(open(fn))
    sql = os.path.join(PASTA, "voltar.sql")
    with open(sql, "w") as f:
        f.write('begin;\ndelete from config."MonsterSpawnArea" where "Id" in (%s);\n' % ",".join("'%s'" % i for i in ids))
        f.write('\\copy config."MonsterSpawnArea" from \'%s\' with csv header\ncommit;\n' % bk)
    r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-v", "ON_ERROR_STOP=1", "-q",
                        "-f", sql], env={**os.environ, "PGPASSWORD": "local"}, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if r.returncode:
        sys.exit(r.stderr)
    voltaram = list(csv.DictReader(open(bk)))
    _trocar_no_spots6(ids, [{"id": l["Id"], "mapa": mapa, "mid": l["GameMapId"], "did": l["MonsterDefinitionId"],
                             "x1": int(l["X1"]), "y1": int(l["Y1"]), "x2": int(l["X2"]), "y2": int(l["Y2"])} for l in voltaram])
    os.rename(bk, bk + ".voltado")
    os.remove(fn)
    print(f"mapa {mapa}: {len(voltaram)} spots de antes de volta")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    modo, mapa = sys.argv[1], int(sys.argv[2])
    if modo == "voltar":
        voltar(mapa)
        sys.exit(0)
    marcas = [tuple(m) for m in json.load(open(sys.argv[3]))]
    trocar, lugares = plano(mapa, marcas)
    mostrar(trocar, lugares)
    if modo == "aplicar":
        aplicar(mapa, trocar, lugares)
