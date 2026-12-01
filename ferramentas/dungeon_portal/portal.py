"""Dungeon das 3 etapas (16/11, o dono: "faça um modelo pro npc das DGs, será um portal pequeno, vai abrir uma janela pra
confirmar a Dungeon e a dificuldade da mesma"). O Guardiao (NPC 913) vira um portal pequeno.
python3 portal.py conceito      -> pa.png e pb.png (2 opcoes de arte, Meshy text-to-image) e os .json
python3 portal.py 3d <pa|pb>    -> 3d/<id>.glb (Meshy latest, ~3000 triangulos, textura 4k PBR; sem rig), igual a rodada 3
                                   dos bosses; depois: python3 juntar_portal.py <id>
Chave em ~/casa/trabalho/.segredos/meshy."""
import json, os, sys, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'dungeon_bosses'))
BASE = ('MU Online fantasy MMORPG dungeon entrance prop, small standalone portal on a round stone base, game concept art, '
        'single object, full view, three quarter view, centered, plain dark background, high detail, polished, no characters, '
        'no text, no watermark, no UI')
P = {
    'pa': 'Small obsidian arch portal: black volcanic glass arch with silver runes and two silver skull ornaments, a swirling '
          'violet and blue magic vortex inside the arch, small floating rune stones, cracked obsidian base',
    'pb': 'Small ancient stone ring portal: weathered grey stone ring gate with carved bone and skull details, green soul fire '
          'braziers on both sides, swirling green and black vortex in the middle, mossy broken steps',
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
    m.MODELOS = {i: (3000, 2.6, False)}
    m.modelo(i)


if __name__ == '__main__':
    conceito() if sys.argv[1] == 'conceito' else tres_d(sys.argv[2])
