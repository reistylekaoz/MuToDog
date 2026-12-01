"""Invasao dos goblins (12/11): um conceito de cada goblin no Meshy (text-to-image) pro Murilo aprovar antes do 3D.
python3 conceito.py [verde azul vermelho] -> goblin_<cor>.png e .json. Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/text-to-image'
BASE = ('Treasure goblin monster for an invasion event: small hunched goblin, big pointed ears, sharp grin, wiry body, '
        'leather straps and a loincloth, hugging a heavy ornate treasure chest against its chest with both arms, the chest '
        'slightly open with jewels glowing inside. full body character concept art, front view, standing, feet visible, '
        'plain light grey background, MU Online fantasy MMORPG style, high detail, game monster, no text')
CORES = {
    'verde': 'Green Goblin: mossy green skin, dark green leather, emerald green treasure chest with gold trim and green glow',
    'azul': 'Blue Goblin: pale icy blue skin, navy leather, sapphire blue treasure chest with silver trim and blue glow',
    'vermelho': 'Red Goblin: crimson red skin, black leather, ruby red treasure chest with gold trim and red glow',
}


def pedir(dados=None, tid=''):
    r = urllib.request.Request(API + ('/' + tid if tid else ''), data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


ids = {c: pedir({'ai_model': 'nano-banana', 'prompt': CORES[c] + '. ' + BASE})['result'] for c in (sys.argv[1:] or CORES)}
for c, tid in ids.items():
    while (t := pedir(tid=tid))['status'] not in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
        time.sleep(5)
    json.dump(t, open(os.path.join(AQUI, f'goblin_{c}.json'), 'w'), indent=1)
    if t['status'] != 'SUCCEEDED':
        print(c, t['status'], t.get('task_error')); continue
    urllib.request.urlretrieve(t['image_urls'][0], os.path.join(AQUI, f'goblin_{c}.png'))
    print(c, 'ok', t.get('consumed_credits'), 'creditos', flush=True)
