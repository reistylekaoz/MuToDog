"""Portal da Dungeon (16/11): textura do vortice (espiral verde com borda transparente) pro efeito leve do
portal (blend add, gira no cliente). Grava godot/dados/boss/dg_portal_vortice.png (256 px). Uso: python3 vortice.py"""
import os
import numpy as np
from PIL import Image
N = 256
y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]
r, a = np.hypot(x, y), np.arctan2(y, x)
braco = 0.5 + 0.5 * np.sin(3 * a + 9 * r)            # 3 bracos em espiral
luz = np.clip(braco ** 2 * (1 - r) * 1.6 + 0.35 * (1 - r) + np.exp(-(r / 0.18) ** 2) * 0.9, 0, 1)
borda = np.clip((1 - r) / 0.35, 0, 1)
cor = np.stack([0.25 + 0.3 * braco * (1 - r), np.ones_like(r), 0.35 + 0.25 * braco], -1)   # verde (portal B)
img = np.dstack([cor * (luz * borda)[..., None], (luz * borda)]) * 255
saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "dados", "boss", "dg_portal_vortice.png")
Image.fromarray(img.clip(0, 255).astype(np.uint8)).save(saida)
print(saida, os.path.getsize(saida))

# fogo verde dos braseiros (64x128, chama com base larga e ponta fina)
H, W = 128, 64
yy, xx = np.mgrid[0:1:H * 1j, -1:1:W * 1j]
larg = 0.4 + 0.55 * yy ** 0.7
f = np.clip(1 - np.abs(xx) / larg, 0, 1) * np.clip(yy * 3, 0, 1) * np.clip((1 - yy) * 6, 0, 1)
f = np.clip(f * 1.4, 0, 1) ** 1.3
cor = np.stack([0.3 + 0.5 * f, np.ones_like(f), 0.3 + 0.4 * f], -1)
fogo = os.path.join(os.path.dirname(saida), "dg_portal_fogo.png")
Image.fromarray((np.dstack([cor * f[..., None], f]) * 255).clip(0, 255).astype(np.uint8)).save(fogo)
print(fogo, os.path.getsize(fogo))
