"""Dungeon das 3 etapas (15/11): secao "Modelos no jogo" no painel dungeon-bosses (godot/build/web/baixar/dungeon-bosses).
Fotos de testes/foto_dungeon_modelos.gd (original a esquerda, o novo a direita) e do jogo ao vivo (vivo*.png), com
triangulos e textura de cada um ao lado do original (3d/medidas.json; originais medidos nos GLB do cliente em 15/11).
Uso: python3 painel_modelos.py <pasta das fotos>"""
import json, os, re, sys
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
PAINEL = os.path.join(AQUI, "..", "..", "godot", "build", "web", "baixar", "dungeon-bosses")
# id: (numero no servidor, nome, papel, original, triangulos do original, maior textura do original)
LISTA = [("s1a", 914, "Ciclope Carniceiro", "Subchefe etapa 1", "Cyclops", 850, "128 px"),
         ("s1b", 915, "Senhor dos Fantasmas", "Subchefe etapa 1", "Ghost", 260, "64 px"),
         ("b1b", 916, "Rainha Larva", "Boss etapa 1", "Larva", 238, "64 px"),
         ("s2a", 917, "Matriarca Aranha Infernal", "Subchefe etapa 2", "Hell Spider", 655, "128 px"),
         ("s2b", 918, "Cão Infernal Alfa", "Subchefe etapa 2", "Hell Hound", 602, "128 px"),
         ("b2b", 919, "Lorde Arqueiro de Osso", "Boss etapa 2", "Skeleton Archer", 866, "128 px"),
         ("s3a", 920, "Arconte Lich do Trovão", "Subchefe etapa 3", "Thunder Lich", 686, "64 px"),
         ("s3b", 921, "Behemoth Touro Venenoso", "Subchefe etapa 3", "Poison Bull", 832, "64 px"),
         ("s3c", 922, "Comandante Cavaleiro Sombrio", "Subchefe etapa 3", "Dark Knight", 968, "128 px"),
         ("b3b", 923, "Rainha Górgona do Abismo", "Boss final", "Gorgon", 1072, "256 px")]
fotos = sys.argv[1] if len(sys.argv) > 1 else "/tmp/dm3"
med = json.load(open(os.path.join(AQUI, "3d3", "medidas.json")))   # rodada 3 (15/11)
os.makedirs(os.path.join(PAINEL, "modelos"), exist_ok=True)


def jpg(orig, nome, largura=1200):
    im = Image.open(orig).convert("RGB")
    if im.width > largura:
        im = im.resize((largura, im.height * largura // im.width), Image.LANCZOS)
    im.save(os.path.join(PAINEL, "modelos", nome), "JPEG", quality=85)
    return "modelos/" + nome


fig = []
for i, n, nome, papel, orig, otri, otex in LISTA:
    m = med[i]
    anim = (f"Esqueleto e movimentos do {m['mu']} do MU (parado, anda, ataque e morre)" if m.get("mu") else None) or "Esqueleto do Meshy: parado, anda, ataque e morre" if m["anims"] else "Sem esqueleto (o Meshy não arma bicho sem pernas de gente): parado, anda, ataque e morre por código"
    src = jpg(os.path.join(fotos, f"{n}.png"), f"{i}.jpg")
    close = jpg(os.path.join(fotos, f"{n}_close.png"), f"{i}_close.jpg")
    pbr = ", PBR (cor, relevo e metal)" if m.get("mapas", 1) > 1 else ""
    obs = " Este é o da rodada 2 (o da rodada 3 saiu com a textura esticada no tronco)." if m.get("rodada") == 2 else ""
    cls = ' class="boss"' if papel.startswith("Boss") else ""
    quadros = os.path.join(fotos, f"anim_{n}.png")
    if os.path.exists(quadros):
        close = jpg(quadros, f"{i}_anim.jpg", 1600)
    fig.append(f'<figure{cls}><img src="{src}" alt="{nome}"><img src="{close}" alt="{nome} de perto"><figcaption>'
               f'<h3>{papel} · {nome}</h3><p class="d">Novo: {m["tri"]} triângulos, textura {m["tex"]} px{pbr}, {m["kb"]} KB</p>'
               f'<p>Original ao lado ({orig}): {otri} triângulos, maior textura {otex}</p><p>{anim}. Monstro {n} no servidor.{obs}</p></figcaption></figure>')
vivas = [f for f in ("vivo2.png", "vivo4.png") if os.path.exists(os.path.join(fotos, f))]
fig_vivas = [f'<figure><img src="{jpg(os.path.join(fotos, f), "jogo_" + f.replace(".png", ".jpg"), 1280)}" alt="no jogo"><figcaption><p>'
             + ("Etapa 3: os 3 subchefes em volta do personagem e o painel da dungeon no canto." if f == "vivo2.png"
                else "Boss final no fim do caminho, com a barra do boss no topo.") + '</p></figcaption></figure>' for f in vivas]
secao = ('<!-- modelos -->\n<h2 class="et">Modelos no jogo</h2><p class="topo">3D do Meshy das artes escolhidas (as opções B nos bosses), '
         'na faixa dos monstros originais do Deep Dungeon: os originais têm de 238 a 1072 triângulos e texturas de 64 a 256 px; '
         'rodada 3 (15/11, o dono pediu de novo o dobro de polígonos e qualidade): cerca de 4000 triângulos nos subchefes e 6000 nos '
         'bosses, textura de 1024 px com PBR, todos no modelo maior do Meshy (latest), refeitos do zero a partir da arte aprovada. '
         'Em cada card: o original à esquerda e o novo à direita, e embaixo o novo de perto. Larva, aranha e cão usam o esqueleto e os '
         'movimentos dos monstros do MU; nesses, a foto de baixo tem o original em cima e o novo embaixo, parado, andando, atacando e morrendo. Vão no pacote do Deep Dungeon (mundo2.pck), não no index.pck.</p><div class="grade">\n'
         + "\n".join(fig_vivas + fig) + '\n</div>\n<!-- /modelos -->\n')
p = os.path.join(PAINEL, "index.html")
t = open(p).read()
t = re.sub(r"<!-- modelos -->.*?<!-- /modelos -->\n", "", t, flags=re.S)
t = t.replace('<div id="zoom">', secao + '<div id="zoom">', 1)
open(p, "w").write(t)
print("ok", p, len(fig), "modelos", len(fig_vivas), "fotos do jogo")
