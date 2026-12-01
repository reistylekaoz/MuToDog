#!/usr/bin/env python3
"""Ícones da alma (rodada 28, 12/11/2026): um medalhão por elemento, na cor da árvore (Ataque vermelho, Defesa azul,
Suporte verde, Diversos dourado), com o símbolo do elemento em ouro; e o ícone do item Alma no F10 (orbe com chama).
Desenho nosso, em 512 px e reduzido pra 128.

python3 ferramentas/icones/icones_alma.py   -> godot/icones/alma/<id>.png (0 a 15) e godot/icones/menu/alma.png
"""
import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from icones_hud import AQUI, G, OURO_C, OURO_E, estrela, sombra  # noqa: E402
from icones_npc import brilho, pinta, reflexo, vazio  # noqa: E402

SAIDA = os.path.join(AQUI, "godot", "icones", "alma")
MENU = os.path.join(AQUI, "godot", "icones", "menu", "alma.png")
CORES = [((255, 110, 90), (120, 10, 20)), ((110, 170, 255), (15, 40, 120)),
         ((130, 235, 140), (15, 100, 40)), ((255, 220, 120), (150, 90, 15))]
BRANCO = ((255, 250, 235), (200, 190, 170))


def medalhao(arvore):
    im = vazio()
    im = pinta(im, lambda d: d.ellipse((40, 40, 472, 472), fill=255), OURO_C, OURO_E, largura=9)
    c, e = CORES[arvore]
    im = pinta(im, lambda d: d.ellipse((76, 76, 436, 436), fill=255), c, e, largura=5)
    return reflexo(im, (130, 100, 300, 220), 60)


def poligono(pts, esc=1.0):
    return [(256 + (x - 256) * esc, 256 + (y - 256) * esc) for x, y in pts]


def espada(d):
    d.polygon([(246, 110), (266, 110), (276, 300), (236, 300)], fill=255)
    d.polygon([(180, 300), (332, 300), (332, 324), (180, 324)], fill=255)
    d.rectangle((244, 324, 268, 390), fill=255)
    d.ellipse((236, 384, 276, 424), fill=255)


def raio(d):
    d.polygon([(290, 100), (190, 270), (250, 270), (210, 410), (330, 220), (268, 220), (320, 100)], fill=255)


def alvo(d):
    d.ellipse((136, 136, 376, 376), fill=255)
    d.ellipse((176, 176, 336, 336), fill=0)
    d.ellipse((216, 216, 296, 296), fill=255)
    for x0, y0, x1, y1 in ((246, 100, 266, 170), (246, 342, 266, 412), (100, 246, 170, 266), (342, 246, 412, 266)):
        d.rectangle((x0, y0, x1, y1), fill=255)


def escudo(d):
    d.polygon([(256, 110), (380, 150), (370, 290), (256, 410), (142, 290), (132, 150)], fill=255)


def espinhos(d):
    # bola de espinhos: miolo redondo e 8 pontas compridas
    d.ellipse((176, 176, 336, 336), fill=255)
    for a in range(0, 360, 45):
        r = math.radians(a + 22.5)
        d.polygon([(256 + 165 * math.cos(r), 256 + 165 * math.sin(r)),
                   (256 + 70 * math.cos(r + 0.42), 256 + 70 * math.sin(r + 0.42)),
                   (256 + 70 * math.cos(r - 0.42), 256 + 70 * math.sin(r - 0.42))], fill=255)


def coracao(d):
    d.ellipse((140, 150, 262, 272), fill=255)
    d.ellipse((250, 150, 372, 272), fill=255)
    d.polygon([(146, 236), (366, 236), (256, 390)], fill=255)


def couraca(d):
    d.polygon([(170, 130), (342, 130), (380, 190), (350, 400), (162, 400), (132, 190)], fill=255)
    d.rectangle((140, 130, 372, 160), fill=255)


def escudo_estrela(d):
    escudo(d)
    pts = []
    for i in range(10):
        r = 70 if i % 2 == 0 else 30
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((256 + r * math.cos(a), 250 + r * math.sin(a)))
    d.polygon(pts, fill=0)


