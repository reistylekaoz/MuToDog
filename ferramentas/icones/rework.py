#!/usr/bin/env python3
# Rework dos icones de skill: parte da folha HD (ampliar.py --escala 4 --rede forte) e, em cada icone 80x112,
# da nitidez e cor, brilho nas partes claras, vinheta, reflexo de vidro, moldura ouro do tema Joia e um brilho pontual.
# Celula vazia na folha original fica como esta. A folha sai do mesmo tamanho e na mesma grade (20x28 -> 80x112).
# Uso: ~/casa/trabalho/.ferramentas/esrgan/bin/python ferramentas/icones/rework.py <original.png> <hd.png> <saida.png>
import sys
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

W, H = 80, 112
OURO, OURO2, OURO3 = np.array([217, 180, 106]), np.array([138, 106, 46]), np.array([242, 212, 140])


def lum(a):
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def moldura(a):
    # 1 px escuro, 2 px ouro em degrade (claro em cima, escuro embaixo), 1 px escuro, sombra pra dentro
    y = np.linspace(0, 1, H)[:, None, None]
    ouro = OURO3 * (1 - y) + OURO2 * y
    m = np.zeros((H, W), int)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy))
    sombra = np.clip((d - 3) / 6.0, 0, 1)[..., None]
    a = a * (0.55 + 0.45 * sombra)
    a = np.where((d == 0)[..., None], [10, 8, 6], a)
    a = np.where(((d == 1) | (d == 2))[..., None], ouro * np.where(d == 1, 1.0, 0.82)[..., None], a)
    a = np.where((d == 3)[..., None], [18, 14, 10], a)
    # losango ouro nos 4 cantos
    for cx, cy in [(3, 3), (W - 4, 3), (3, H - 4), (W - 4, H - 4)]:
        r = np.abs(xx - cx) + np.abs(yy - cy)
        a = np.where((r <= 3)[..., None], OURO3, a)
        a = np.where((r == 4)[..., None], [30, 22, 10], a)
    return a


def brilho_pontual(a):
    # estrela de 4 pontas no ponto mais claro da metade de cima, longe da borda
    L = lum(a)
    L[:12, :] = 0; L[H // 2:, :] = 0; L[:, :12] = 0; L[:, W - 12:] = 0
    y, x = np.unravel_index(np.argmax(L), L.shape)
    if L[y, x] < 170:
        return a
    yy, xx = np.mgrid[0:H, 0:W]
    dx, dy = np.abs(xx - x), np.abs(yy - y)
    raio = np.exp(-(dx * dy) / 1.5) * np.exp(-(dx + dy) / 7.0)
    nucleo = np.exp(-(dx ** 2 + dy ** 2) / 4.0)
    k = np.clip(raio * 0.8 + nucleo, 0, 1)[..., None]
    return a + (255 - a) * k


def trabalha(ic):
    im = Image.fromarray(ic.astype(np.uint8))
    im = im.filter(ImageFilter.UnsharpMask(radius=6, percent=35, threshold=2))
    im = im.filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=1))
    im = ImageEnhance.Color(im).enhance(1.2)
    im = ImageEnhance.Contrast(im).enhance(1.08)
    a = np.asarray(im).astype(float)
    # bloom: o que e claro espalha luz
    claro = np.clip((lum(a) - 170) / 85.0, 0, 1)[..., None] * a
    bloom = np.asarray(Image.fromarray(claro.astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(float)
    a = 255 - (255 - a) * (255 - bloom * 0.55) / 255
    # vinheta
    yy, xx = np.mgrid[0:H, 0:W]
    r = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    a = a * (1 - 0.28 * np.clip(r - 0.55, 0, 1)[..., None] / 0.85)
    # reflexo de vidro em diagonal no alto
    t = (xx * 0.6 + yy) / (W * 0.6 + H)
    reflexo = np.clip(1 - np.abs(t - 0.16) / 0.12, 0, 1) * 0.10 + np.clip(0.30 - t, 0, 1) * 0.12
    a = a + (255 - a) * reflexo[..., None]
    a = brilho_pontual(a)
    return moldura(a)


def main(orig, hd, saida):
    o = np.asarray(Image.open(orig).convert('RGBA')).astype(float)
    h = np.asarray(Image.open(hd).convert('RGB')).astype(float)
    out = h.copy()
    alfa = np.asarray(Image.open(hd).convert('RGBA'))[..., 3].copy()
    n = 0
    for gy in range(o.shape[0] // 28):
        for gx in range(o.shape[1] // 20):
            c = o[gy * 28:(gy + 1) * 28, gx * 20:(gx + 1) * 20]
            if c[..., :3].std() < 4 or c[..., 3].mean() < 40:
                continue
            ys, xs = gy * H, gx * W
            out[ys:ys + H, xs:xs + W] = trabalha(h[ys:ys + H, xs:xs + W])
            alfa[ys:ys + H, xs:xs + W] = 255
            n += 1
    img = np.dstack([np.clip(out, 0, 255).astype(np.uint8), alfa])
    Image.fromarray(img).save(saida)
    print(f'{saida}: {n} icones')


if __name__ == '__main__':
    main(*sys.argv[1:4])
