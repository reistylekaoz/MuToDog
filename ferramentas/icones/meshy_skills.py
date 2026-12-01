#!/usr/bin/env python3
"""Ícones de skill e de buff que faltavam, feitos no Meshy (13/11/2026, pedido do Murilo: "algumas skills da summoner
estão sem ícone, refaça do zero na meshy"). Cada um é uma arte de carta (3:4) no jeito dos ícones do MU: fundo pintado
de ponta a ponta, símbolo forte no meio. O recorte vai pra 80x112 (a célula 20x28 em 4x, igual à folha HD do rework)
e passa pelo mesmo acabamento do rework.py (nitidez, bloom, vinheta, reflexo, moldura ouro); o buff sai sem a moldura
ouro, como os buffs originais.

python3 ferramentas/icones/meshy_skills.py pedir [filtro]   -> ferramentas/hud/meshy/skill_<id>.png, buff_<id>.png
python3 ferramentas/icones/meshy_skills.py aplicar           -> godot/icones/skill/<id>.png e godot/icones/buff/<id>.png
python3 ferramentas/icones/meshy_skills.py folha <saida.png> -> folha de contato com id e nome

No jogo: HudMu.icone_skill e JanelaBuffs usam o avulso por id quando existe (res://icones/skill|buff/<id>.png).
O que já existe em ferramentas/hud/meshy não é pedido de novo (apague pra refazer). 3 créditos cada.
"""
import os
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageEnhance

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import rework  # noqa: E402
from meshy_lote import MESHY, pedir  # noqa: E402

GODOT = os.path.join(AQUI, "..", "..", "godot", "icones")

ESTILO = (". Fantasy MMORPG skill icon card art in the style of the classic MU Online skill icons: painterly digital "
          "illustration, the glowing colored background fills the entire image edge to edge, one bold readable "
          "silhouette in the center, full-bleed rectangular painting (not a round badge, not a medallion, not a circle, "
          "no white or empty corners), strong white highlights and magical glow, high contrast, saturated colors, "
          "simple composition readable at a very small size, no text, no letters, no numbers, no frame, no border, "
          "no UI")

# id -> (nome, tema)
SKILLS = {
    66: ("Force Wave", "a golden royal scepter thrusting forward and releasing a wide crescent shockwave of white and "
                       "gold energy, warm orange background"),
    214: ("Drain Life", "a stream of glowing red life essence being pulled out of a heart into an open clawed hand "
                        "wreathed in dark purple magic, deep crimson and violet background"),
    215: ("Chain Lightning", "a branching chain of blue-white lightning arcing and jumping between three glowing "
                             "orbs, deep electric blue background"),
    217: ("Damage Reflection", "a glowing violet crystal mirror shield with sharp red thorns bouncing back off its "
                               "surface, magenta and violet background"),
    218: ("Berserker", "a fierce screaming spectral face with glowing red eyes engulfed in dark purple and crimson "
                       "flames, dark magenta background"),
    219: ("Sleep", "a pale crescent moon with drifting swirls of soft purple sleep mist and tiny stars, deep night "
                   "blue background"),
    260: ("Killing Blow", "a powerful bare fist with a golden gauntlet punching forward, a bright orange impact burst "
                          "around the knuckles, fiery orange background"),
    261: ("Beast Uppercut", "a rising uppercut fist with the ghostly roaring head of a tiger spirit coming up with it, "
                            "red and orange background"),
    262: ("Chain Drive", "a flurry of many fast punching fists in a chain of glowing blue afterimages, deep blue "
                         "background"),
    263: ("Dark Side", "a shadowy martial artist dashing through enemies leaving black and purple slash trails, dark "
                       "purple background"),
    264: ("Dragon Roar", "the head of a roaring golden dragon spirit with a circular shockwave coming out of its jaws, "
                         "golden red background"),
    265: ("Dragon Slasher", "a fist thrust forward with a long coiling cyan dragon spirit lunging out of it, teal and "
                            "cyan background"),
    266: ("Ignore Defense", "an armored fist smashing straight through a steel shield that shatters into flying "
                            "fragments, crimson background"),
    267: ("Increase Health", "a glowing red heart with a powerful rising green healing aura and sparks of life energy "
                             "around it, emerald green background"),
    268: ("Increase Block", "two crossed muscular forearms with golden bracers forming a glowing protective barrier in "
                            "front of them, teal background"),
    269: ("Charge", "a martial artist rushing forward shoulder first inside a pointed cone of white and blue wind, "
                    "speed lines, sky blue background"),
    270: ("Phoenix Shot", "a blazing phoenix of fire with spread wings bursting up out of a punching fist, red and "
                          "orange background"),
}
BUFFS = {
    98: ("Watch", "a large glowing golden eye looking over two crossed swords of a duel arena, warm golden "
                  "background"),
    105: ("Ascension", "a winged warrior silhouette rising up inside a bright pillar of golden holy light, deep amber and orange "
                       "background with dark edges"),
    106: ("PK Penalty", "a red skull locked with heavy black chains in front of a broken swirling portal, dark red "
                        "background"),
    157: ("Fire", "roaring red and orange flames engulfing everything, burning embers, red background"),
    158: ("Frost", "sharp blue ice crystals and frozen frost spreading, cold icy blue and white background"),
    161: ("Bless", "a pair of white angel wings with a golden halo and sparkles of holy light, soft golden "
                   "background"),
    162: ("Weaken", "a broken sword snapped in half dripping with sickly green poison, murky green background"),
    163: ("Innovate", "a cracked shield covered in creeping purple curse runes, dark purple background"),
    164: ("Decrease Defense Rate", "a dented steel shield with a big glowing red arrow pointing down in front of it, "
                                   "dark red background"),
    165: ("Iron Defense", "a heavy iron tower shield glowing with a strong red and steel blue aura, steel grey "
                          "background"),
    166: ("Blood Howl", "a howling wolf head with blood red eyes and drops of blood, crimson background"),
    169: ("Penetrate Armor", "a spear point piercing straight through a steel plate armor breastplate with sparks, "
                             "orange and steel background"),
}
REPETE = {167: 166}   # o mesmo buff com outro número (Blood Howl)


