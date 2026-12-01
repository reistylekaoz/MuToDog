"""Deep Dungeon no lugar do Dungeon (11/11, pedido do Murilo: "inativa a dungeon 1, 2 e 3 do meu client atual, e coloca
deep dungeon no lugar, fazendo assim um mapa so, os mobs permanecem os do nosso").
O mapa vem do cliente oficial S20 da Webzen (s20/Data, World121: o maior dos 5 Deep Dungeon, 35 mil tiles andaveis,
entrada no meio). O cliente Godot le godot/dados/mundo2 (troque antes: veja PASSOS no fim). Aqui muda o servidor, no
mapa 1 do OpenMU:
  - paredes: config.GameMapDefinition.TerrainData = 00 ff ff + o byte de atributo de cada tile (o canal alfa do
    mapa.png do conversor e igual byte a byte ao TerrainData; o bit 2, "personagem", sai)
  - nome do mapa e do warp 8: "Deep Dungeon"; os warps 9 e 10 (Dungeon2 e Dungeon3) saem
  - os 7 portais de dentro do Dungeon (EnterGate do mapa 1: andares e saida pra Lorencia) saem; a chegada (ExitGate do
    warp 8 e do portal de Lorencia) vai pra zona segura do meio
  - spots: as armadilhas saem; os 12 monstros do Dungeon voltam em spots 5 x 5 de 6, por nivel: o mais fraco perto
    da entrada, a Gorgon no fundo (distancia andando a partir da zona segura)
  python3 ferramentas/deep_dungeon.py ver       -> mostra o plano dos spots
  python3 ferramentas/deep_dungeon.py aplicar   -> backup (ferramentas/deep_dungeon/antes.json) e troca
  python3 ferramentas/deep_dungeon.py npcs      -> o bau (Baz, 240) no meio e uma Elf Soldier (257) em cada uma das 5 saidas
                                                da zona segura (pedido de 11/11; o voltar tira junto)
  python3 ferramentas/deep_dungeon.py voltar    -> devolve o Dungeon de antes (e volte o godot/dados/mundo2 tambem)
O servidor so le tudo isso ao ligar: reinicie depois."""
import json, os, subprocess, sys, uuid
from collections import deque
from PIL import Image

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA = os.path.join(AQUI, "ferramentas", "deep_dungeon")
ANTES = os.path.join(PASTA, "antes.json")
MAPA_PNG = os.path.join(AQUI, "godot", "dados", "mundo2", "mapa.png")
NOME = "Deep Dungeon"
MAPA_ID = "00000300-0001-0000-0000-000000000000"
WARP_FICA, WARPS_SAEM = 8, (9, 10)
POR_SPOT, LADO = 6, 2
LONGE_SPOT = 13          # tiles entre centros de spot
LONGE_ENTRADA = 10       # nenhum spot a menos disso da zona segura
# spots por monstro (numero do monstro no OpenMU): o Dungeon tinha 17 (1 ou 2 de cada); o Deep Dungeon e 1,3x maior
SPOTS = {12: 2, 14: 3, 15: 2, 16: 3, 13: 2, 11: 3, 17: 3, 5: 2, 8: 2, 10: 2, 9: 2, 18: 1}
os.makedirs(PASTA, exist_ok=True)


def psql(sql):
    # pela entrada: o terreno sozinho passa de 128 KB (limite de um argumento)
    r = subprocess.run(["psql", "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu", "-At",
                        "-v", "ON_ERROR_STOP=1", "-f", "-"], env={**os.environ, "PGPASSWORD": "local"},
                       capture_output=True, text=True, input=sql)
    if r.returncode:
        sys.exit(r.stderr)
    return r.stdout


def consulta(sql):
    return json.loads(psql(f"select coalesce(json_agg(t), '[]') from ({sql}) t"))


def atributos():
    im = Image.open(MAPA_PNG).getchannel("A")
    if im.size != (256, 256):
        sys.exit("mapa.png sem 256 x 256")
    return list(im.getdata())          # [y * 256 + x], o mesmo jeito do TerrainData


