"""Aljava T5 (14/11): proposta 4 (Espirito do vento, aljava_vento) -> image-to-3d do Meshy na faixa dos itens da casa
(joias: ~4.000 triangulos, textura 256). O vento verde nao vira geometria: e efeito no jogo.
python3 meshy_3d.py -> 3d/vento.glb (+ json); estado em 3d/tarefas.json (retoma). Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(AQUI, '3d'), exist_ok=True)
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/image-to-3d'
EST = os.path.join(AQUI, '3d', 'tarefas.json')
est = json.load(open(EST)) if os.path.exists(EST) else {}


def pedir(url, dados=None):
    r = urllib.request.Request(url, data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


if 'modelo' not in est:
    img = json.load(open(os.path.join(AQUI, 'aljava_vento.json')))['id']
    est['modelo'] = pedir(API, {'input_task_id': img, 'ai_model': 'latest', 'topology': 'triangle',
                                'target_polycount': 4000, 'should_remesh': True, 'should_texture': True,
                                'enable_pbr': False,
                                'texture_prompt': 'dark obsidian quiver with emerald jade inlays and silver vines, '
                                                  'arrows with pale green feathers, no glow smoke'})['result']
    json.dump(est, open(EST, 'w'), indent=1)
while (t := pedir(API + '/' + est['modelo']))['status'] not in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
    time.sleep(10)
json.dump(t, open(os.path.join(AQUI, '3d', 'vento.json'), 'w'), indent=1)
print(t['status'], t.get('consumed_credits'), t.get('task_error'), flush=True)
if t['status'] == 'SUCCEEDED':
    urllib.request.urlretrieve(t['model_urls']['glb'], os.path.join(AQUI, '3d', 'vento.glb'))
    if t.get('thumbnail_url'):
        urllib.request.urlretrieve(t['thumbnail_url'], os.path.join(AQUI, '3d', 'vento-miniatura.png'))
    print('ok', os.path.getsize(os.path.join(AQUI, '3d', 'vento.glb')))
