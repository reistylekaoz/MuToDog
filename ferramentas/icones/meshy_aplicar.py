#!/usr/bin/env python3
"""Aplica o lote do Meshy (meshy_lote.py) no jogo, 12/11/2026. Fundo: só o preto ligado à borda vira transparente
(as partes escuras de dentro do ícone ficam), com a borda suave pelo brilho do halo. Recorta, centraliza e grava.

python3 ferramentas/icones/meshy_aplicar.py
  alma_<i>         -> godot/icones/alma/<i>.png (128)
  menu_alma        -> godot/icones/menu/alma.png (128)
  npc_<tipo>       -> godot/icones/npc/<tipo>.png (128); quest_andando sai do quest_pronta, cinza e apagado
  hud_agenda/reset/grand_reset -> godot/icones/hud/<x>.png (128)
  buff_gs/colecao  -> godot/icones/hud/buff_<x>.png (104x144, no ladrilho dos buffs, "GS" no do GS)
  alma_aro, alma_cadeado -> godot/icones/alma/aro.png e cadeado.png
  alma_fundo, alma_carta_<a> -> godot/icones/alma/fundo.jpg (640x468) e carta_<a>.jpg (miolo, 264x626)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from icones_hud import BH, BW, ladrilho, letreiro, sombra  # noqa: E402

MESHY = os.path.join(AQUI, "..", "hud", "meshy")
GODOT = os.path.join(AQUI, "..", "..", "godot", "icones")


def sem_fundo(nome, limiar=0.07, todo_preto=False):
    """todo_preto: o preto de dentro (miolo do aro, buraco do cadeado) também some."""
    a = np.asarray(Image.open(os.path.join(MESHY, nome + ".png")).convert("RGB")).astype(np.float32) / 255
    h, w = a.shape[:2]
    escuro = (a.max(2) < limiar).astype(np.uint8) * 255
    m = Image.new("L", (w + 2, h + 2), 255)
    m.paste(Image.fromarray(escuro), (1, 1))
    ImageDraw.floodfill(m, (0, 0), 128)
    fundo = np.asarray(m)[1:-1, 1:-1] == 128
    if todo_preto:
        fundo |= escuro > 0
    # no fundo, o alfa segue o brilho (halo e brilho somem suave); fora dele, opaco
    br = np.clip((a.max(2) - 0.02) / 0.12, 0, 1)
    al = np.where(fundo, br, 1.0)
    cor = np.where(fundo[..., None], np.clip(a / np.maximum(al[..., None], 1e-3), 0, 1), a)
    img = Image.fromarray((np.dstack([cor, al]) * 255).astype(np.uint8))
    bb = img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    return img.crop(bb)


def quadrado(img, lado=128, folga=1.06):
    q = int(max(img.size) * folga)
    c = Image.new("RGBA", (q, q))
    c.paste(img, ((q - img.width) // 2, (q - img.height) // 2))
    return c.resize((lado, lado), Image.LANCZOS)


def grava(img, *partes):
    c = os.path.join(GODOT, *partes)
    os.makedirs(os.path.dirname(c), exist_ok=True)
    img.save(c, quality=90) if c.endswith(".jpg") else img.save(c)
    print(os.path.relpath(c, GODOT))


def buff(nome, cor_c, cor_e, texto=None):
    im = ladrilho(cor_c, cor_e)
    ic = sem_fundo(nome)
    caixa = int(BW * 0.78) if texto else int(BW * 0.86)
    ic = quadrado(ic, caixa, 1.0)
    im.alpha_composite(ic, ((BW - caixa) // 2, int(BH * (0.10 if texto else 0.16))))
    if texto:
        im = letreiro(im, texto, 380, 150, (255, 222, 120, 255))
    im = sombra(im, 10, (0, 6), 140)
    return im.resize((104, 144), Image.LANCZOS)


def miolo(nome, w, h, corte):
    im = Image.open(os.path.join(MESHY, nome + ".png")).convert("RGB")
    W, H = im.size
    x0, y0 = int(W * corte[0]), int(H * corte[1])
    im = im.crop((x0, y0, W - x0, H - y0))
    # enche (w, h) sem deformar
    s = max(w / im.width, h / im.height)
    im = im.resize((int(im.width * s + 1), int(im.height * s + 1)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


if __name__ == "__main__":
    for i in range(16):
        grava(quadrado(sem_fundo("alma_%d" % i)), "alma", "%d.png" % i)
    grava(quadrado(sem_fundo("menu_alma")), "menu", "alma.png")
    grava(quadrado(sem_fundo("alma_aro", todo_preto=True), 256, 1.0), "alma", "aro.png")
    grava(quadrado(sem_fundo("alma_cadeado", todo_preto=True)), "alma", "cadeado.png")
    for t in ("pocao", "armas", "magia", "loja", "bau", "caos", "evento", "guilda", "gens", "guarda", "buff",
              "conversa", "quest_nova", "quest_pronta"):
        grava(quadrado(sem_fundo("npc_" + t)), "npc", t + ".png")
    q = quadrado(sem_fundo("npc_quest_pronta"))
    cinza = ImageEnhance.Brightness(ImageEnhance.Color(q).enhance(0.0)).enhance(0.62)
    cinza.putalpha(q.getchannel("A").point(lambda v: int(v * 0.9)))
    grava(cinza, "npc", "quest_andando.png")
    for n in ("agenda", "reset", "grand_reset"):
        grava(quadrado(sem_fundo("hud_" + n)), "hud", n + ".png")
    grava(buff("buff_gs", (120, 40, 20), (30, 8, 4), "GS"), "hud", "buff_gs.png")
    grava(buff("buff_colecao", (60, 50, 150), (12, 8, 50)), "hud", "buff_colecao.png")
    grava(miolo("alma_fundo", 640, 468, (0, 0)), "alma", "fundo.jpg")
    for a in range(4):
        grava(miolo("alma_carta_%d" % a, 264, 626, (0.2, 0.14)), "alma", "carta_%d.jpg" % a)