def plano():
    att = atributos()
    a = lambda x, y: att[y * 256 + x]
    bom = lambda x, y: 0 <= x < 256 and 0 <= y < 256 and (a(x, y) & 13) == 0
    segura = [(x, y) for x in range(256) for y in range(256) if (a(x, y) & 1) and not (a(x, y) & 12)]
    if not segura:
        sys.exit("o mapa.png do mundo2 nao tem zona segura: e o Deep Dungeon?")
    # distancia andando desde a zona segura
    dist = {p: 0 for p in segura}
    fila = deque(segura)
    while fila:
        x, y = fila.popleft()
        for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if p not in dist and 0 <= p[0] < 256 and 0 <= p[1] < 256 and not (a(*p) & 12):
                dist[p] = dist[(x, y)] + 1
                fila.append(p)
    livres = lambda x, y: sum(bom(x + i, y + j) for i in range(-LADO, LADO + 1) for j in range(-LADO, LADO + 1))
    cand = sorted((d, p) for p, d in dist.items() if d >= LONGE_ENTRADA and bom(*p) and livres(*p) >= 22)
    monstros = consulta(f'''select d."Id" did, d."Number" num, split_part(d."Designation", '||', 1) nome,
        coalesce((select ma."Value" from config."MonsterAttribute" ma join config."AttributeDefinition" ad
          on ad."Id" = ma."AttributeDefinitionId" where ma."MonsterDefinitionId" = d."Id" and ad."Designation" = 'Level'), 0) nivel
        from config."MonsterDefinition" d where d."Number" in ({",".join(map(str, SPOTS))})''')
    monstros.sort(key=lambda m: (m["nivel"], m["num"]))
    total = sum(SPOTS.values())
    spots, feitos = [], 0
    for m in monstros:
        n = SPOTS[m["num"]]
        # a faixa de distancia do monstro: do feitos/total ao (feitos+n)/total dos candidatos
        faixa = cand[len(cand) * feitos // total: len(cand) * (feitos + n) // total]
        feitos += n
        meus = []
        # espalha: cada spot novo no candidato mais longe de todos os spots ja postos
        while len(meus) < n and faixa:
            todos = spots + meus
            melhor = max(faixa, key=lambda c: min([(c[1][0] - s["x"]) ** 2 + (c[1][1] - s["y"]) ** 2 for s in todos] or [1e9]))
            d2 = min([(melhor[1][0] - s["x"]) ** 2 + (melhor[1][1] - s["y"]) ** 2 for s in todos] or [1e9])
            if d2 < LONGE_SPOT ** 2 and meus:
                break
            meus.append({"x": melhor[1][0], "y": melhor[1][1], "dist": melhor[0], **m})
        spots += meus
    # chegada: 3 x 1 dentro da zona segura, o mais perto do meio dela
    cx = sum(p[0] for p in segura) / len(segura)
    cy = sum(p[1] for p in segura) / len(segura)
    ok = [p for p in segura if all(((a(p[0] + i, p[1]) & 13) == 1) for i in range(3))]
    chegada = min(ok, key=lambda p: (p[0] + 1 - cx) ** 2 + (p[1] - cy) ** 2)
    return att, spots, chegada


def mostrar(spots, chegada):
    for s in spots:
        print(f'{s["nome"]:18} nivel {s["nivel"]:>4}  tile {s["x"]:3} {s["y"]:3}  {s["dist"]:3} passos da entrada')
    print(f"{len(spots)} spots ({len(spots) * POR_SPOT} monstros); chegada {chegada[0]}..{chegada[0] + 2}, {chegada[1]}")


def aplicar(att, spots, chegada):
    if os.path.exists(ANTES):
        sys.exit(f"ja aplicado (tem {ANTES}): rode voltar antes")
    antes = {
        "terreno": psql(f'''select encode("TerrainData", 'hex') from config."GameMapDefinition" where "Id" = '{MAPA_ID}' ''').strip(),
        "nome_mapa": psql(f'''select "Name" from config."GameMapDefinition" where "Id" = '{MAPA_ID}' ''').strip(),
        "warps": consulta(f'''select * from config."WarpInfo" where "Index" in ({WARP_FICA},{",".join(map(str, WARPS_SAEM))})'''),
        "portais": consulta(f'''select * from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}' '''),
        "spots": consulta(f'''select * from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}' '''),
    }
    gate = next(w["GateId"] for w in antes["warps"] if w["Index"] == WARP_FICA)
    antes["chegada"] = consulta(f'''select * from config."ExitGate" where "Id" = '{gate}' ''')[0]
    terreno = "00ffff" + bytes(v & ~2 & 0xFF for v in att).hex()
    sql = [
        "begin;",
        f'''update config."GameMapDefinition" set "TerrainData" = decode('{terreno}', 'hex'), "Name" = '{NOME}' where "Id" = '{MAPA_ID}';''',
        f'''update config."WarpInfo" set "Name" = '{NOME}' where "Index" = {WARP_FICA};''',
        f'''delete from config."WarpInfo" where "Index" in ({",".join(map(str, WARPS_SAEM))});''',
        f'''delete from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}';''',
        f'''update config."ExitGate" set "X1" = {chegada[0]}, "Y1" = {chegada[1]}, "X2" = {chegada[0] + 2}, "Y2" = {chegada[1]} where "Id" = '{gate}';''',
        f'''delete from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}';''',
    ]
    for s in spots:
        sql.append(f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
            values ('{uuid.uuid4()}','{s["did"]}','{MAPA_ID}',{s["x"] - LADO},{s["y"] - LADO},{s["x"] + LADO},{s["y"] + LADO},0,{POR_SPOT},0,0);''')
    sql.append("commit;")
    json.dump(antes, open(ANTES, "w"), ensure_ascii=False)
    try:
        psql("\n".join(sql))
    except BaseException:
        os.remove(ANTES)
        raise
    print("aplicado; antes em", ANTES)


def lit(v):
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def inserir(tabela, linhas):
    return [f'''insert into config."{tabela}" ({",".join('"%s"' % k for k in l)}) values ({",".join(lit(v) for v in l.values())});'''
            for l in linhas]


def voltar():
    if not os.path.exists(ANTES):
        sys.exit("sem backup")
    an = json.load(open(ANTES))
    c = an["chegada"]
    sql = ["begin;",
           f'''update config."GameMapDefinition" set "TerrainData" = decode('{an["terreno"]}', 'hex'), "Name" = {lit(an["nome_mapa"])} where "Id" = '{MAPA_ID}';''',
           f'''delete from config."WarpInfo" where "Index" in ({WARP_FICA},{",".join(map(str, WARPS_SAEM))});''',
           f'''delete from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}';''',
           f'''delete from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}';''',
           f'''update config."ExitGate" set "X1" = {c["X1"]}, "Y1" = {c["Y1"]}, "X2" = {c["X2"]}, "Y2" = {c["Y2"]} where "Id" = '{c["Id"]}';''']
    sql += inserir("WarpInfo", an["warps"]) + inserir("EnterGate", an["portais"]) + inserir("MonsterSpawnArea", an["spots"])
    sql.append("commit;")
    psql("\n".join(sql))
    os.rename(ANTES, ANTES + ".voltado")
    print("Dungeon de antes de volta (volte o godot/dados/mundo2 tambem)")