def carta(nome):
    """Arte 3:4 do Meshy -> 80x112 (corta um pouco dos lados e do alto/baixo, o miolo fica)."""
    im = Image.open(os.path.join(MESHY, nome + ".png")).convert("RGB")
    W, H = im.size
    # 20:28 = 0,714; 3:4 = 0,75: corta dos lados, e 4% em volta pra tirar qualquer borda que a IA desenhe
    m = 0.04
    h = H * (1 - 2 * m)
    w = h * 20 / 28
    x0, y0 = (W - w) / 2, H * m
    im = im.crop((int(x0), int(y0), int(x0 + w), int(y0 + h)))
    return im.resize((rework.W, rework.H), Image.LANCZOS)


def acabamento(im, ouro=True):
    a = np.asarray(im).astype(float)
    if ouro:
        return np.clip(rework.trabalha(a), 0, 255).astype(np.uint8)
    # buff: o mesmo tratamento, sem a moldura ouro (só um fio escuro, como os buffs originais)
    guarda = rework.moldura
    rework.moldura = lambda x: x
    try:
        a = rework.trabalha(a)
    finally:
        rework.moldura = guarda
    a[[0, -1], :] = a[[0, -1], :] * 0.35
    a[:, [0, -1]] = a[:, [0, -1]] * 0.35
    return np.clip(a, 0, 255).astype(np.uint8)


def grava(arr, *partes):
    c = os.path.join(GODOT, *partes)
    os.makedirs(os.path.dirname(c), exist_ok=True)
    Image.fromarray(arr).save(c)
    print(os.path.relpath(c, GODOT))


def todos():
    return [("skill_%d" % i, n, t) for i, (n, t) in SKILLS.items()] + \
           [("buff_%d" % i, n, t) for i, (n, t) in BUFFS.items()]


def folha(saida):
    itens = [("skill", i, n) for i, (n, _) in SKILLS.items()] + [("buff", i, n) for i, (n, _) in BUFFS.items()] + \
            [("buff", i, BUFFS[b][0]) for i, b in REPETE.items()]
    col, cw, ch = 8, 200, 330
    lin = (len(itens) + col - 1) // col
    out = Image.new("RGB", (col * cw, lin * ch + 40), (14, 18, 28))
    d = ImageDraw.Draw(out)
    try:
        f = ImageFont.truetype("DejaVuSans-Bold.ttf", 16)
        f2 = ImageFont.truetype("DejaVuSans.ttf", 14)
    except OSError:
        f = f2 = ImageFont.load_default()
    d.text((10, 10), "MU estudo: ícones novos do Meshy (13/11/2026) · tamanho 2x e tamanho do jogo", fill=(244, 226, 170),
           font=f)
    for k, (tipo, i, n) in enumerate(itens):
        x, y = (k % col) * cw, 40 + (k // col) * ch
        ic = Image.open(os.path.join(GODOT, tipo, "%d.png" % i)).convert("RGBA")
        out.paste(ic.resize((160, 224), Image.LANCZOS), (x + 10, y + 4), ic.resize((160, 224), Image.LANCZOS))
        peq = ic.resize((20, 28) if tipo == "skill" else (15, 21), Image.LANCZOS)
        out.paste(peq, (x + 172, y + 200), peq)
        d.text((x + 10, y + 236), "%s %d" % (tipo, i), fill=(120, 191, 255), font=f)
        d.text((x + 10, y + 258), n, fill=(232, 236, 244), font=f2)
    out.save(saida)
    print(saida)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "pedir":
        filtro = sys.argv[2] if len(sys.argv) > 2 else ""
        lista = [(nome, t + ESTILO, "3:4") for nome, _, t in todos() if filtro in nome]
        with ThreadPoolExecutor(6) as ex:
            for linha in ex.map(lambda t: pedir(*t), lista):
                print(linha, flush=True)
    elif cmd == "aplicar":
        for i in SKILLS:
            grava(acabamento(carta("skill_%d" % i)), "skill", "%d.png" % i)
        for i in BUFFS:
            grava(acabamento(carta("buff_%d" % i), ouro=False), "buff", "%d.png" % i)
        for i, b in REPETE.items():
            grava(np.asarray(Image.open(os.path.join(GODOT, "buff", "%d.png" % b))), "buff", "%d.png" % i)
    elif cmd == "folha":
        folha(sys.argv[2])
    else:
        print(__doc__)
