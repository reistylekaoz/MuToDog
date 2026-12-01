"""Main quests (11/11/2026, pedido do Murilo, tabela dele em Quests.pdf, no jeito das Main Quests da MuDream).
Cada mapa tem uma cadeia de quests de matar monstro, entregue pelo Zoak (NPC 905) do mapa; a proxima so libera depois
de entregar a anterior. Servidor: openmu/src/GameLogic/QuestsMain.cs. Cliente: janela_quests_main.gd.

python3 ferramentas/quests_main.py gerar   -> quests_main.json do servidor (bin/Release) e godot/dados/quests_main.json
python3 ferramentas/quests_main.py banco   -> NPC Zoak (905) e 1 por mapa, spots de Yeti em Devias (backup antes)
python3 ferramentas/quests_main.py voltar  -> tira o Zoak e os Yetis que o banco poe (estado dos jogadores fica)

Premio: pontos da tabela dele; experiencia = quantidade x nivel do monstro x 137 e zen = quantidade x nivel x 100 (a
quest da Larva da MuDream da 2.738.000 de exp e 2.000.000 de zen pra 800 Larvas de nivel 25).
Dreamland da MuDream = Lorencia; Shadow Abyss = Deep Dungeon; Tarkan 2 entrou no Tarkan (os monstros moram la);
Kanturu Labirint = Kanturu Relics (38); Crimson Icarus mora no Icarus (10) desde 12/11; Twisted Karutan = Karutan 1 e 2 (o Zoak dos dois entrega a mesma cadeia).
A morte conta em qualquer mapa. Hideous Rabbit e Werewolf (420/421) so nascem em Elveland: abrem a cadeia de Elveland
desde 13/11 (antes ficavam no fim da Lorencia)."""
import json, os, subprocess, sys, uuid

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PG = os.path.expanduser("~/.local/opt/pgsql17/usr/pgsql-17")
BACKUP = os.path.join(AQUI, "ferramentas", "quests_main", "antes.json")
ZOAK = 905
EXP, ZEN = 137, 100

