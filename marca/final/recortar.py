# Tira o fundo escuro das artes escolhidas (logo_4, icone_2) e gera os tamanhos do jogo, do launcher e do site.
import numpy as np
from PIL import Image
G = '../gemini/'

def sem_fundo(path, lo=16, hi=46):
    im = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = im.shape
    borda = np.concatenate([im[:8].reshape(-1, 3), im[-8:].reshape(-1, 3), im[:, :8].reshape(-1, 3), im[:, -8:].reshape(-1, 3)])
    bg = np.median(borda, axis=0)
    # distância ao fundo (o mais forte dos canais): perto do fundo some, longe fica opaco
    d = np.max(np.abs(im - bg), axis=2)
    a = np.clip((d - lo) / (hi - lo), 0, 1)
    # tira a cor do fundo dos pixels meio transparentes
    a3 = np.maximum(a[..., None], 1e-4)
    rgb = np.clip((im - bg * (1 - a3)) / a3, 0, 255)
    out = np.dstack([rgb, a * 255]).astype(np.uint8)
    img = Image.fromarray(out, 'RGBA')
    return img.crop(img.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox()), bg

logo, bg = sem_fundo(G + 'logo_4.png')
print('logo fundo', bg, 'recorte', logo.size)
logo.save('mutd_logo.png')
logo.resize((1024, round(1024 * logo.height / logo.width)), Image.LANCZOS).save('mutd_logo_1024.png')
logo.resize((480, round(480 * logo.height / logo.width)), Image.LANCZOS).save('mutd_logo_480.png')

ico, bg = sem_fundo(G + 'icone_2.png')
print('icone fundo', bg, 'recorte', ico.size)
lado = max(ico.size); q = Image.new('RGBA', (lado, lado)); q.paste(ico, ((lado - ico.width) // 2, (lado - ico.height) // 2))
q.save('mutd_icone.png')
for s in (512, 256, 192, 180, 64, 32, 16):
    q.resize((s, s), Image.LANCZOS).save(f'mutd_icone_{s}.png')
q.resize((256, 256), Image.LANCZOS).save('mutd.ico', sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
