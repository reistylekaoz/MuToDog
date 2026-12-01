"""Boneco de treino em Lorencia (16/11, o dono: "Faz um dummy na saída de baixo de lorencia, onde o jogador pode bater e
testar o dano do personagem"). Monstro 924 no servidor (dummy_openmu.py), modelo aqui.
python3 dummy.py conceito   -> d1.png (Meshy text-to-image) e d1.json
python3 dummy.py 3d d1      -> 3d/d1.glb (Meshy latest, ~1500 triangulos, sem rig); depois: python3 dummy.py juntar d1
python3 dummy.py juntar d1  -> godot/dados/boss/dg_dummy.glb (textura 512, o cliente anima por codigo)
Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'dungeon_bosses'))
BASE = ('MU Online fantasy MMORPG prop, game concept art, single object, full view, three quarter view, centered, plain dark '
        'background, high detail, polished, no characters, no text, no watermark, no UI')
P = {
    'd1': 'Medieval combat training dummy: thick wooden post on a round stone base, straw-stuffed burlap body with rope bindings, '
          'a dented iron helmet and a battered iron chest plate with gold trim, two short wooden arms, a few arrows stuck in it, '
          'small red target painted on the chest',
}


def conceito():
    import meshy_3d as m
    API = 'text-to-image'
    ids = {c: m.pedir(API, {'ai_model': 'nano-banana', 'prompt': P[c] + '. ' + BASE, 'aspect_ratio': '1:1'})['result'] for c in P}
    for c, tid in ids.items():
        while (t := m.pedir(f'{API}/{tid}'))['status'] not in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
            time.sleep(5)
        json.dump(t, open(os.path.join(AQUI, f'{c}.json'), 'w'), indent=1)
        if t['status'] == 'SUCCEEDED':
            urllib.request.urlretrieve(t['image_urls'][0], os.path.join(AQUI, f'{c}.png'))
        print(c, t['status'], t.get('consumed_credits'), flush=True)


def tres_d(i):
    import meshy_3d as m
    m.AQUI, m.SAI = AQUI, os.path.join(AQUI, '3d')
    os.makedirs(m.SAI, exist_ok=True)
    m.EST = os.path.join(m.SAI, 'tarefas.json')
    m.est = json.load(open(m.EST)) if os.path.exists(m.EST) else {}
    m.MODELOS = {i: (1500, 2.0, False)}
    m.modelo(i)


if __name__ == '__main__':
    {'conceito': lambda: conceito(), '3d': lambda: tres_d(sys.argv[2])}[sys.argv[1]]()
