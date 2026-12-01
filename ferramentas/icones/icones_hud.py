#!/usr/bin/env python3
"""Ícones da barra da HUD (12/11): agenda (calendário) e reset / grand reset, no jeito dos ícones do menu
(metal dourado com brilho, icones/menu). Desenho em 512 px e reduz pra 128 (borda lisa).

python3 ferramentas/icones/icones_hud.py   -> godot/icones/hud/agenda.png, reset.png, grand_reset.png

Buffs da fila de baixo (12/11, pedido do Murilo: "faça os icones do GS e do Buff de collection"): buff_gs.png
(escudo de ouro com a gema e "GS") e buff_colecao.png (peitoral de ouro com a estrela do set completo), em pé no
formato dos buffs do jogo (13x18 na tela de 640), desenhados em 416x576 e reduzidos pra 104x144.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(AQUI, "godot", "icones", "hud")
G = 512


def gradiente(w, h, cima, baixo):
    """Imagem RGBA com degradê vertical."""
    im = Image.new("RGBA", (w, h))
    px = im.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(cima[i] + (baixo[i] - cima[i]) * t) for i in range(3)) + (255,)
        for x in range(w):
            px[x, y] = c
    return im


def com_mascara(base, mascara):
    out = Image.new("RGBA", base.size, (0, 0, 0, 0))
    out.paste(base, (0, 0), mascara)
    return out


def sombra(im, raio=14, desloca=(0, 10), forca=170):
    a = im.split()[3].filter(ImageFilter.GaussianBlur(raio))
    s = Image.new("RGBA", im.size, (0, 0, 0, 0))
    s.putalpha(a.point(lambda v: v * forca // 255))
    fundo = Image.new("RGBA", im.size, (0, 0, 0, 0))
    fundo.paste(s, desloca, s)
    return Image.alpha_composite(fundo, im)


OURO_C = (255, 236, 170)
OURO_M = (214, 160, 70)
OURO_E = (120, 74, 24)


def ouro(w, h):
    return gradiente(w, h, OURO_C, OURO_E)


def agenda():
    im = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    # moldura de ouro
    m = Image.new("L", (G, G), 0)
    ImageDraw.Draw(m).rounded_rectangle((70, 92, 442, 452), 46, fill=255)
    im = Image.alpha_composite(im, com_mascara(ouro(G, G), m))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((70, 92, 442, 452), 46, outline=(90, 52, 14, 255), width=6)
    # faixa de cima, vermelha
    m = Image.new("L", (G, G), 0)
    ImageDraw.Draw(m).rounded_rectangle((92, 112, 420, 212), 30, fill=255)
    im = Image.alpha_composite(im, com_mascara(gradiente(G, G, (236, 84, 70), (120, 20, 24)), m))
    # folha creme
    m = Image.new("L", (G, G), 0)
    ImageDraw.Draw(m).rounded_rectangle((92, 200, 420, 430), 24, fill=255)
    im = Image.alpha_composite(im, com_mascara(gradiente(G, G, (255, 250, 232), (222, 204, 166)), m))
    d = ImageDraw.Draw(im)
    d.line((92, 204, 420, 204), fill=(110, 30, 26, 255), width=6)
    # grade dos dias: 4 x 3, um dia marcado
    for lin in range(3):
        for col in range(4):
            x0, y0 = 122 + col * 72, 228 + lin * 64
            caixa = (x0, y0, x0 + 52, y0 + 44)
            if (lin, col) == (1, 2):
                d.rounded_rectangle(caixa, 10, fill=(214, 52, 44, 255), outline=(120, 20, 20, 255), width=4)
                d.line((x0 + 12, y0 + 24, x0 + 22, y0 + 34), fill=(255, 245, 220, 255), width=7)
                d.line((x0 + 22, y0 + 34, x0 + 42, y0 + 10), fill=(255, 245, 220, 255), width=7)
            else:
                d.rounded_rectangle(caixa, 10, fill=(196, 180, 146, 255))
    # argolas de ouro no topo
    for x in (176, 336):
        m = Image.new("L", (G, G), 0)
        ImageDraw.Draw(m).rounded_rectangle((x - 20, 56, x + 20, 156), 20, fill=255)
        im = Image.alpha_composite(im, com_mascara(gradiente(G, G, (255, 244, 200), (140, 90, 30)), m))
        d = ImageDraw.Draw(im)
        d.rounded_rectangle((x - 20, 56, x + 20, 156), 20, outline=(90, 52, 14, 255), width=5)
        d.ellipse((x - 8, 132, x + 8, 148), fill=(60, 14, 14, 255))
    # brilho na quina de cima
    b = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    ImageDraw.Draw(b).ellipse((80, 96, 300, 170), fill=(255, 255, 255, 60))
    im = Image.alpha_composite(im, b.filter(ImageFilter.GaussianBlur(18)))
    return sombra(im)


def seta_circular(im, centro, raio, grossura, ini, fim, cor_c, cor_e):
    """Arco grosso de ouro de ini a fim (graus) com a ponta de seta no fim."""
    cx, cy = centro
    m = Image.new("L", (G, G), 0)
    dm = ImageDraw.Draw(m)
    dm.arc((cx - raio, cy - raio, cx + raio, cy + raio), ini, fim, fill=255, width=grossura)
    # ponta: triângulo na tangente do fim
    a = math.radians(fim)
    px, py = cx + (raio - grossura / 2) * math.cos(a), cy + (raio - grossura / 2) * math.sin(a)
    tx, ty = -math.sin(a), math.cos(a)        # tangente (sentido horário em tela)
    nx, ny = math.cos(a), math.sin(a)
    L, W = grossura * 1.25, grossura * 1.15
    dm.polygon([(px + tx * L, py + ty * L), (px + nx * W - tx * 4, py + ny * W - ty * 4),
                (px - nx * W - tx * 4, py - ny * W - ty * 4)], fill=255)
    im2 = Image.alpha_composite(im, com_mascara(gradiente(G, G, cor_c, cor_e), m))
    borda = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(5))
    linha = Image.new("RGBA", (G, G), (80, 46, 12, 255))
    return Image.alpha_composite(im2, com_mascara(linha, borda))


def estrela(d, c, r1, r2, cor, borda):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = r1 if i % 2 == 0 else r2
        pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    d.polygon(pts, fill=cor, outline=borda, width=6)


def reset(grand):
    im = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    c = (256, 262)
    # disco azul de fundo com brilho
    m = Image.new("L", (G, G), 0)
    ImageDraw.Draw(m).ellipse((96, 102, 416, 422), fill=255)
    fundo = gradiente(G, G, (70, 170, 240), (10, 30, 80)) if not grand else gradiente(G, G, (150, 110, 250), (30, 12, 80))
    im = Image.alpha_composite(im, com_mascara(fundo, m))
    halo = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((160, 150, 352, 300), fill=(255, 255, 255, 70))
    im = Image.alpha_composite(im, halo.filter(ImageFilter.GaussianBlur(26)))
    # duas setas de ouro em volta
    im = seta_circular(im, c, 190, 52, 200, 330, OURO_C, OURO_E)
    im = seta_circular(im, c, 190, 52, 20, 150, OURO_C, OURO_E)
    d = ImageDraw.Draw(im)
    if grand:
        estrela(d, c, 92, 40, (255, 222, 110, 255), (110, 66, 14, 255))
    else:
        # gema no meio
        m = Image.new("L", (G, G), 0)
        ImageDraw.Draw(m).polygon([(256, 186), (318, 262), (256, 338), (194, 262)], fill=255)
        im = Image.alpha_composite(im, com_mascara(gradiente(G, G, (210, 250, 255), (30, 140, 220)), m))
        d = ImageDraw.Draw(im)
        d.polygon([(256, 186), (318, 262), (256, 338), (194, 262)], outline=(20, 60, 120, 255), width=6)
        d.polygon([(256, 196), (290, 262), (256, 262)], fill=(255, 255, 255, 120))
    return sombra(im)


BW, BH = 416, 576
FONTE = os.path.join(AQUI, "godot", "fontes", "Cinzel.ttf")


def ladrilho(cima, baixo):
    """Fundo do buff: placa escura com degradê, moldura de ouro e brilho no alto."""
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    m = Image.new("L", (BW, BH), 0)
    ImageDraw.Draw(m).rounded_rectangle((6, 6, BW - 6, BH - 6), 44, fill=255)
    im = Image.alpha_composite(im, com_mascara(gradiente(BW, BH, OURO_C, OURO_E), m))
    m = Image.new("L", (BW, BH), 0)
    ImageDraw.Draw(m).rounded_rectangle((34, 34, BW - 34, BH - 34), 26, fill=255)
    im = Image.alpha_composite(im, com_mascara(gradiente(BW, BH, cima, baixo), m))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((6, 6, BW - 6, BH - 6), 44, outline=(70, 40, 10, 255), width=8)
    d.rounded_rectangle((34, 34, BW - 34, BH - 34), 26, outline=(60, 34, 8, 255), width=6)
    halo = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((70, 90, BW - 70, 330), fill=(255, 255, 255, 60))
    return Image.alpha_composite(im, halo.filter(ImageFilter.GaussianBlur(40)))


def forma_ouro(im, desenha, cima=OURO_C, baixo=OURO_E, borda=(70, 40, 10, 255), largura=7):
    """Pinta a forma (desenha(ImageDraw) na máscara) com ouro em degradê e contorno escuro."""
    m = Image.new("L", (BW, BH), 0)
    desenha(ImageDraw.Draw(m))
    im = Image.alpha_composite(im, com_mascara(gradiente(BW, BH, cima, baixo), m))
    b = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(largura))
    return Image.alpha_composite(im, com_mascara(Image.new("RGBA", (BW, BH), borda), b))


def letreiro(im, texto, y, tam, cor):
    from PIL import ImageFont
    f = ImageFont.truetype(FONTE, tam)
    try:
        f.set_variation_by_name("Bold")
    except Exception:
        pass
    d = ImageDraw.Draw(im)
    w = d.textlength(texto, font=f)
    d.text(((BW - w) / 2, y), texto, font=f, fill=cor, stroke_width=10, stroke_fill=(20, 10, 2, 255))
    return im


def buff_gs():
    im = ladrilho((120, 40, 20), (30, 8, 4))
    # escudo de ouro
    esc = [(208, 74), (340, 118), (330, 270), (208, 372), (86, 270), (76, 118)]
    im = forma_ouro(im, lambda d: d.polygon(esc, fill=255))
    # miolo vermelho do escudo
    mio = [(208, 108), (308, 142), (300, 258), (208, 334), (116, 258), (108, 142)]
    im = forma_ouro(im, lambda d: d.polygon(mio, fill=255), (220, 60, 40), (90, 10, 10), (60, 14, 8, 255), 5)
    # gema azul no centro
    gema = [(208, 150), (254, 214), (208, 286), (162, 214)]
    im = forma_ouro(im, lambda d: d.polygon(gema, fill=255), (210, 250, 255), (30, 120, 220), (16, 50, 110, 255), 5)
    d = ImageDraw.Draw(im)
    d.polygon([(208, 160), (238, 214), (208, 214)], fill=(255, 255, 255, 140))
    im = letreiro(im, "GS", 380, 150, (255, 222, 120, 255))
    return sombra(im, 10, (0, 6), 140)


def buff_colecao():
    im = ladrilho((60, 50, 150), (12, 8, 50))
    # peitoral de ouro: ombreiras, peito e cintura
    def peitoral(d):
        d.polygon([(110, 120), (170, 100), (208, 130), (246, 100), (306, 120), (340, 190), (300, 214),
                   (290, 360), (208, 392), (126, 360), (116, 214), (76, 190)], fill=255)
    im = forma_ouro(im, peitoral)
    d = ImageDraw.Draw(im)
    d.line((208, 140, 208, 380), fill=(110, 66, 16, 255), width=6)
    d.arc((126, 210, 290, 300), 20, 160, fill=(110, 66, 16, 255), width=6)
    d.line((140, 330, 276, 330), fill=(110, 66, 16, 255), width=6)
    # estrela do set completo
    estrela(d, (208, 228), 70, 30, (150, 240, 255, 255), (16, 60, 120, 255))
    halo = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((150, 170, 266, 286), fill=(160, 240, 255, 90))
    im = Image.alpha_composite(im, halo.filter(ImageFilter.GaussianBlur(20)))
    # três quadradinhos embaixo: as peças juntas
    d = ImageDraw.Draw(im)
    for i, x in enumerate((122, 186, 250)):
        d.rounded_rectangle((x, 430, x + 44, 474), 10, fill=(255, 222, 120, 255), outline=(60, 34, 8, 255), width=6)
    return sombra(im, 10, (0, 6), 140)


def gravar_buff(im, nome):
    c = os.path.join(SAIDA, nome)
    im.resize((104, 144), Image.LANCZOS).save(c)
    print(c)


def gravar(im, nome):
    os.makedirs(SAIDA, exist_ok=True)
    c = os.path.join(SAIDA, nome)
    im.resize((128, 128), Image.LANCZOS).save(c)
    print(c)


if __name__ == "__main__":
    if "--pil" not in sys.argv:
        sys.exit("Desde 12/11 estes icones saem do Meshy: ferramentas/icones/meshy_lote.py e meshy_aplicar.py "
                 "(este desenho a mao sobrescreveria; --pil forca).")
    gravar(agenda(), "agenda.png")
    gravar(reset(False), "reset.png")
    gravar(reset(True), "grand_reset.png")
    gravar_buff(buff_gs(), "buff_gs.png")
    gravar_buff(buff_colecao(), "buff_colecao.png")
