#!/usr/bin/env python3
"""Lote de imagens no Meshy (12/11/2026, pedido do Murilo: "sempre que for fazer algum icone, faça no meshy"):
ícones da alma, dos NPCs, do GS e da coleção, e a arte da janela da alma (fundo, cartas, aro e cadeado).
Cada um vai pro hud/meshy_imagem.py (chave em ~/casa/trabalho/.segredos/meshy), 6 de cada vez; o que já existe em
ferramentas/hud/meshy/<nome>.png não é pedido de novo (apague pra refazer).

python3 ferramentas/icones/meshy_lote.py [filtro]   -> ferramentas/hud/meshy/<nome>.png
Depois: python3 ferramentas/icones/meshy_aplicar.py (recorta e grava no godot/icones).
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

AQUI = os.path.dirname(os.path.abspath(__file__))
MESHY = os.path.join(AQUI, "..", "hud", "meshy")
GERA = os.path.join(AQUI, "..", "hud", "meshy_imagem.py")

ICONE = (", fantasy MMORPG style like MU Online, polished 3D render, rich materials, dramatic rim light, centered, "
         "fills the frame, isolated on pure black background, no text, no letters, no frame, no border")
MEDALHA = "Game interface skill emblem: a round medallion with a thick ornate antique gold rim and a glossy %s enamel center, bearing %s in raised polished gold"
VERMELHO, AZUL, VERDE, OURO = "deep crimson red", "deep sapphire blue", "deep emerald green", "dark amber"

LOTE = {
    # alma: um medalhão por elemento, na cor da árvore
    "alma_0": MEDALHA % (VERMELHO, "a long sword pointing up"),
    "alma_1": MEDALHA % (VERMELHO, "a radiant eight-pointed star bursting with bright green light"),
    "alma_2": MEDALHA % (VERMELHO, "a jagged lightning bolt crackling with white energy"),
    "alma_3": MEDALHA % (VERMELHO, "a horned demon skull pierced by an arrow"),
    "alma_4": MEDALHA % (AZUL, "a knight kite shield"),
    "alma_5": MEDALHA % (AZUL, "a round shield covered in sharp metal spikes"),
    "alma_6": MEDALHA % (AZUL, "a glowing red heart-shaped crystal"),
    "alma_7": MEDALHA % (AZUL, "a heavy plate armor breastplate"),
    "alma_8": MEDALHA % (VERDE, "a small shield blocking a green star"),
    "alma_9": MEDALHA % (VERDE, "a small shield breaking a lightning bolt in two"),
    "alma_10": MEDALHA % (VERDE, "a translucent glowing magic barrier dome"),
    "alma_11": MEDALHA % (VERDE, "four small glowing orbs arranged in a cross"),
    "alma_12": MEDALHA % (OURO, "a stack of shining gold coins"),
    "alma_13": MEDALHA % (OURO, "an open ancient glowing tome"),
    "alma_14": MEDALHA % (OURO, "a winged royal crown"),
    "alma_15": MEDALHA % (OURO, "a red healing droplet with a small cross of light"),
    "menu_alma": "Game interface icon of a bright blue soul flame floating inside a crystal orb held by golden claws",
    # NPCs: o símbolo solto, sem medalhão (fica em cima da cabeça e no minimapa)
    "npc_pocao": "Game interface icon of a round glass bottle of glowing red health potion with a cork",
    "npc_armas": "Game interface icon of two crossed steel longswords with golden hilts",
    "npc_magia": "Game interface icon of a glowing purple magic orb on top of an ornate golden staff head",
    "npc_loja": "Game interface icon of a leather coin pouch spilling shiny gold coins",
    "npc_bau": "Game interface icon of a closed wooden treasure chest with gold bands and a lock",
    "npc_caos": "Game interface icon of a blacksmith anvil with a hammer and swirling purple chaos energy",
    "npc_evento": "Game interface icon of a swirling red and orange magic portal ring",
    "npc_guilda": "Game interface icon of a blue heraldic banner flag with a golden star on a golden pole",
    "npc_gens": "Game interface icon of a red war banner flag with crossed spears",
    "npc_guarda": "Game interface icon of a single steel knight helmet with a blue plume, floating alone, no circle, no disc, no badge behind it",
    "npc_buff": "Game interface icon of a pair of white feathered angel wings with a soft green glow",
    "npc_conversa": "Game interface icon of a white rounded speech bubble with three small dark dots inside",
    "npc_quest_nova": "Game interface icon of a big glossy golden exclamation mark glowing",
    "npc_quest_pronta": "Game interface icon of a big glossy golden check mark glowing",
    # barra da HUD: agenda dos eventos e reset
    "hud_agenda": "Game interface icon of an ornate golden calendar page with a red bookmark and a small golden bell",
    "hud_reset": "Game interface icon of two glowing blue circular arrows chasing each other around a bright blue gem",
    "hud_grand_reset": "Game interface icon of two glowing golden circular arrows around a radiant golden crown with a red gem",
    # buffs do canto: GS e coleção
    "buff_gs": "Game interface icon of a golden power gauge dial with the needle at maximum and a small crown on top",
    "buff_colecao": "Game interface icon of a golden armor chestplate on a small display stand with sparkles",
}
# arte sem fundo preto (o fundo é a própria arte)
ARTE = {
    "alma_fundo": ("Background art for a game window: a dark mystical sanctuary hall with four tall glowing soul crystals, "
                   "ethereal blue mist, stone floor with runes, fantasy MMORPG MU Online style, dark and moody, darker in the "
                   "middle, no characters, no text, no frame", "4:3"),
    "alma_carta_0": ("Tall vertical card background for a game interface, dark crimson red theme, ancient carved stone with "
                     "faint glowing red runes and embers, dark vignette, fantasy MMORPG MU Online style, no text, no frame, "
                     "no border, no object in the middle", "9:16"),
    "alma_carta_1": ("Tall vertical card background for a game interface, dark sapphire blue theme, ancient carved stone with "
                     "faint glowing blue runes and frost, dark vignette, fantasy MMORPG MU Online style, no text, no frame, "
                     "no border, no object in the middle", "9:16"),
    "alma_carta_2": ("Tall vertical card background for a game interface, dark emerald green theme, ancient carved stone with "
                     "faint glowing green runes and leaves of light, dark vignette, fantasy MMORPG MU Online style, no text, "
                     "no frame, no border, no object in the middle", "9:16"),
    "alma_carta_3": ("Tall vertical card background for a game interface, dark amber gold theme, ancient carved stone with "
                     "faint glowing golden runes and dust, dark vignette, fantasy MMORPG MU Online style, no text, no frame, "
                     "no border, no object in the middle", "9:16"),
    "alma_aro": ("Game interface asset: an empty round ornate antique gold ring frame with small gems, thick filigree, "
                 "the inside of the ring is empty pure black, front view, centered, isolated on pure black background, "
                 "no text", "1:1"),
    "alma_cadeado": ("Game interface icon of a small closed antique iron padlock with gold details" + ICONE, "1:1"),
}


def pedir(nome, prompt, prop):
    if os.path.exists(os.path.join(MESHY, nome + ".png")):
        return nome + " ja existe"
    r = subprocess.run([sys.executable, GERA, nome, prompt, prop], capture_output=True, text=True)
    return (r.stdout + r.stderr).strip()


if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    tudo = [(n, p + ICONE, "1:1") for n, p in LOTE.items()] + [(n, p, a) for n, (p, a) in ARTE.items()]
    tudo = [t for t in tudo if filtro in t[0]]
    with ThreadPoolExecutor(6) as ex:
        for linha in ex.map(lambda t: pedir(*t), tudo):
            print(linha, flush=True)
