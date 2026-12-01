"""Texturas da aura (14/11) pelo Meshy text-to-image (nano-banana, 3 creditos cada), em fundo preto pra blend add.
python3 meshy_aura.py [nome ...]  -> ferramentas/aura/meshy/<nome>.png ; depois limpar.py faz os WebP do jogo.
A chave mora em ~/casa/trabalho/.segredos/meshy (nunca sai daqui)."""
import json, os, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

FUNDO = ', isolated on a pure solid black background, no text, no frame, no border, game VFX texture, centered, high contrast glow'
PEDIDOS = {
    'runa': 'top-down view of a glowing magic rune circle, concentric rings with ancient runic glyphs and a hexagram, luminous white and pale blue lines' + FUNDO,
    'chama': 'a single tall flame tongue wisp of white hot fire fading to soft edges, vertical, grayscale white flame' + FUNDO,
    'brilho': 'a soft round glow flare with a bright white core and four thin star rays, lens flare sprite' + FUNDO,
    'faisca': 'a single small four pointed sparkle star with soft white glow, magical twinkle sprite' + FUNDO,
    'pilar': 'a vertical pillar beam of white light, bright thin core, soft fading edges, fades out at top and bottom' + FUNDO,
    'asas': 'pair of spread angelic wings made of pure glowing white light and feathers of energy, front view, symmetric' + FUNDO,
    'coroa': 'a glowing halo crown of light seen from the front, ring of white light with small spikes like a radiant crown' + FUNDO,
    'energia': 'a swirling ring of white electric energy wisps, circular vortex seen from above, empty dark center' + FUNDO,
}
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
URL = 'https://api.meshy.ai/openapi/v1/text-to-image'
aqui = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'meshy')


def pedir(url, dados=None):
    r = urllib.request.Request(url, data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


def um(nome):
    t = pedir(URL, {'ai_model': 'nano-banana', 'prompt': PEDIDOS[nome], 'aspect_ratio': '1:1'})
    tid = t['result']
    while True:
        t = pedir(URL + '/' + tid)
        if t['status'] in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
            break
        time.sleep(4)
    if t['status'] != 'SUCCEEDED':
        return nome + ' falhou'
    urllib.request.urlretrieve(t['image_urls'][0], os.path.join(aqui, nome + '.png'))
    return nome + ' ok'


nomes = sys.argv[1:] or list(PEDIDOS)
with ThreadPoolExecutor(8) as ex:
    for r in ex.map(um, nomes):
        print(r)
