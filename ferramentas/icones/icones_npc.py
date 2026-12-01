#!/usr/bin/env python3
"""Ícones em cima dos NPCs e no minimapa (12/11, pedido do Murilo, no jeito da MuDream: cada NPC com o nome e um
ícone do que ele faz sempre à mostra; quem dá missão mostra "!" com missão pra pegar, "V" apagado com a missão em
andamento e "V" aceso pra entregar). Símbolo solto com brilho, ouro e cor, desenhado em 512 px e reduzido pra 128.

python3 ferramentas/icones/icones_npc.py   -> godot/icones/npc/<tipo>.png
Tipos: pocao, armas, magia, loja, bau, caos, evento, guilda, gens, guarda, buff, conversa,
       quest_nova, quest_andando, quest_pronta.
O tipo de cada NPC (pelo nome) fica em godot/scripts/icones_npc.gd.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from icones_hud import AQUI, G, OURO_C, OURO_E, com_mascara, estrela, gradiente, sombra  # noqa: E402

SAIDA = os.path.join(AQUI, "godot", "icones", "npc")
BORDA = (60, 30, 8, 255)


def vazio():
    return Image.new("RGBA", (G, G), (0, 0, 0, 0))


def pinta(im, desenha, cima=OURO_C, baixo=OURO_E, borda=BORDA, largura=9):
    """Forma (desenhada na máscara) pintada em degradê, com contorno escuro."""
    m = Image.new("L", (G, G), 0)
    desenha(ImageDraw.Draw(m))
    im = Image.alpha_composite(im, com_mascara(gradiente(G, G, cima, baixo), m))
    b = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(largura))
    return Image.alpha_composite(im, com_mascara(Image.new("RGBA", (G, G), borda), b))


def brilho(im, cor, caixa=(96, 96, 416, 416), forca=150, raio=46):
    """Halo colorido atrás do símbolo (o brilho dos ícones da MuDream)."""
    h = vazio()
    ImageDraw.Draw(h).ellipse(caixa, fill=cor + (forca,))
    return Image.alpha_composite(h.filter(ImageFilter.GaussianBlur(raio)), im)


def reflexo(im, caixa, forca=80):
    b = vazio()
    ImageDraw.Draw(b).ellipse(caixa, fill=(255, 255, 255, forca))
    return Image.alpha_composite(im, b.filter(ImageFilter.GaussianBlur(14)))


def pocao():
    im = vazio()
    im = pinta(im, lambda d: d.rounded_rectangle((216, 70, 296, 120), 12, fill=255), (200, 150, 100), (110, 70, 30))
    im = pinta(im, lambda d: (d.rectangle((226, 110, 286, 190), fill=255), d.ellipse((126, 160, 386, 430), fill=255)),
               (255, 120, 110), (140, 10, 20))
    im = reflexo(im, (170, 210, 260, 300), 120)
    return brilho(im, (255, 60, 50))


def armas():
    im = vazio()
    for lado in (1, -1):
        def espada(d, s=lado):
            cx = 256
            pts = [(cx - s * 150, 90), (cx - s * 120, 80), (cx + s * 120, 330), (cx + s * 96, 352)]
            d.polygon(pts, fill=255)
        im = pinta(im, espada, (235, 245, 255), (120, 140, 170), BORDA, 7)
        im = pinta(im, lambda d, s=lado: d.line((256 + s * 60, 360, 256 + s * 160, 270), fill=255, width=34),
                   OURO_C, OURO_E)
        im = pinta(im, lambda d, s=lado: d.line((256 + s * 120, 330, 256 + s * 175, 400), fill=255, width=30),
                   (140, 80, 40), (70, 30, 10))
    return brilho(im, (120, 180, 255))


def magia():
    im = vazio()
    im = pinta(im, lambda d: d.ellipse((136, 116, 376, 356), fill=255), (200, 160, 255), (60, 20, 150))
    d = ImageDraw.Draw(im)
    estrela(d, (256, 236), 70, 28, (255, 245, 200, 255), (110, 70, 20, 255))
    im = reflexo(im, (170, 140, 270, 220), 110)
    im = pinta(im, lambda d: d.polygon([(186, 360), (326, 360), (356, 420), (156, 420)], fill=255), OURO_C, OURO_E)
    return brilho(im, (170, 110, 255))


def loja():
    im = vazio()
    im = pinta(im, lambda d: (d.ellipse((120, 170, 392, 440), fill=255),
                              d.polygon([(200, 180), (312, 180), (340, 110), (172, 110)], fill=255)),
               (230, 190, 120), (120, 70, 25))
    im = pinta(im, lambda d: d.rounded_rectangle((176, 168, 336, 200), 14, fill=255), (200, 60, 50), (110, 20, 20))
    im = pinta(im, lambda d: d.ellipse((200, 260, 312, 372), fill=255), (255, 236, 150), (190, 120, 30))
    d = ImageDraw.Draw(im)
    d.text((236, 280), "Z", fill=(110, 60, 10, 255))
    d.line((240, 286, 272, 286), fill=(110, 60, 10, 255), width=10)
    d.line((272, 286, 240, 346), fill=(110, 60, 10, 255), width=10)
    d.line((240, 346, 272, 346), fill=(110, 60, 10, 255), width=10)
    return brilho(im, (255, 200, 80))


def bau():
    im = vazio()
    im = pinta(im, lambda d: d.rounded_rectangle((100, 230, 412, 420), 18, fill=255), (190, 110, 60), (90, 40, 15))
    im = pinta(im, lambda d: d.chord((100, 120, 412, 340), 180, 360, fill=255), (210, 130, 70), (110, 50, 20))
    for x in (150, 340):
        im = pinta(im, lambda d, x=x: d.rectangle((x - 18, 150, x + 18, 420), fill=255), OURO_C, OURO_E, BORDA, 7)
    im = pinta(im, lambda d: d.rectangle((100, 226, 412, 256), fill=255), OURO_C, OURO_E, BORDA, 7)
    im = pinta(im, lambda d: d.rounded_rectangle((226, 236, 286, 306), 10, fill=255), OURO_C, OURO_E, BORDA, 7)
    return brilho(im, (255, 170, 60))


def caos():
    im = vazio()
    # bigorna
    im = pinta(im, lambda d: d.polygon([(90, 250), (400, 250), (420, 290), (330, 300), (300, 360), (370, 420),
                                        (150, 420), (220, 360), (190, 300), (110, 290)], fill=255),
               (190, 200, 215), (60, 70, 90))
    # martelo por cima, inclinado
    im = pinta(im, lambda d: d.line((180, 230, 330, 90), fill=255, width=30), (150, 90, 45), (70, 35, 10))
    im = pinta(im, lambda d: d.polygon([(270, 60), (380, 160), (340, 200), (230, 100)], fill=255), OURO_C, OURO_E)
    return brilho(im, (255, 150, 60))


def evento():
    im = vazio()
    im = pinta(im, lambda d: d.ellipse((96, 96, 416, 416), fill=255), (255, 110, 90), (110, 0, 20))
    d = ImageDraw.Draw(im)
    for i in range(3):
        r = 130 - i * 40
        d.arc((256 - r, 256 - r, 256 + r, 256 + r), 30 + i * 70, 270 + i * 70, fill=(255, 220, 150, 255), width=16)
    im = pinta(im, lambda d: d.ellipse((226, 226, 286, 286), fill=255), (255, 250, 220), (230, 150, 60))
    return brilho(im, (255, 60, 40))


def guilda(cor_c=(90, 150, 255), cor_e=(20, 40, 120)):
    im = vazio()
    im = pinta(im, lambda d: d.line((150, 70, 150, 440), fill=255, width=26), OURO_C, OURO_E)
    im = pinta(im, lambda d: d.polygon([(164, 90), (400, 90), (350, 190), (400, 290), (164, 290)], fill=255), cor_c, cor_e)
    d = ImageDraw.Draw(im)
    estrela(d, (262, 190), 50, 22, (255, 230, 140, 255), (90, 50, 10, 255))
    im = pinta(im, lambda d: d.ellipse((128, 46, 172, 90), fill=255), OURO_C, OURO_E)
    return brilho(im, cor_c)


def guarda():
    im = vazio()
    esc = [(256, 70), (400, 120), (390, 290), (256, 440), (122, 290), (112, 120)]
    im = pinta(im, lambda d: d.polygon(esc, fill=255), OURO_C, OURO_E)
    mio = [(256, 110), (364, 146), (356, 280), (256, 396), (156, 280), (148, 146)]
    im = pinta(im, lambda d: d.polygon(mio, fill=255), (110, 160, 230), (20, 40, 110), BORDA, 7)
    im = pinta(im, lambda d: (d.rectangle((240, 130, 272, 370), fill=255), d.rectangle((170, 200, 342, 232), fill=255)),
               OURO_C, OURO_E, BORDA, 7)
    return brilho(im, (90, 160, 255))


def buff():
    im = vazio()
    # duas asas e a seta pra cima
    for s in (1, -1):
        im = pinta(im, lambda d, s=s: d.polygon([(256 + s * 30, 300), (256 + s * 190, 140), (256 + s * 170, 230),
                                                 (256 + s * 200, 250), (256 + s * 150, 320), (256 + s * 170, 340),
                                                 (256 + s * 60, 380)], fill=255), (230, 250, 255), (90, 160, 220))
    im = pinta(im, lambda d: d.polygon([(256, 80), (330, 190), (290, 190), (290, 400), (222, 400), (222, 190),
                                        (182, 190)], fill=255), (190, 255, 170), (30, 150, 60))
    return brilho(im, (120, 255, 150))


def conversa():
    im = vazio()
    im = pinta(im, lambda d: (d.rounded_rectangle((90, 110, 422, 340), 70, fill=255),
                              d.polygon([(170, 320), (250, 320), (150, 420)], fill=255)), (250, 250, 240), (170, 170, 160))
    d = ImageDraw.Draw(im)
    for x in (180, 256, 332):
        d.ellipse((x - 22, 203, x + 22, 247), fill=(70, 80, 100, 255))
    return brilho(im, (200, 230, 255), forca=110)


def exclamacao():
    im = vazio()
    im = pinta(im, lambda d: d.polygon([(206, 60), (306, 60), (286, 320), (226, 320)], fill=255),
               (255, 245, 150), (230, 150, 20), BORDA, 11)
    im = pinta(im, lambda d: d.ellipse((211, 350, 301, 440), fill=255), (255, 245, 150), (230, 150, 20), BORDA, 11)
    im = reflexo(im, (220, 70, 270, 200), 120)
    return brilho(im, (255, 210, 60), forca=190, raio=40)


def visto(aceso):
    im = vazio()
    pts = [(96, 250), (166, 190), (226, 270), (380, 70), (440, 130), (230, 410)]
    if aceso:
        im = pinta(im, lambda d: d.polygon(pts, fill=255), (255, 245, 150), (230, 150, 20), BORDA, 11)
        im = reflexo(im, (300, 90, 380, 170), 120)
        return brilho(im, (255, 210, 60), forca=200, raio=40)
    im = pinta(im, lambda d: d.polygon(pts, fill=255), (170, 170, 170), (90, 90, 90), (40, 40, 40, 255), 11)
    return im


def gravar(im, nome):
    os.makedirs(SAIDA, exist_ok=True)
    c = os.path.join(SAIDA, nome + ".png")
    sombra(im, 10, (0, 6), 140).resize((128, 128), Image.LANCZOS).save(c)
    print(c)


if __name__ == "__main__":
    if "--pil" not in sys.argv:
        sys.exit("Desde 12/11 estes icones saem do Meshy: ferramentas/icones/meshy_lote.py e meshy_aplicar.py "
                 "(este desenho a mao sobrescreveria; --pil forca).")
    gravar(pocao(), "pocao")
    gravar(armas(), "armas")
    gravar(magia(), "magia")
    gravar(loja(), "loja")
    gravar(bau(), "bau")
    gravar(caos(), "caos")
    gravar(evento(), "evento")
    gravar(guilda(), "guilda")
    gravar(guilda((255, 120, 90), (130, 20, 20)), "gens")
    gravar(guarda(), "guarda")
    gravar(buff(), "buff")
    gravar(conversa(), "conversa")
    gravar(exclamacao(), "quest_nova")
    gravar(visto(False), "quest_andando")
    gravar(visto(True), "quest_pronta")
