"""Minimapa (Tab) do Deep Dungeon (11/11): o S20 nao traz mini_map.OZT desses mapas, entao a imagem sai do terreno do
godot/dados/mundo2: chao andavel na cor da pedra com a luz do mapa (luz.png), parede escura, o resto transparente.
Grava ferramentas/deep_dungeon/minimapa1.png (512 x 512, linha = 2X, coluna = 2Y, como os do S6); o
dados_minimapa.py usa ela no lugar do mini_map do Dungeon do S6 (e tira as marcas de portal dele).
Uso: python3 ferramentas/deep_dungeon_minimapa.py
     python3 ferramentas/deep_dungeon_minimapa.py 11   -> a Crimson Icarus (12/11): godot/dados/mundo11, pedra avermelhada,
                                                      grava ferramentas/crimson_icarus/minimapa10.png"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUNDO = int(sys.argv[1]) if len(sys.argv) > 1 else 2
PASTA = {2: "deep_dungeon", 11: "crimson_icarus"}[MUNDO]
M = os.path.join(AQUI, "godot", "dados", f"mundo{MUNDO}")
att = np.asarray(Image.open(os.path.join(M, "mapa.png")))[..., 3]           # [y, x]
luz = np.asarray(Image.open(os.path.join(M, "luz.png")).convert("L")) / 255.0
anda = (att & 12) == 0
parede = ((att & 4) != 0) & ((att & 8) == 0)
if MUNDO == 11:
    # a Crimson Icarus e ponte no ar: fora do chao e tudo parede; fica so a borda de 2 tiles em volta do chao
    perto = anda.copy()
    for _ in range(2):
        perto = perto | np.roll(perto, 1, 0) | np.roll(perto, -1, 0) | np.roll(perto, 1, 1) | np.roll(perto, -1, 1)
    parede &= perto
img = np.zeros((256, 256, 4), np.float32)
pedra = np.array([168, 140, 104] if MUNDO == 2 else [176, 120, 116], np.float32)
k = (0.45 + 0.75 * luz)[..., None]
img[anda, :3] = np.clip(pedra * k, 0, 255)[anda]
img[anda, 3] = 235
img[parede, :3] = (52, 44, 36)
img[parede, 3] = 200
img = np.transpose(img, (1, 0, 2))                                                # [x, y]
saida = Image.fromarray(img.astype(np.uint8)).resize((512, 512), Image.NEAREST).filter(ImageFilter.SMOOTH)
os.makedirs(os.path.join(AQUI, "ferramentas", PASTA), exist_ok=True)
saida.save(os.path.join(AQUI, "ferramentas", PASTA, f"minimapa{MUNDO - 1}.png"))
print(PASTA, f"minimapa{MUNDO - 1}.png", saida.size)