# (id, nome, mapas, [(titulo, monstro, numero, quantidade, pontos)])
CADEIAS = [
    (1, "Lorencia", [0], [
        ("Teia nos Campos", "Spider", 3, 20, 5),
        ("Dragoezinhos Atrevidos", "Budge Dragon", 2, 25, 5),
        ("Chifres na Estrada", "Bull Fighter", 0, 50, 10),
        ("Matilha Faminta", "Hound", 1, 70, 10),
        ("A Elite dos Touros", "Elite Bull Fighter", 4, 100, 10),
        ("O Feiticeiro Morto", "Lich", 6, 130, 10),
        ("Passos de Gigante", "Giant", 7, 170, 15)]),
    (2, "Noria", [3], [
        ("Goblins na Trilha", "Goblin", 26, 50, 5),
        ("Ferrao Acorrentado", "Chain Scorpion", 27, 100, 5),
        ("A Tropa de Elite", "Elite Goblin", 33, 200, 10),
        ("Cacadores da Floresta", "Hunter", 29, 300, 10),
        ("Raizes Vivas", "Forest Monster", 30, 500, 15),
        ("O Furor de Agon", "Agon", 31, 700, 15),
        ("Golens de Pedra", "Stone Golem", 32, 1000, 20)]),
    (3, "Elveland", [51], [
        ("Coelhos Medonhos", "Hideous Rabbit", 420, 210, 15),
        ("Uivo na Floresta", "Werewolf", 421, 260, 20),
        ("O Lich Amaldicoado", "Cursed Lich", 422, 500, 15),
        ("Totens Despertos", "Totem Golem", 423, 750, 20),
        ("Garras na Mata", "Grizzly", 424, 1000, 25),
        ("O Capitao dos Ursos", "Captain Grizzly", 425, 1500, 30)]),
    (4, "Devias", [2], [
        ("Vermes no Gelo", "Worm", 24, 200, 5),
        ("Coracao de Gelo", "Ice Monster", 22, 400, 10),
        ("A Furia de Hommerd", "Hommerd", 23, 700, 15),
        ("Assassinos Silenciosos", "Assassin", 21, 1000, 20),
        ("Pegadas na Neve", "Yeti", 19, 1400, 20),
        ("Os Yetis de Elite", "Elite Yeti", 20, 1800, 20),
        ("A Rainha do Gelo", "Ice Queen", 25, 2400, 30)]),
    (5, "Deep Dungeon", [1], [
        ("Larvas do Abismo", "Larva", 12, 800, 20),
        ("O Olho do Ciclope", "Cyclops", 17, 1500, 20),
        ("Almas Perdidas", "Ghost", 11, 2000, 25),
        ("Flechas na Escuridao", "Skeleton Archer", 15, 2200, 30),
        ("Caes do Inferno", "Hell Hound", 5, 2800, 30),
        ("Aranhas Infernais", "Hell Spider", 13, 3600, 35),
        ("O Chefe dos Esqueletos", "Elite Skeleton", 16, 4600, 40),
        ("Trovao dos Mortos", "Thunder Lich", 9, 5600, 50),
        ("Cavaleiros Sombrios", "Dark Knight", 10, 6800, 50),
        ("Touros Envenenados", "Poison Bull", 8, 8000, 60),
        ("O Olhar da Gorgona", "Gorgon", 18, 9400, 70)]),
    (6, "Atlans", [7], [
        ("O Despertar do Bahamut", "Bahamut", 45, 600, 25),
        ("Correntes de Vepar", "Vepar", 46, 1200, 30),
        ("Lancas das Valquirias", "Valkyrie", 47, 2000, 35),
        ("O Grande Bahamut", "Great Bahamut", 51, 2800, 40),
        ("Valquirias de Prata", "Silver Valkyrie", 52, 3800, 45),
        ("O Rei Lagarto", "Lizard King", 48, 4800, 50),
        ("As Cabecas da Hidra", "Hydra", 49, 6000, 55)]),
    (7, "Lost Tower", [4], [
        ("Sombras na Torre", "Shadow", 36, 500, 20),
        ("Sombras Venenosas", "Poison Shadow", 39, 1000, 25),
        ("O Mago Amaldicoado", "Cursed Wizard", 34, 1700, 25),
        ("Vacas da Morte", "Death Cow", 41, 2400, 30),
        ("Pacto com o Diabo", "Devil", 37, 3300, 35),
        ("Cavaleiros da Morte", "Death Knight", 40, 4200, 35),
        ("A Gorgona da Morte", "Death Gorgon", 35, 5400, 40),
        ("A Queda do Balrog", "Balrog", 38, 6400, 50)]),
    (8, "Tarkan", [8], [
        ("Mutantes do Deserto", "Mutant", 62, 2000, 40),
        ("Lobos Sangrentos", "Bloody Wolf", 60, 4000, 50),
        ("Rodas de Ferro", "Iron Wheel", 57, 8000, 80),
        ("A Ira de Tantallos", "Tantallos", 58, 8000, 80),
        ("Cavaleiros de Luz", "Beam Knight", 61, 16000, 100)]),
    (9, "Aida", [33], [
        ("Arvores da Morte", "Death Tree", 308, 4000, 50),
        ("Orcs da Floresta", "Forest Orc", 307, 8000, 70),
        ("Cavaleiros da Morte de Aida", "Death Rider", 306, 16000, 90),
        ("Golens Azuis", "Blue Golem", 305, 9000, 80),
        ("A Rainha Bruxa", "Witch Queen", 304, 18000, 100)]),
    (10, "Crimson Icarus", [10], [
        ("Asas de Alquamos", "Alquamos", 69, 3000, 30),
        ("Carapacas Gigantes", "Mega Crust", 71, 5000, 40),
        ("A Rainha Rainer", "Queen Rainer", 70, 7000, 50),
        ("O Voo do Drakan", "Drakan", 73, 9000, 60),
        ("A Carapaca Alfa", "Alpha Crust", 74, 11000, 70),
        ("Cavaleiros Fantasmas", "Phantom Knight", 72, 13000, 80),
        ("O Grande Drakan", "Great Drakan", 75, 15000, 100)]),
    (11, "Crywolf", [34], [
        ("Batedores do Martelo", "Hammer Scout", 310, 4000, 50),
        ("Batedores da Lanca", "Lance Scout", 311, 6000, 70),
        ("Batedores do Arco", "Bow Scout", 312, 8000, 90),
        ("Lobisomens de Crywolf", "Werewolf", 313, 10000, 110)]),
    (12, "Kanturu", [37], [
        ("Lobos Estilhacados", "Splinter Wolf", 351, 6000, 40),
        ("Cavaleiros de Ferro", "Iron Rider", 352, 10000, 50),
        ("Satiros nas Ruinas", "Satyros", 353, 14000, 60),
        ("Cacadores de Laminas", "Blade Hunter", 354, 18000, 70),
        ("Gigantis", "Gigantis", 356, 22000, 80),
        ("A Furia dos Berserkers", "Berserker", 350, 26000, 90),
        ("Kentauros", "Kentauros", 355, 30000, 100),
        ("O Genocida", "Genocider", 357, 35000, 110)]),
    (13, "Kanturu Relics", [38], [
        ("Caudas Gemeas", "Twin Tale", 359, 20000, 40),
        ("As Personas", "Persona", 358, 25000, 60),
        ("O Pavor das Reliquias", "Dreadfear", 360, 30000, 80)]),
    (14, "Karutan", [80, 81], [
        ("Cryptas Retorcidas", "Crypta", 573, 25000, 50),
        ("Gollocks Retorcidos", "Gollock", 572, 35000, 70),
        ("Condras Retorcidos", "Condra", 575, 45000, 90)]),
]