# NPCs da zona segura (11/11, o Murilo: "coloca um bau no meio do mapa de deep dungeon, e uma elf soldier em cada saida
# do mapa"). Direction do OpenMU: 8 = x-1, 4 = x+1, 2 = y-1, 6 = y+1. A chegada e 124..126, 120: o bau fica 3 tiles ao
# lado; cada elfa fica 2 tiles pra dentro da saida, num canto da passagem, olhando pra fora.
NPCS = [(240, 125, 123, 2),
        (257, 111, 128, 8), (257, 116, 109, 8), (257, 125, 102, 2), (257, 125, 139, 6), (257, 139, 118, 4)]


def npcs():
    if not os.path.exists(ANTES):
        sys.exit("aplique o Deep Dungeon antes")
    att = atributos()
    for num, x, y, _ in NPCS:
        if att[y * 256 + x] & 12:
            sys.exit(f"tile {x},{y} nao e chao")
    nums = ",".join(str(n) for n in sorted({n for n, *_ in NPCS}))
    sql = ["begin;", f'''delete from config."MonsterSpawnArea" a using config."MonsterDefinition" d where d."Id" = a."MonsterDefinitionId"
        and a."GameMapId" = '{MAPA_ID}' and d."Number" in ({nums});''']
    for num, x, y, dire in NPCS:
        sql.append(f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
            select '{uuid.uuid4()}', "Id", '{MAPA_ID}', {x}, {y}, {x}, {y}, {dire}, 1, 0, 0 from config."MonsterDefinition" where "Number" = {num};''')
    sql.append("commit;")
    psql("\n".join(sql))
    print(f"{len(NPCS)} NPCs no mapa 1: " + ", ".join(f"{n} em {x},{y}" for n, x, y, _ in NPCS))


# PASSOS (11/11):
#  1. conversor do S20: MU_TEXTURA_EXTRA=s20/Data/Object2 dotnet conversor.dll s20/Data 121 <saida> (o deep_wall01
#     mora no Object2)
#  2. godot/dados/mundo2: guarde o de antes em s6/mundo2_godot (fora do projeto Godot, senao entra no index.pck) e ponha o
#     da saida/mundo121 no lugar, com o musica.mp3 e o fundo.wav do Dungeon
#  3. python3 ferramentas/deep_dungeon.py aplicar; exportar_dados.py; minimapa (ferramentas/deep_dungeon_minimapa.py)
#  4. reinicie o OpenMU, teste, exporte e publique
if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else ""
    if modo == "voltar":
        voltar()
    elif modo == "npcs":
        npcs()
    elif modo in ("ver", "aplicar"):
        att, spots, chegada = plano()
        mostrar(spots, chegada)
        if modo == "aplicar":
            aplicar(att, spots, chegada)
    else:
        sys.exit(__doc__)
