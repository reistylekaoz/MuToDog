"""Icones do F10 vindos do Meshy (08/11, painel das HUDs: "faca um icone no meshy pra cada botao").
ferramentas/hud/meshy/menu_<icone>.png (fundo preto) -> godot/icones/menu/<icone>.png (128, fundo transparente).
O preto vira transparencia pelo brilho (alfa = canal mais forte, cor dividida pelo alfa), recorta e centraliza."""
import glob, os
import numpy as np
from PIL import Image
aqui = os.path.dirname(os.path.abspath(__file__))
ent = os.path.join(aqui, '..', 'hud', 'meshy')
sai = os.path.join(aqui, '..', '..', 'godot', 'icones', 'menu')
for arq in sorted(glob.glob(os.path.join(ent, 'menu_*.png'))):
    nome = os.path.basename(arq)[5:]
    a = np.asarray(Image.open(arq).convert('RGB')).astype(np.float32) / 255
    al = np.clip((a.max(2) - 0.03) / 0.10, 0, 1)
    cor = np.clip(a / np.maximum(al[..., None], 1e-3), 0, 1)
    img = Image.fromarray((np.dstack([cor, al]) * 255).astype(np.uint8))
    bb = img.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox()
    img = img.crop(bb)
    lado = int(max(img.size) * 1.06)
    q = Image.new('RGBA', (lado, lado))
    q.paste(img, ((lado - img.width) // 2, (lado - img.height) // 2))
    q.resize((128, 128), Image.LANCZOS).save(os.path.join(sai, nome))
    print(nome)
