"""Goblins da invasao (12/11, o Murilo aprovou os conceitos): goblin_<cor>.json (text-to-image) -> image-to-3d (pose do
conceito, o bau fica nos bracos) -> rigging -> animacoes. Sai goblin_<cor>.glb, _rig.glb, _<acao>.glb; estado em
tarefas.json (retoma de onde parou). python3 meshy_3d.py [cores...]. Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
AQUI = os.path.dirname(os.path.abspath(__file__))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/'
EST = os.path.join(AQUI, 'tarefas.json')
est = json.load(open(EST)) if os.path.exists(EST) else {}
ACOES = {'parado': 0, 'andar': 119, 'atacar': 4, 'morrer': 8}   # Idle, Slow Orc Walk, Attack, Dead


def pedir(url, dados=None):
    r = urllib.request.Request(API + url, data=json.dumps(dados).encode() if dados else None, headers=H)
    try:
        return json.load(urllib.request.urlopen(r))
    except urllib.error.HTTPError as e:
        raise SystemExit(f'{url}: {e.code} {e.read().decode()[:300]}')


def esperar(tipo, tid, rot):
    while True:
        t = pedir(tipo + '/' + tid)
        if t['status'] in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
            print(rot, tipo, t['status'], t.get('consumed_credits'), flush=True)
            if t['status'] != 'SUCCEEDED':
                raise SystemExit(f'{rot} falhou: {t.get("task_error")}')
            return t
        time.sleep(10)


def etapa(nome, tipo, corpo):
    if nome not in est:
        est[nome] = pedir(tipo, corpo)['result']
        json.dump(est, open(EST, 'w'), indent=1)
    return esperar(tipo, est[nome], nome)


def baixar(u, arq):
    urllib.request.urlretrieve(u, os.path.join(AQUI, arq))
    print('ok', arq, os.path.getsize(os.path.join(AQUI, arq)), flush=True)


def goblin(c):
    img = json.load(open(os.path.join(AQUI, f'goblin_{c}.json')))['id']
    t = etapa(f'{c}_modelo', 'image-to-3d', {'input_task_id': img, 'target_polycount': 20000,
                                             'should_texture': True, 'enable_pbr': False, 'should_remesh': True})
    baixar(t['model_urls']['glb'], f'goblin_{c}.glb')
    r = etapa(f'{c}_rig', 'rigging', {'input_task_id': est[f'{c}_modelo'], 'height_meters': 1.3})
    baixar(r['result']['rigged_character_glb_url'], f'goblin_{c}_rig.glb')
    for nome, aid in ACOES.items():
        a = etapa(f'{c}_anim_{nome}', 'animations', {'rig_task_id': est[f'{c}_rig'], 'action_id': aid})
        baixar(a['result']['animation_glb_url'], f'goblin_{c}_{nome}.glb')


with ThreadPoolExecutor(3) as ex:
    for f in [ex.submit(goblin, c) for c in (sys.argv[1:] or ['verde', 'azul', 'vermelho'])]:
        f.result()
