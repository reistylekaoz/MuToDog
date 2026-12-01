"""Crimson Icarus no lugar do Icarus (12/11, pedido do Murilo: "trazer a crimson icarus da season 21 pra ca no lugar de
icarus, e seguir esses modelos de spots", print do Tab da MuDream em Crimson Icarus 125,128).
O mapa vem do cliente oficial S20 da Webzen (s20/Data, World133; o RealMU tem o mesmo, 0,8% diferente). O cliente Godot
le godot/dados/mundo11 (troque antes: veja PASSOS no fim). Aqui muda o servidor, no mapa 10 do OpenMU, no jeito do
deep_dungeon.py:
  - paredes: config.GameMapDefinition.TerrainData = 00 ff ff + o canal alfa do mapa.png (sem o bit 2, "personagem")
  - nome do mapa e do warp 23: "Crimson Icarus"
  - o portal de dentro (EnterGate 64, a volta pra Devias) sai; a chegada (ExitGate do warp 23 e do portal de Devias) vai
    pra zona segura do meio
  - spots: as 30 marcas "XP" do print (ferramentas/crimson_icarus/marcas.json, em tiles: T0 125,130, a seta em 805,462,
    giro 45,25, s 2,41 x 954/957, k 0,66; o contorno do World133 cai em cima do minimapa deles) viram spots 5 x 5 de 6;
    os 7 monstros do Icarus vao por nivel, do Alquamos perto da zona segura ao Great Drakan no fundo (distancia
    andando); o Dark Phoenix (1) vai pro tile andavel mais longe; o Zoak (905) fica do lado da chegada
  python3 ferramentas/crimson_icarus.py ver       -> mostra o plano
  python3 ferramentas/crimson_icarus.py aplicar   -> backup (ferramentas/crimson_icarus/antes.json) e troca
  python3 ferramentas/crimson_icarus.py voltar    -> devolve o Icarus de antes (e volte o godot/dados/mundo11 tambem)
O servidor so le tudo isso ao ligar: reinicie depois."""
import json, os, sys, uuid
from collections import deque
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from deep_dungeon import psql, consulta, inserir, lit
from spots_mudream import _trocar_no_spots6
from PIL import Image

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA = os.path.join(AQUI, "ferramentas", "crimson_icarus")
ANTES = os.path.join(PASTA, "antes.json")
MARCAS = os.path.join(PASTA, "marcas.json")
MAPA_PNG = os.path.join(AQUI, "godot", "dados", "mundo11", "mapa.png")
NOME = "Crimson Icarus"
MAPA_ID = "00000300-000a-0000-0000-000000000000"
MAPA = 10
WARP = 23
POR_SPOT, LADO = 6, 2
# spots por monstro: o Icarus tinha 3 ou 6 de cada (30 no total), a mesma conta das 30 marcas
SPOTS = {69: 3, 71: 3, 70: 3, 73: 3, 74: 6, 72: 6, 75: 6}
PHOENIX, ZOAK = 77, 905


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
        sys.exit("o mapa.png do mundo11 nao tem zona segura: e a Crimson Icarus?")
    dist = {p: 0 for p in segura}
    fila = deque(segura)
    while fila:
        x, y = fila.popleft()
        for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if p not in dist and 0 <= p[0] < 256 and 0 <= p[1] < 256 and not (a(*p) & 12):
                dist[p] = dist[(x, y)] + 1
                fila.append(p)
    livres = lambda x, y: sum(bom(x + i, y + j) for i in range(-LADO, LADO + 1) for j in range(-LADO, LADO + 1))
    bons = [p for p in dist if bom(*p) and livres(*p) >= 20]
    d2 = lambda p, q: (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2
    lugares = []
    for m in json.load(open(MARCAS)):
        m = tuple(m)
        t = m if m in set(bons) else min(bons, key=lambda b: d2(b, m))
        lugares.append({"marca": m, "t": t, "dist": dist[t]})
    lugares.sort(key=lambda l: l["dist"])
    if len(lugares) != sum(SPOTS.values()):
        sys.exit(f"{len(lugares)} marcas para {sum(SPOTS.values())} spots")
    monstros = consulta(f'''select d."Id" did, d."Number" num, split_part(d."Designation", '||', 1) nome,
        coalesce((select ma."Value" from config."MonsterAttribute" ma join config."AttributeDefinition" ad
          on ad."Id" = ma."AttributeDefinitionId" where ma."MonsterDefinitionId" = d."Id" and ad."Designation" = 'Level'), 0) nivel
        from config."MonsterDefinition" d where d."Number" in ({",".join(map(str, list(SPOTS) + [PHOENIX, ZOAK]))})''')
    por_num = {m["num"]: m for m in monstros}
    i = 0
    for m in sorted((por_num[n] for n in SPOTS), key=lambda m: (m["nivel"], m["num"])):
        for l in lugares[i:i + SPOTS[m["num"]]]:
            l.update(m)
        i += SPOTS[m["num"]]
    phoenix = max(bons, key=lambda p: dist[p])
    cx = sum(p[0] for p in segura) / len(segura)
    cy = sum(p[1] for p in segura) / len(segura)
    ok = [p for p in segura if all(((a(p[0] + i, p[1]) & 13) == 1) for i in range(3))]
    chegada = min(ok, key=lambda p: (p[0] + 1 - cx) ** 2 + (p[1] - cy) ** 2)
    # Zoak: tile seguro mais perto, 3 tiles do lado da chegada
    zoak = min((p for p in segura if (a(*p) & 13) == 1 and abs(p[1] - chegada[1]) >= 2),
               key=lambda p: d2(p, (chegada[0] + 1, chegada[1] + 3)))
    return att, lugares, chegada, (phoenix, dist[phoenix], por_num[PHOENIX]), (zoak, por_num[ZOAK])


def mostrar(lugares, chegada, phoenix, zoak):
    for l in lugares:
        extra = f'  (marca {l["marca"][0]},{l["marca"][1]})' if l["marca"] != l["t"] else ""
        print(f'{l["nome"]:16} nivel {l["nivel"]:>4}  tile {l["t"][0]:3} {l["t"][1]:3}  {l["dist"]:3} passos{extra}')
    print(f'Dark Phoenix em {phoenix[0][0]},{phoenix[0][1]} ({phoenix[1]} passos); Zoak em {zoak[0][0]},{zoak[0][1]}')
    print(f"{len(lugares)} spots ({len(lugares) * POR_SPOT} monstros); chegada {chegada[0]}..{chegada[0] + 2}, {chegada[1]}")


def spawn(did, x1, y1, x2, y2, q, dire=0):
    i = str(uuid.uuid4())
    return i, f'''insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
        values ('{i}','{did}','{MAPA_ID}',{x1},{y1},{x2},{y2},{dire},{q},0,0);'''


def aplicar(att, lugares, chegada, phoenix, zoak):
    if os.path.exists(ANTES):
        sys.exit(f"ja aplicado (tem {ANTES}): rode voltar antes")
    antes = {
        "terreno": psql(f'''select encode("TerrainData", 'hex') from config."GameMapDefinition" where "Id" = '{MAPA_ID}' ''').strip(),
        "nome_mapa": psql(f'''select "Name" from config."GameMapDefinition" where "Id" = '{MAPA_ID}' ''').strip(),
        "warps": consulta(f'''select * from config."WarpInfo" where "Index" = {WARP}'''),
        "portais": consulta(f'''select * from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}' '''),
        "spots": consulta(f'''select * from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}' '''),
    }
    gate = antes["warps"][0]["GateId"]
    antes["chegada"] = consulta(f'''select * from config."ExitGate" where "Id" = '{gate}' ''')[0]
    terreno = "00ffff" + bytes(v & ~2 & 0xFF for v in att).hex()
    sql = [
        "begin;",
        f'''update config."GameMapDefinition" set "TerrainData" = decode('{terreno}', 'hex'), "Name" = '{NOME}' where "Id" = '{MAPA_ID}';''',
        f'''update config."WarpInfo" set "Name" = '{NOME}' where "Index" = {WARP};''',
        f'''delete from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}';''',
        f'''update config."ExitGate" set "X1" = {chegada[0]}, "Y1" = {chegada[1]}, "X2" = {chegada[0] + 2}, "Y2" = {chegada[1]} where "Id" = '{gate}';''',
        f'''delete from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}';''',
    ]
    novos = []
    for l in lugares:
        x, y = l["t"]
        i, s = spawn(l["did"], x - LADO, y - LADO, x + LADO, y + LADO, POR_SPOT)
        sql.append(s)
        novos.append({"id": i, "mapa": MAPA, "mid": MAPA_ID, "did": l["did"], "nome": l["nome"], "num": l["num"],
                      "x1": x - LADO, "y1": y - LADO, "x2": x + LADO, "y2": y + LADO})
    (px, py), _, pm = phoenix
    sql.append(spawn(pm["did"], px, py, px, py, 1)[1])
    (zx, zy), zm = zoak
    sql.append(spawn(zm["did"], zx, zy, zx, zy, 1, 3)[1])
    sql.append("commit;")
    json.dump(antes, open(ANTES, "w"), ensure_ascii=False)
    try:
        psql("\n".join(sql))
    except BaseException:
        os.remove(ANTES)
        raise
    # os spots do spots6 no mapa 10 dao lugar aos novos (o spots6.py voltar segue valendo)
    _trocar_no_spots6([s["Id"] for s in antes["spots"]], novos)
    print("aplicado; antes em", ANTES)


def voltar():
    if not os.path.exists(ANTES):
        sys.exit("sem backup")
    an = json.load(open(ANTES))
    c = an["chegada"]
    agora = [s["Id"] for s in consulta(f'''select "Id" from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}' ''')]
    sql = ["begin;",
           f'''update config."GameMapDefinition" set "TerrainData" = decode('{an["terreno"]}', 'hex'), "Name" = {lit(an["nome_mapa"])} where "Id" = '{MAPA_ID}';''',
           f'''delete from config."WarpInfo" where "Index" = {WARP};''',
           f'''delete from config."EnterGate" where "GameMapDefinitionId" = '{MAPA_ID}';''',
           f'''delete from config."MonsterSpawnArea" where "GameMapId" = '{MAPA_ID}';''',
           f'''update config."ExitGate" set "X1" = {c["X1"]}, "Y1" = {c["Y1"]}, "X2" = {c["X2"]}, "Y2" = {c["Y2"]} where "Id" = '{c["Id"]}';''']
    sql += inserir("WarpInfo", an["warps"]) + inserir("EnterGate", an["portais"]) + inserir("MonsterSpawnArea", an["spots"])
    sql.append("commit;")
    psql("\n".join(sql))
    _trocar_no_spots6(agora, [{"id": s["Id"], "mapa": MAPA, "mid": s["GameMapId"], "did": s["MonsterDefinitionId"],
                               "x1": s["X1"], "y1": s["Y1"], "x2": s["X2"], "y2": s["Y2"]}
                              for s in an["spots"] if s["Quantity"] > 1])
    os.rename(ANTES, ANTES + ".voltado")
    print("Icarus de antes de volta (volte o godot/dados/mundo11 tambem)")


# PASSOS (12/11):
#  1. conversor do S20: dotnet conversor.dll s20/Data 133 <saida>
#  2. godot/dados/mundo11: guarde o de antes em s6/mundo11_godot (fora do projeto Godot) e ponha o da saida/mundo133 no
#     lugar, com o musica.mp3 e o fundo.wav do Icarus; no objetos.json o plano de nuvem vermelha (tipo 30) vai pro meio
#     do mapa (12800, 12800) com escala 12, pra cobrir tudo (no cliente da Webzen ele segue o heroi)
#  3. python3 ferramentas/crimson_icarus.py aplicar; quests_main.py gerar; minimapa (deep_dungeon_minimapa.py 11);
#     exportar_dados.py
#  4. reinicie o OpenMU, teste, exporte e publique
if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else ""
    if modo == "voltar":
        voltar()
    elif modo in ("ver", "aplicar"):
        r = plano()
        mostrar(*r[1:])
        if modo == "aplicar":
            aplicar(*r)
    else:
        sys.exit(__doc__)