def escudo_raio(d):
    escudo(d)
    d.polygon(poligono([(290, 100), (190, 270), (250, 270), (210, 410), (330, 220), (268, 220), (320, 100)], 0.55), fill=0)


def bolha(d):
    d.ellipse((120, 120, 392, 392), fill=255)
    d.ellipse((160, 160, 352, 352), fill=0)
    d.ellipse((196, 196, 316, 316), fill=255)


def quatro(d):
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        cx, cy = 256 + dx * 80, 256 + dy * 80
        d.ellipse((cx - 50, cy - 50, cx + 50, cy + 50), fill=255)
    d.ellipse((216, 216, 296, 296), fill=255)


def moeda(d):
    d.ellipse((130, 130, 382, 382), fill=255)
    d.ellipse((166, 166, 346, 346), fill=0)
    d.line((206, 206, 306, 206), fill=255, width=26)
    d.line((306, 206, 206, 306), fill=255, width=26)
    d.line((206, 306, 306, 306), fill=255, width=26)


def livro(d):
    d.polygon([(120, 160), (250, 190), (250, 390), (120, 360)], fill=255)
    d.polygon([(392, 160), (262, 190), (262, 390), (392, 360)], fill=255)


def coroa(d):
    d.polygon([(130, 360), (150, 170), (210, 260), (256, 140), (302, 260), (362, 170), (382, 360)], fill=255)


def gota(d):
    d.polygon([(256, 100), (350, 270), (162, 270)], fill=255)
    d.ellipse((160, 200, 352, 392), fill=255)
    d.rectangle((236, 230, 276, 350), fill=0)
    d.rectangle((196, 270, 316, 310), fill=0)


def estrelado(d):
    pts = []
    for i in range(10):
        r = 150 if i % 2 == 0 else 62
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((256 + r * math.cos(a), 266 + r * math.sin(a)))
    d.polygon(pts, fill=255)


SIMBOLOS = [espada, estrelado, raio, alvo,
            escudo, espinhos, coracao, couraca,
            escudo_estrela, escudo_raio, bolha, quatro,
            moeda, livro, coroa, gota]


def elemento(i):
    im = medalhao(i // 4)
    im = pinta(im, SIMBOLOS[i], *BRANCO if i // 4 == 3 else (OURO_C, OURO_E), largura=7)
    return brilho(im, CORES[i // 4][0], forca=90, raio=40)


def menu():
    """Orbe azul com uma chama clara dentro (o item Alma do F10)."""
    im = vazio()
    im = pinta(im, lambda d: d.ellipse((96, 96, 416, 416), fill=255), (150, 200, 255), (30, 50, 140))
    im = pinta(im, lambda d: d.polygon([(256, 130), (330, 260), (300, 360), (212, 360), (182, 260), (230, 210)], fill=255),
               (240, 250, 255), (120, 170, 255), (20, 40, 110, 255), 7)
    im = reflexo(im, (150, 130, 270, 220), 110)
    d = ImageDraw.Draw(im)
    for a, r in ((30, 180), (150, 190), (260, 175)):
        x, y = 256 + r * math.cos(math.radians(a)), 256 + r * math.sin(math.radians(a))
        estrela(d, (x, y), 22, 9, (255, 255, 230, 255), (90, 110, 160, 255))
    return brilho(im, (110, 170, 255), forca=170)


def gravar(im, c):
    os.makedirs(os.path.dirname(c), exist_ok=True)
    sombra(im, 10, (0, 6), 140).resize((128, 128), Image.LANCZOS).save(c)
    print(c)


if __name__ == "__main__":
    if "--pil" not in sys.argv:
        sys.exit("Desde 12/11 estes icones saem do Meshy: ferramentas/icones/meshy_lote.py e meshy_aplicar.py "
                 "(este desenho a mao sobrescreveria; --pil forca).")
    for i in range(16):
        gravar(elemento(i), os.path.join(SAIDA, "%d.png" % i))
    gravar(menu(), MENU)
