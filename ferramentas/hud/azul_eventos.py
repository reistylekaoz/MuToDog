# Arte propria das telas de evento, castelo e loja de cash no azul do padrao (ESTILO_HUD.md, 09/11).
# Pinta so o metal, a pedra e o ouro das molduras (pouca cor, ou o tom de ouro/marrom) numa escala do
# fundo #0b111b ao acento #78bfff pela luz de cada ponto; vermelho, verde, azul e roxo (icones, times,
# numeros) ficam como estao. Sai em godot/dados/hud/janela/<pasta>/<arquivo>.png com o mesmo tamanho,
# e o HudMu.peca() troca sozinho. Uso: python3 ferramentas/hud/azul_eventos.py
# 14/11: o padrao virou o Tema 3 Obsidiana e prata: `python3 ferramentas/hud/azul_eventos.py 3` pinta na escala
# obsidiana -> prata (acento cobalto so no brilho) e grava em dados/hud/tema3/<pasta>/ (sem argumento: o azul antigo).
import os
import sys
import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'dados', 'hud')
PECAS = {
    '': ['bc_tempo', 'msg_separa'],
    'templo': ['Bt_clearness_illusion', 'barra_fundo', 'btn_mini', 'ctgametimeframe', 'ctminmapframe', 'ctscoreleft',
               'ctscoreright', 'ctskillframe', 'ctskilldown', 'ctskillup', 'msg_titulo'],
    'doppel': ['double_back'],
    'kanturu': ['msg_fundo', 'info'],
    'crywolf': ['bar', 'in_main', 'in_main2', 'rank_exp', 'rank_rank', 'rank_tabela', 't_main'],
    'castelo': ['aba', 'botao', 'botao_grande', 'linha', 'mm_alfa', 'mm_comando', 'mm_grupo', 'mm_moldura', 'mm_skill',
                'mm_tempo', 'seta_baixo', 'seta_cima', 'skill_baixo', 'skill_cima', 'tabela_b', 'tabela_bd',
                'tabela_be', 'tabela_c', 'tabela_cd', 'tabela_ce', 'tabela_d', 'tabela_e', 'zen'],
    'loja': ['aba_deposito', 'aba_presente', 'aba_zona', 'bt', 'bt_atualizar', 'bt_cash', 'bt_categoria', 'bt_presente',
             'caixa_info', 'caixa_info_presente', 'caixa_pacote', 'caixa_presente', 'caixa_texto', 'caixa_variante',
             'deco_centro', 'deco_pe', 'dep_dir', 'dep_esq', 'dep_pag', 'fundo', 'msg_baixo', 'msg_dir', 'msg_esq',
             'msg_fundo', 'msg_topo', 'pag_dir', 'pag_esq'],
}
# luz -> cor (fundo, painel, ferro, acento, brilho)
ESCALA = [(0.0, (5, 8, 14)), (0.18, (11, 17, 27)), (0.35, (21, 32, 49)), (0.6, (58, 84, 120)), (0.82, (120, 191, 255)),
          (1.0, (220, 238, 255))]


TEMA3 = '3' in sys.argv[1:]
if TEMA3:
    # obsidiana (#04060a, #080a0e), ferro escuro, prata (#3e4652 -> #aab3c0) e o branco frio do texto
    ESCALA = [(0.0, (4, 6, 10)), (0.18, (9, 11, 15)), (0.35, (24, 28, 35)), (0.6, (72, 80, 94)), (0.82, (170, 179, 193)),
              (1.0, (233, 237, 243))]
DESTINO = 'tema3' if TEMA3 else 'janela'


def escala(l):
    xs = [p[0] for p in ESCALA]
    return np.stack([np.interp(l, xs, [p[1][k] for p in ESCALA]) for k in range(3)], -1)


def azul(img):
    a = np.asarray(img.convert('RGBA'), dtype=np.float32) / 255.0
    rgb = a[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # matiz em graus
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    ouro = (h >= 18) & (h <= 62) & (sat < 0.62)   # ouro vivo (moeda, time laranja) fica
    pinta = (sat < 0.3) | ouro
    luz = 0.3 * r + 0.59 * g + 0.11 * b
    nova = escala(np.clip(luz * 1.15, 0, 1)) / 255.0
    out = rgb.copy()
    out[pinta] = nova[pinta]
    return Image.fromarray((np.concatenate([out, a[..., 3:]], -1) * 255).round().astype(np.uint8))


for pasta, nomes in PECAS.items():
    os.makedirs(os.path.join(RAIZ, DESTINO, pasta), exist_ok=True)
    for n in nomes:
        f = os.path.join(RAIZ, pasta, n + '.png')
        if not os.path.exists(f):
            print('falta', f)
            continue
        azul(Image.open(f)).save(os.path.join(RAIZ, DESTINO, pasta, n + '.png'))
print('ok', sum(len(v) for v in PECAS.values()))
