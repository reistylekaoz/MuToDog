"""Dungeon das 3 etapas (15/11): arte dos subchefes e bosses no Meshy (text-to-image) pro Murilo aprovar.
python3 conceito.py [ids...] -> <id>.png e .json aqui. Chave em ~/casa/trabalho/.segredos/meshy.
Tema de cada etapa = os monstros do Dungeon por nivel (etapa 1: Skeleton Warrior, Larva, Cyclops, Ghost;
etapa 2: Skeleton Archer, Hell Hound, Hell Spider, Elite Skeleton; etapa 3: Thunder Lich, Poison Bull, Dark Knight, Gorgon)."""
import json, os, sys, time, urllib.request
AQUI = os.path.dirname(os.path.abspath(__file__))
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
API = 'https://api.meshy.ai/openapi/v1/text-to-image'
BASE = ('MU Online fantasy MMORPG dungeon boss monster, single creature game concept art, full body, three quarter view, '
        'centered, dark stone dungeon background with torchlight, larger and more ornate than the normal monster, '
        'high detail, polished, no text, no watermark, no UI')
P = {
    # etapa 1
    's1a': 'Giant cyclops brute subboss: huge one-eyed cyclops with rusted iron armor plates, bone trophies, massive spiked club, glowing red eye',
    's1b': 'Phantom ghost lord subboss: tall spectral ghost in tattered dark robes, pale blue ethereal glow, chains and a broken crown, skeletal hands',
    'b1a': 'Skeleton King boss: towering armored skeleton warrior king, ancient bronze crown, cracked bone armor with gold trim, huge two-handed sword, red glowing eyes, larva insects crawling on the cape',
    'b1b': 'Larva Queen boss: enormous bloated poison larva queen with armored chitin segments, skulls embedded in her shell, green venom dripping, small larvae around, skeleton riders bones on her back',
    # etapa 2
    's2a': 'Hell Spider Matriarch subboss: giant black and crimson spider with lava cracks on the abdomen, bone spikes, glowing orange eyes, web strands',
    's2b': 'Alpha Hell Hound subboss: massive three-eyed hell hound with burning mane, iron collar with chains, molten claws, dark red fur and horns',
    'b2a': 'Skeleton General boss: elite skeleton commander in black and silver plate armor, horned helmet, tower shield and long glaive, purple soul fire in the ribcage, tattered war banner',
    'b2b': 'Bone Archer Lord boss: giant skeleton archer with a huge bone longbow, quiver of flaming arrows, hooded dark cloak, silver bone armor, hell hound skull pauldrons',
    # etapa 3
    's3a': 'Thunder Lich Archon subboss: floating undead lich sorcerer in violet and gold robes, crackling blue lightning staff, crown of horns, storm runes',
    's3b': 'Poison Bull Behemoth subboss: colossal armored minotaur bull, toxic green breath, giant battle axe, cracked dark armor with poison vials',
    's3c': 'Dark Knight Commander subboss: fallen dark knight in black spiked full plate armor, crimson cape, cursed greatsword with red flame, glowing helm visor',
    'b3a': 'Gorgon Ancestor final boss: colossal ancient Gorgon demon with stone grey skin and huge bat wings, gold and obsidian armor, many curved horns, giant hammer, glowing yellow eyes, petrifying aura',
    'b3b': 'Gorgon Queen of the Abyss final boss: towering serpent haired gorgon queen, upper body armored in black and gold, snake tail, dark wings, scepter with a burning green gem, lightning and poison mist',
}


def pedir(dados=None, tid=''):
    r = urllib.request.Request(API + ('/' + tid if tid else ''), data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


ids = {c: pedir({'ai_model': 'nano-banana', 'prompt': P[c] + '. ' + BASE, 'aspect_ratio': '1:1'})['result']
       for c in (sys.argv[1:] or P)}
for c, tid in ids.items():
    while (t := pedir(tid=tid))['status'] not in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
        time.sleep(5)
    json.dump(t, open(os.path.join(AQUI, f'{c}.json'), 'w'), indent=1)
    if t['status'] != 'SUCCEEDED':
        print(c, t['status'], t.get('task_error')); continue
    urllib.request.urlretrieve(t['image_urls'][0], os.path.join(AQUI, f'{c}.png'))
    print(c, 'ok', t.get('consumed_credits'), 'creditos', flush=True)
