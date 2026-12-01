#!/usr/bin/env python3
"""Chao claro da Lorencia no jeito do MuDream (06/11/2026, pedido do Murilo: "faz a troca de textura do chao").

Gera godot/dados/mundo1/dream/tiles/<N>.png (512x512, sem emenda), que o mundo.gd usa no lugar de
dados/mundo1/tiles/<N>.png quando o VisualDream vale (?visual=classico volta o original):
  3 TileGround02 (laje da praca, repete 2 = 2x2 tiles por textura): lajes de marmore creme (LAJES = 1: uma laje de 2x2 tiles),
    rejunte fino, veios e um tom por laje (LAJES). Desenhada do zero (ruido periodico), nada copiado.
  2 TileGround01 (pedrinhas das trilhas) e 4 TileGround03 (piso entalhado): a textura original do MU
    (ou a HD de dados/hd, se existir) recolorida pra pedra clara, mantendo o desenho.
O chao do MU multiplica a textura pela luz pintada x brilho (2,0): por isso o albedo fica na faixa
0,40 a 0,55 e nao em branco (senao estoura na parte com sol).
Uso: python3 ferramentas/chao_dream.py [pasta de saida]
"""
import os
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'dados')
SAIDA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, 'mundo1', 'dream', 'tiles')
T = 512
LAJES = 1
rng = np.random.default_rng(6112026)


def ruido(n, escala, oitavas=5, queda=0.55):
    """ruido fractal periodico (filtrado no espaco de frequencia: emenda sozinho nas bordas), 0..1"""
    total = np.zeros((n, n))
    amp = 1.0
    for o in range(oitavas):
        f = escala * (2 ** o)
        fx = np.fft.fftfreq(n)[:, None] * n
        fy = np.fft.fftfreq(n)[None, :] * n
        r = np.sqrt(fx ** 2 + fy ** 2)
        filtro = np.exp(-((r - f) ** 2) / (2 * (f * 0.5 + 0.5) ** 2))
        fase = np.fft.fft2(rng.standard_normal((n, n)))
        camada = np.real(np.fft.ifft2(fase * filtro))
        camada = (camada - camada.mean()) / (camada.std() + 1e-9)
        total += camada * amp
        amp *= queda
    total -= total.min()
    return total / total.max()


def marmore():
    """LAJES x LAJES lajes por textura (1 = uma laje de 2x2 tiles, como as do MuDream): creme, veios cinza-quentes, rejunte e borda gasta"""
    n = T
    base = ruido(n, 2, 6)
    deforma = ruido(n, 3, 4)
    y, x = np.mgrid[0:n, 0:n] / n
    # veios: seno torcido pelo ruido, periodico (frequencias inteiras)
    veio = np.abs(np.sin(2 * np.pi * (1 * x + 1 * y) + 3.0 * deforma))
    veio = np.clip(1 - veio * 3, 0, 1) ** 1.5 * (0.4 + 0.6 * ruido(n, 2, 3))
    veio2 = np.abs(np.sin(2 * np.pi * (1 * x - 3 * y) + 5.0 * ruido(n, 4, 3)))
    veio2 = np.clip(1 - veio2 * 5, 0, 1) ** 2 * 0.4
    grao = ruido(n, 40, 2)
    lum = 0.50 + (base - 0.5) * 0.07 + (grao - 0.5) * 0.035 - veio * 0.06 - veio2 * 0.04
    # tom por laje
    meia = n // LAJES
    for i in range(LAJES):
        for j in range(LAJES):
            lum[i * meia:(i + 1) * meia, j * meia:(j + 1) * meia] += rng.uniform(-0.025, 0.025)
    # rejunte (nas bordas e no meio: a textura emenda com a vizinha) e borda gasta
    d = np.minimum(np.minimum(x * LAJES % 1, 1 - x * LAJES % 1), np.minimum(y * LAJES % 1, 1 - y * LAJES % 1)) * meia
    gasto = ruido(n, 8, 3)
    rejunte = np.clip(2.2 - d, 0, 1)
    borda = np.clip(1 - (d - 1.5) / 6, 0, 1) * (0.5 + gasto * 0.5)
    lum = lum - borda * 0.07 - rejunte * 0.3
    # luz do bisel: lado de cima e da esquerda da laje um pouco mais claro
    bx = (x * LAJES % 1) * meia
    by = (y * LAJES % 1) * meia
    lum += np.where((bx > 1.6) & (bx < 4), 0.025, 0) + np.where((by > 1.6) & (by < 4), 0.025, 0)
    cor = np.stack([lum * 1.07, lum * 1.0, lum * 0.88], -1)
    return cor


def recolor(i, alvo=0.52, contraste=0.55, tinta=(1.03, 1.0, 0.93)):
    """a textura do MU em pedra clara: luminancia centrada no alvo, contraste menor, tom creme"""
    hd = os.path.join(RAIZ, 'hd', 'mundo1', 'tiles', f'{i}.png')
    orig = hd if os.path.exists(hd) else os.path.join(RAIZ, 'mundo1', 'tiles', f'{i}.png')
    im = Image.open(orig).convert('RGB').resize((T, T), Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255
    lum = a @ np.array([0.299, 0.587, 0.114])
    lum = alvo + (lum - lum.mean()) / (lum.std() + 1e-9) * 0.075 * contraste / 0.55
    sat = a - a.mean(-1, keepdims=True)
    cor = np.stack([lum * tinta[0], lum * tinta[1], lum * tinta[2]], -1) + sat * 0.15
    return cor


def gravar(i, cor):
    os.makedirs(SAIDA, exist_ok=True)
    a = (np.clip(cor, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(SAIDA, f'{i}.png'), optimize=True)
    print(f'{i}.png media {a.mean() / 255:.3f}')


gravar(3, marmore())
gravar(2, recolor(2, alvo=0.45, contraste=0.7))
gravar(4, recolor(4, alvo=0.47, contraste=0.8, tinta=(1.04, 1.0, 0.9)))
