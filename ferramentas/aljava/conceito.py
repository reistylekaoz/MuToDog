"""Aljava T5 (14/11): 4 propostas de arte no Meshy (text-to-image) pro Murilo escolher antes do 3D.
python3 conceito.py [nomes...] -> aljava_<nome>.png e .json. Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/text-to-image'
BASE = ('legendary tier 5 quiver for an elf archer, worn on the back, full of arrows with ornate fletching, '
        'single item game asset concept art, three quarter view, whole quiver visible with strap, centered, '
        'plain dark charcoal background, MU Online fantasy MMORPG legendary set style, premium polished metal finish, '
        'high detail, polished, no character, no text, no watermark')
PROPOSTAS = {
    'obsidiana': 'Obsidian and silver quiver: polished black obsidian body, engraved silver filigree bands and rim, '
                 'small cobalt blue gem in the center, silver leaf motifs, arrows with silver tips and white feathers',
    'lua': 'Moonlight elven quiver: white and silver body shaped like a crescent moon, flowing elven leaf carvings, '
           'glowing pale blue runes, crystal arrows with luminous blue fletching, delicate wings on the top rim',
    'fenix': 'Phoenix quiver: dark leather with gold and crimson phoenix feather plates wrapping the body, '
             'ruby gem, arrows with burning orange ember feathers, soft fire glow at the top',
    'vento': 'Storm wind spirit quiver: dark obsidian base with emerald jade inlays and silver vines, '
             'swirling green wind energy around the opening, arrows with green spectral feathers, small silver wings',
}


def pedir(dados=None, tid=''):
    r = urllib.request.Request(API + ('/' + tid if tid else ''), data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


ids = {c: pedir({'ai_model': 'nano-banana', 'prompt': PROPOSTAS[c] + '. ' + BASE, 'aspect_ratio': '1:1'})['result']
       for c in (sys.argv[1:] or PROPOSTAS)}
for c, tid in ids.items():
    while (t := pedir(tid=tid))['status'] not in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
        time.sleep(5)
    json.dump(t, open(os.path.join(AQUI, f'aljava_{c}.json'), 'w'), indent=1)
    if t['status'] != 'SUCCEEDED':
        print(c, t['status'], t.get('task_error')); continue
    urllib.request.urlretrieve(t['image_urls'][0], os.path.join(AQUI, f'aljava_{c}.png'))
    print(c, 'ok', t.get('consumed_credits'), 'creditos', flush=True)