INTRO = {
    "Lorencia": "Viajante, os arredores de Lorencia ja nao sao seguros. Os guardas da cidade nao dao conta de tudo.",
    "Noria": "As fadas de Noria pediram ajuda: a floresta esta tomada e as trilhas ja nao levam a lugar nenhum.",
    "Elveland": "Elveland sempre foi um refugio, mas algo despertou nas matas e os elfos nao conseguem conter sozinhos.",
    "Devias": "O frio de Devias esconde perigos que crescem a cada nevasca. Quem cruza a neve nao volta inteiro.",
    "Deep Dungeon": "As galerias do Deep Dungeon sao profundas e escuras, e as criaturas daqui se espalham sem parar.",
    "Atlans": "As aguas de Atlans guardam ruinas antigas, e os guardioes delas atacam qualquer um que se aproxime.",
    "Lost Tower": "A Lost Tower foi tomada por forcas sombrias. Cada andar e mais perigoso que o anterior.",
    "Tarkan": "O deserto de Tarkan queima de dia e mata de noite. As criaturas daqui nao deixam ninguem passar.",
    "Aida": "Aida e uma terra amaldicoada, onde ate as arvores tem vontade propria e sede de sangue.",
    "Crimson Icarus": "A fortaleza de Crimson Icarus flutua num mar de nuvens vermelhas. Quem guarda as pontes nao quer visitas.",
    "Crywolf": "A fortaleza de Crywolf esta cercada. Os batedores do inimigo vigiam cada passo de quem chega.",
    "Kanturu": "As ruinas de Kanturu guardam maquinas e monstros de uma guerra antiga que nunca acabou.",
    "Kanturu Relics": "No fundo de Kanturu, as reliquias atraem criaturas que nao deveriam existir.",
    "Karutan": "Karutan foi retorcida por uma energia estranha. O que vive aqui nao e mais o que era.",
}
MEIO = [
    "Os {m} estao se multiplicando e atacam todo viajante que passa. Se ninguem diminuir o numero deles, ninguem mais vai conseguir cacar aqui.",
    "Recebi relatos de grupos inteiros que cairam diante dos {m}. Preciso de alguem com coragem pra enfrentar essa ameaca.",
    "Os {m} tomaram conta da regiao e ja ninguem se arrisca sozinho. Mostre que voce e capaz de mudar isso.",
    "Cada dia aparecem mais {m}. Se voce acabar com eles, a recompensa e sua e o caminho fica livre pros proximos.",
]


def psql(sql, *args):
    r = subprocess.run([os.path.join(PG, "bin", "psql"), "-h", os.path.join(AQUI, "sock"), "-U", "postgres", "-d", "openmu",
                        "-v", "ON_ERROR_STOP=1", "-At", "-F", "\t", "-f", "-", *args], input=sql, capture_output=True, text=True,
                       env={**os.environ, "LD_LIBRARY_PATH": os.path.join(PG, "lib")})
    if r.returncode:
        sys.exit(r.stderr)
    return [l.split("\t") for l in r.stdout.splitlines() if l]


