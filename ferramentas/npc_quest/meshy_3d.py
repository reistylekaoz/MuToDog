"""NPC de quest (11/11): conceito A (npcq_a, text-to-image) -> image-to-3d (a-pose) -> rigging -> animacoes do Meshy.
python3 meshy_3d.py  -> sabio.glb (modelo), sabio_rig.glb, sabio_<acao>.glb; estado em tarefas.json (retoma de onde parou).
Chave em ~/casa/trabalho/.segredos/meshy (nunca sai daqui)."""
import json, os, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/'
EST = os.path.join(AQUI, 'tarefas.json')
est = json.load(open(EST)) if os.path.exists(EST) else {}
ACOES = {'parado': 0, 'conversa': 56}


def pedir(url, dados=None):
    r = urllib.request.Request(API + url, data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


def esperar(tipo, tid):
    while True:
        t = pedir(tipo + '/' + tid)
        if t['status'] in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
            print(tipo, t['status'], t.get('consumed_credits'), flush=True)
            if t['status'] != 'SUCCEEDED':
                raise SystemExit('falhou: %s' % t.get('task_error'))
            return t
        time.sleep(8)


def etapa(nome, tipo, corpo):
    if nome not in est:
        est[nome] = pedir(tipo, corpo)['result']
        json.dump(est, open(EST, 'w'), indent=1)
    return esperar(tipo, est[nome])


def baixar(u, arq):
    urllib.request.urlretrieve(u, os.path.join(AQUI, arq))
    print('ok', arq, os.path.getsize(os.path.join(AQUI, arq)), flush=True)


img = json.load(open(os.path.join(AQUI, 'npcq_a.json')))['id']
t = etapa('modelo', 'image-to-3d', {'input_task_id': img, 'pose_mode': 'a-pose', 'target_polycount': 20000,
                                    'should_texture': True, 'enable_pbr': False, 'should_remesh': True})
baixar(t['model_urls']['glb'], 'sabio.glb')
r = etapa('rig', 'rigging', {'input_task_id': est['modelo'], 'height_meters': 1.8})
baixar(r['result']['rigged_character_glb_url'], 'sabio_rig.glb')
for nome, aid in ACOES.items():
    a = etapa('anim_' + nome, 'animations', {'rig_task_id': est['rig'], 'action_id': aid})
    baixar(a['result']['animation_glb_url'], 'sabio_%s.glb' % nome)
