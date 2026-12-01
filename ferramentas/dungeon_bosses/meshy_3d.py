"""Dungeon das 3 etapas (15/11): 3D dos 7 subchefes e dos 3 bosses B a partir das artes aprovadas (<id>.json, text-to-image).
Regra do dono: "seguir o padrao de poligonos e texturas do jogo original pra nao ficar pesado". Originais medidos (Deep
Dungeon): 238 a 1072 triangulos, texturas de 16 a 256 px. Aqui: remesh com target_polycount (subchefe 1000, boss 1500),
textura reduzida pra 256 no juntar.py. Humanoides: rigging do Meshy (andar e correr vem de graca) + parado, ataque e
morre (3 creditos cada). Os outros (larva, aranha, cao, gorgona com cauda) ficam sem esqueleto: o cliente anima por codigo.
Rodada 2 (15/11, o dono: "ficaram muito ruins, dobre a quantidade de poligonos e melhore a textura"): subchefes 2000
e bosses 3000 triangulos, textura 512 no juntar.py, remove_lighting, A-pose nos humanoides (ajuda o rig), modelo
meshy-7.1 (latest, 30 creditos com textura) onde MESHY_IA_<id> ou MESHY_IA pedir, rig tentado em todos (falha no
pedido nao gasta). Saida em 3d2/ (a rodada 1 fica em 3d/).
Rodada 3 (15/11, o dono: "Achei ruim ainda, dobre novamente poligonos e qualidade"): todos no latest, subchefes 4000 e
bosses 6000 triangulos, textura 4k com PBR (o juntar.py reduz pra 1024), saida em 3d3/. Rig nos 7 que pegaram na rodada 2
(a Gorgona sem A-pose: a arte tem cauda e pedestal). Estado em <saida>/tarefas.json (retoma). python3 meshy_3d.py [ids...]. Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
AQUI = os.path.dirname(os.path.abspath(__file__))
SAI = os.path.join(AQUI, os.environ.get('MESHY_SAIDA', '3d3'))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/'
EST = os.path.join(SAI, 'tarefas.json')
est = json.load(open(EST)) if os.path.exists(EST) else {}
# id -> (triangulos alvo, altura em metros, humanoide)
MODELOS = {
    's1a': (4000, 2.4, True), 's1b': (4000, 2.2, True), 'b1b': (6000, 2.0, False),
    's2a': (4000, 1.6, False), 's2b': (4000, 1.6, False), 'b2b': (6000, 2.3, True),
    's3a': (4000, 2.2, True), 's3b': (4000, 2.5, True), 's3c': (4000, 2.2, True), 'b3b': (6000, 2.6, True),
}
ACOES = {'parado': 0, 'atacar': 4, 'morrer': 8}   # Idle, Attack, Dead
MODELO_IA = os.environ.get('MESHY_IA', 'latest')
SEM_APOSE = {'b3b', 's1a'}   # s1a: com A-pose a textura saiu esticada no tronco (rodada 3)
RIG_TODOS = os.environ.get('MESHY_RIG_TODOS') == '1'


def pedir(url, dados=None):
    r = urllib.request.Request(API + url, data=json.dumps(dados).encode() if dados else None, headers=H)
    try:
        return json.load(urllib.request.urlopen(r))
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'{url}: {e.code} {e.read().decode()[:300]}')


def esperar(tipo, tid, rot):
    while True:
        t = pedir(f'{tipo}/{tid}')
        if t['status'] in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
            print(rot, tipo, t['status'], t.get('consumed_credits'), flush=True)
            if t['status'] != 'SUCCEEDED':
                raise RuntimeError(f'{rot} falhou: {t.get("task_error")}')
            return t
        time.sleep(10)


def etapa(nome, tipo, corpo):
    if nome not in est:
        est[nome] = pedir(tipo, corpo)['result']
        json.dump(est, open(EST, 'w'), indent=1)
    return esperar(tipo, est[nome], nome)


def baixar(u, arq):
    p = os.path.join(SAI, arq)
    if not os.path.exists(p):
        urllib.request.urlretrieve(u, p)
    print('ok', arq, os.path.getsize(p), flush=True)


def modelo(i):
    tri, alto, humano = MODELOS[i]
    img = json.load(open(os.path.join(AQUI, f'{i}.json')))['id']
    corpo = {'input_task_id': img, 'ai_model': os.environ.get('MESHY_IA_' + i, MODELO_IA), 'target_polycount': tri,
             'topology': 'triangle', 'should_remesh': True, 'should_texture': True, 'enable_pbr': os.environ.get('MESHY_PBR', '1') == '1',
             'texture_resolution': os.environ.get('MESHY_TEX', '4k')}
    if corpo['ai_model'] != 'meshy-6-lite':
        corpo['remove_lighting'] = True
    if humano and i not in SEM_APOSE:
        corpo['pose_mode'] = 'a-pose'
    t = etapa(f'{i}_modelo', 'image-to-3d', corpo)
    baixar(t['model_urls']['glb'], f'{i}.glb')
    if not humano and not RIG_TODOS:
        return
    try:
        r = etapa(f'{i}_rig', 'rigging', {'input_task_id': est[f'{i}_modelo'], 'height_meters': alto})
    except RuntimeError as e:
        print(e, '(fica sem esqueleto)', flush=True)
        return
    baixar(r['result']['rigged_character_glb_url'], f'{i}_rig.glb')
    ba = r['result'].get('basic_animations') or {}
    if ba.get('walking_glb_url'):
        baixar(ba['walking_glb_url'], f'{i}_andar.glb')
    for nome, aid in ACOES.items():
        a = etapa(f'{i}_anim_{nome}', 'animations', {'rig_task_id': est[f'{i}_rig'], 'action_id': aid})
        baixar(a['result']['animation_glb_url'], f'{i}_{nome}.glb')


if __name__ == '__main__':
    os.makedirs(SAI, exist_ok=True)
    with ThreadPoolExecutor(4) as ex:
        for f in [ex.submit(modelo, i) for i in (sys.argv[1:] or MODELOS)]:
            try:
                f.result()
            except Exception as e:
                print('ERRO', e, flush=True)