def niveis():
    rows = psql("""select m."Number", a."Value" from config."MonsterDefinition" m join config."MonsterAttribute" a
        on a."MonsterDefinitionId"=m."Id" join config."AttributeDefinition" d on d."Id"=a."AttributeDefinitionId"
        where split_part(d."Designation",'||',1)='Level';""")
    return {int(n): int(float(v)) for n, v in rows}


def gerar():
    nv = niveis()
    lista = []
    for cid, nome, mapas, qs in CADEIAS:
        quests = []
        for i, (tit, mon, num, qtd, pts) in enumerate(qs):
            lv = nv[num]
            quests.append({"nome": tit, "monstro": mon, "monstroNumero": num, "quantidade": qtd,
                           "exp": qtd * lv * EXP, "zen": qtd * lv * ZEN, "pontos": pts,
                           "historia": INTRO[nome] + " " + MEIO[(cid + i) % len(MEIO)].format(m=mon)})
        lista.append({"id": cid, "nome": nome, "mapas": mapas, "quests": quests})
    srv = os.path.join(AQUI, "openmu", "src", "Startup", "bin", "Release", "quests_main.json")
    json.dump([{**c, "quests": [{k: v for k, v in q.items() if k != "historia"} for q in c["quests"]]} for c in lista],
              open(srv, "w"), ensure_ascii=False, indent=1)
    json.dump(lista, open(os.path.join(AQUI, "godot", "dados", "quests_main.json"), "w"), ensure_ascii=False, indent=1)
    # o cliente so conhece o NPC pelo dados/monstros.json (nome e tipo 1 = npc)
    mj = os.path.join(AQUI, "godot", "dados", "monstros.json")
    t = open(mj).read()
    if '"%d"' % ZOAK not in t:
        open(mj, "w").write(t.replace("{ ", '{ "%d" : ["Zoak", 1], ' % ZOAK, 1))
    print("cadeias", len(lista), "quests", sum(len(c["quests"]) for c in lista))
    for c in lista:
        print(c["id"], c["nome"], len(c["quests"]), "quests, exp ultima", c["quests"][-1]["exp"])


def terreno(mapa):
    hexa = psql(f"""select encode("TerrainData",'hex') from config."GameMapDefinition" where "Number"={mapa};""")[0][0]
    return bytes.fromhex(hexa)[3:]


def anda(t, x, y):
    return 0 <= x < 256 and 0 <= y < 256 and (t[y * 256 + x] & 12) == 0


