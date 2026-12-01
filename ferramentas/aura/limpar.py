"""Limpa as texturas do Meshy pra blend add (14/11): cinza, preto de fundo vira 0, borda some num degrade
(senao o canto vira quadrado), corta e reduz, salva WebP em godot/efeitos/aura/."""
import os
import numpy as np
from PIL import Image

aqui = os.path.dirname(os.path.abspath(__file__))
dest = os.path.join(aqui, '..', '..', 'godot', 'efeitos', 'aura')
# nome: (corte x0,y0,x1,y1 em 0..1, tamanho final, mascara 'redonda' ou 'caixa')
CONF = {
    'runa': ((0.08, 0.08, 0.92, 0.92), (512, 512), 'redonda'),
    'chama': ((0.33, 0.0, 0.67, 1.0), (128, 384), 'caixa'),
    'brilho': ((0.15, 0.15, 0.85, 0.85), (256, 256), 'redonda'),
    'faisca': ((0.3, 0.3, 0.7, 0.7), (128, 128), 'redonda'),
    'pilar': ((0.4, 0.0, 0.6, 1.0), (64, 512), 'caixa'),
    'asas': ((0.08, 0.06, 0.92, 0.94), (512, 512), 'caixa'),
    'coroa': ((0.2, 0.2, 0.8, 0.8), (256, 256), 'redonda'),
    'energia': ((0.08, 0.08, 0.92, 0.92), (512, 512), 'redonda'),
}
for nome, (c, tam, masc) in CONF.items():
    im = Image.open(os.path.join(aqui, 'meshy', nome + '.png')).convert('L')
    w, h = im.size
    im = im.crop((int(c[0] * w), int(c[1] * h), int(c[2] * w), int(c[3] * h))).resize(tam, Image.LANCZOS)
    a = np.asarray(im, dtype=np.float32) / 255.0
    a = np.clip((a - 0.05) / 0.95, 0, 1)
    yy, xx = np.mgrid[0:tam[1], 0:tam[0]]
    u = (xx + 0.5) / tam[0] * 2 - 1
    v = (yy + 0.5) / tam[1] * 2 - 1
    if masc == 'redonda':
        m = np.clip((1.0 - np.sqrt(u * u + v * v)) / 0.12, 0, 1)
    else:
        m = np.clip((1.0 - np.abs(u)) / 0.15, 0, 1) * np.clip((1.0 - np.abs(v)) / 0.1, 0, 1)
    a = a * m
    a[[0, -1], :] = 0
    a[:, [0, -1]] = 0
    g = (a * 255).astype(np.uint8)
    Image.merge('RGBA', [Image.fromarray(g)] * 3 + [Image.fromarray(g)]).save(os.path.join(dest, nome + '.webp'), quality=88)
    print(nome, tam)
