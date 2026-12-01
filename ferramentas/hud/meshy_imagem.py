"""Imagem pela API do Meshy (text-to-image), pra material da HUD (08/11).
python3 meshy_imagem.py <nome> "<prompt>" [proporcao 1:1]  -> ferramentas/hud/meshy/<nome>.png e <nome>.json
A chave mora em ~/casa/trabalho/.segredos/meshy (nunca sai daqui)."""
import json, os, sys, time, urllib.request

nome, prompt = sys.argv[1], sys.argv[2]
prop = sys.argv[3] if len(sys.argv) > 3 else '1:1'
k = open(os.path.expanduser('~/casa/trabalho/.segredos/meshy')).read().strip()
k = k.split('=', 1)[1] if '=' in k else k
H = {'Authorization': 'Bearer ' + k, 'Content-Type': 'application/json'}
URL = 'https://api.meshy.ai/openapi/v1/text-to-image'
aqui = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'meshy')


def pedir(url, dados=None):
    r = urllib.request.Request(url, data=json.dumps(dados).encode() if dados else None, headers=H)
    return json.load(urllib.request.urlopen(r))


try:
    t = pedir(URL, {'ai_model': 'nano-banana', 'prompt': prompt, 'aspect_ratio': prop})
except urllib.error.HTTPError as e:
    sys.exit('erro %d %s' % (e.code, e.read().decode()[:300]))
tid = t['result']
while True:
    t = pedir(URL + '/' + tid)
    if t['status'] in ('SUCCEEDED', 'FAILED', 'CANCELED', 'EXPIRED'):
        break
    time.sleep(4)
json.dump(t, open(os.path.join(aqui, nome + '.json'), 'w'), indent=1)
if t['status'] != 'SUCCEEDED':
    sys.exit('falhou: %s' % t.get('task_error'))
for i, u in enumerate(t['image_urls']):
    urllib.request.urlretrieve(u, os.path.join(aqui, nome + ('' if i == 0 else '_%d' % i) + '.png'))
print('ok', nome, len(t['image_urls']), 'imagem(ns)')