def lugar_zoak(mapa, ocupados):
    """Perto do portao de chegada: o primeiro chao livre (sem outro NPC a menos de 2) numa espiral a partir de 3 casas."""
    g = psql(f"""select e."X1",e."Y1",e."X2",e."Y2" from config."ExitGate" e join config."GameMapDefinition" m on m."Id"=e."MapId"
        where m."Number"={mapa} order by (select count(*) from config."WarpInfo" w where w."GateId"=e."Id") desc,
        e."IsSpawnGate" desc limit 1;""")[0]
    x1, y1, x2, y2 = map(int, g)
    cx, cy = (x1 + x2) // 2, (y1 + y2) // 2
    t = terreno(mapa)
    for r in range(3, 15):
        for dx in range(-r, r + 1):
            for dy in (-r, r):
                for x, y in ((cx + dx, cy + dy), (cx + dy, cy + dx)):
                    if anda(t, x, y) and all(max(abs(x - a), abs(y - b)) > 2 for a, b in ocupados) \
                            and all(anda(t, x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                        return x, y
    sys.exit(f"sem lugar pro Zoak no mapa {mapa}")


def yeti_spots():
    """2 spots de 6 Yetis (5x5) em Devias, no chao livre mais perto dos Elite Yeti e longe dos outros spots."""
    t = terreno(2)
    spots = [tuple(map(int, r)) for r in psql("""select s."X1",s."Y1",s."X2",s."Y2" from config."MonsterSpawnArea" s
        join config."GameMapDefinition" g on g."Id"=s."GameMapId" where g."Number"=2;""")]
    elite = [tuple(map(int, r)) for r in psql("""select s."X1",s."Y1" from config."MonsterSpawnArea" s join config."GameMapDefinition" g
        on g."Id"=s."GameMapId" join config."MonsterDefinition" m on m."Id"=s."MonsterDefinitionId" where g."Number"=2 and m."Number"=20;""")]
    novos = []
    for ex, ey in elite:
        melhor = None
        for x in range(max(0, ex - 30), min(251, ex + 30)):
            for y in range(max(0, ey - 30), min(251, ey + 30)):
                if not all(anda(t, x + i, y + j) for i in range(5) for j in range(5)) or (t[y * 256 + x] & 1):
                    continue
                c = (x + 2, y + 2)
                if any(abs(c[0] - (a + c2) / 2) < 12 and abs(c[1] - (b + d2) / 2) < 12 for a, b, c2, d2 in spots + novos):
                    continue
                d = abs(x - ex) + abs(y - ey)
                if melhor is None or d < melhor[0]:
                    melhor = (d, x, y)
        if melhor:
            novos.append((melhor[1], melhor[2], melhor[1] + 4, melhor[2] + 4))
        if len(novos) == 2:
            break
    return novos


def banco():
    if os.path.exists(BACKUP):
        sys.exit("ja aplicado (rode voltar antes)")
    tem = psql(f"""select count(*) from config."MonsterDefinition" where "Number"={ZOAK};""")[0][0]
    if tem != "0":
        sys.exit("NPC 905 ja existe")
    os.makedirs(os.path.dirname(BACKUP), exist_ok=True)
    mapas = sorted({m for _, _, ms, _ in CADEIAS for m in ms})
    zid = str(uuid.uuid4())
    sql = [f"""insert into config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange",
        "ViewRange","MoveDelay","AttackDelay","RespawnDelay","Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind",
        "IntelligenceTypeName") select '{zid}', "GameConfigurationId", {ZOAK}, 'Zoak', 0, "AttackRange", "ViewRange", "MoveDelay",
        "AttackDelay", "RespawnDelay", "Attribute", 0, 0, 1, "IntelligenceTypeName" from config."MonsterDefinition" where "Number"=240;"""]
    spawns, lugares = [], {}
    for m in mapas:
        ocup = [tuple(map(int, r)) for r in psql(f"""select s."X1",s."Y1" from config."MonsterSpawnArea" s join config."GameMapDefinition" g
            on g."Id"=s."GameMapId" join config."MonsterDefinition" d on d."Id"=s."MonsterDefinitionId" where g."Number"={m} and d."ObjectKind"=1;""")]
        x, y = lugar_zoak(m, ocup)
        lugares[m] = (x, y)
        sid = str(uuid.uuid4())
        spawns.append(sid)
        sql.append(f"""insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction",
            "Quantity","SpawnTrigger","WaveNumber") select '{sid}', '{zid}', "Id", {x}, {y}, {x}, {y}, 3, 1, 0, 0
            from config."GameMapDefinition" where "Number"={m};""")
    yetis = []
    for x1, y1, x2, y2 in yeti_spots():
        sid = str(uuid.uuid4())
        yetis.append([sid, x1, y1])
        sql.append(f"""insert into config."MonsterSpawnArea" ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction",
            "Quantity","SpawnTrigger","WaveNumber") select '{sid}', (select "Id" from config."MonsterDefinition" where "Number"=19),
            "Id", {x1}, {y1}, {x2}, {y2}, 0, 6, 0, 0 from config."GameMapDefinition" where "Number"=2;""")
    json.dump({"zoak": zid, "spawns": spawns, "yetis": yetis, "lugares": lugares}, open(BACKUP, "w"), indent=1)
    try:
        psql("begin;\n" + "\n".join(sql) + "\ncommit;")
    except BaseException:
        os.remove(BACKUP)
        raise
    for m, p in lugares.items():
        print("Zoak mapa", m, p)
    print("Yetis em Devias", yetis)


def voltar():
    b = json.load(open(BACKUP))
    ids = ",".join(f"'{s}'" for s in b["spawns"] + [y[0] for y in b["yetis"]])
    psql(f"""begin; delete from config."MonsterSpawnArea" where "Id" in ({ids});
        delete from config."MonsterDefinition" where "Id"='{b["zoak"]}'; commit;""")
    os.remove(BACKUP)
    print("voltou")


if __name__ == "__main__":
    {"gerar": gerar, "banco": banco, "voltar": voltar}[sys.argv[1]]()
