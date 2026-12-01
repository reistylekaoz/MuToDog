"""Texturas do Meshy no jeito do MU (12/11, o Murilo: "as texturas dos goblins e do zoak me parece que nao e um personagem
do meu jogo, ficou com uma qualidade diferente"). As do MU sao pintadas: 128 a 256 pixels, luz e sombra fortes, cor
viva e borda dura; as do Meshy saem em 1024, macias e desbotadas (sombra fraca, verde oliva). Aqui, em cada textura
que o Godot extraiu do GLB (godot/dados/boss/<nome>_Image_0.jpg), a partir do original guardado em
ferramentas/meshy_estilo/originais/:
  - contraste em volta do meio e cor mais viva (saturacao)
  - nitidez (unsharp) e reducao pra RES pixels, o tamanho de textura dos monstros grandes do MU
  python3 ferramentas/meshy_estilo.py            -> aplica nos 3 goblins e no Zoak
  python3 ferramentas/meshy_estilo.py voltar     -> devolve os originais
Depois: reimporte o projeto (Godot --headless --import) e exporte."""
import os, shutil, sys
from PIL import Image, ImageEnhance, ImageFilter

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIG = os.path.join(AQUI, "ferramentas", "meshy_estilo", "originais")
BOSS = os.path.join(AQUI, "godot", "dados", "boss")
NOMES = ["goblin_verde", "goblin_azul", "goblin_vermelho", "zoak"]
RES = 512
CONTRASTE, COR, BRILHO = 1.35, 1.4, 1.08


def estilo(im):
    im = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=2, percent=90, threshold=2))
    im = im.resize((RES, RES), Image.LANCZOS)
    im = ImageEnhance.Contrast(im).enhance(CONTRASTE)
    im = ImageEnhance.Color(im).enhance(COR)
    im = ImageEnhance.Brightness(im).enhance(BRILHO)
    return im.filter(ImageFilter.UnsharpMask(radius=1, percent=60, threshold=1))


if __name__ == "__main__":
    for n in NOMES:
        o, d = os.path.join(ORIG, n + "_Image_0.jpg"), os.path.join(BOSS, n + "_Image_0.jpg")
        if len(sys.argv) > 1 and sys.argv[1] == "voltar":
            shutil.copy(o, d)
        else:
            estilo(Image.open(o)).save(d, quality=92)
        print(n, Image.open(d).size)
