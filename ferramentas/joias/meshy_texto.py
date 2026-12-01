# Joia nova pelo Meshy (texto -> 3D): preview (20 creditos) e refine com textura (10). Chave em ~/casa/trabalho/.segredos/meshy.
# python3 meshy_texto.py <nome> "<prompt da forma>" "<prompt da textura>"   baixa 3d/<nome>.glb e 3d/<nome>-miniatura.png
import sys, json, time, pathlib, urllib.request
CH = pathlib.Path.home().joinpath("casa/trabalho/.segredos/meshy").read_text().strip()
API = "https://api.meshy.ai/openapi/v2/text-to-3d"
D = pathlib.Path(__file__).parent / "3d"

def pedir(url, corpo=None):
    req = urllib.request.Request(url, json.dumps(corpo).encode() if corpo else None,
                                 {"Authorization": "Bearer " + CH, "Content-Type": "application/json"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=120))
    except urllib.error.HTTPError as e:
        sys.exit("erro %d: %s" % (e.code, e.read().decode()[:400]))

def esperar(tid):
    while True:
        t = pedir(API + "/" + tid)
        if t["status"] in ("SUCCEEDED", "FAILED", "CANCELED"):
            return t
        time.sleep(10)

nome, forma, textura = sys.argv[1:4]
p = esperar(pedir(API, {"mode": "preview", "prompt": forma, "art_style": "realistic", "ai_model": "latest",
                        "topology": "triangle", "target_polycount": 4000, "should_remesh": True})["result"])
(D / (nome + "-preview.json")).write_text(json.dumps(p, indent=1))
print("preview", p["status"], p.get("task_error"))
if p["status"] != "SUCCEEDED":
    sys.exit(1)
urllib.request.urlretrieve(p["thumbnail_url"], D / (nome + "-preview.png"))
r = esperar(pedir(API, {"mode": "refine", "preview_task_id": p["id"], "texture_prompt": textura, "enable_pbr": True})["result"])
(D / (nome + ".json")).write_text(json.dumps(r, indent=1))
print("refine", r["status"], r.get("task_error"))
if r["status"] == "SUCCEEDED":
    urllib.request.urlretrieve(r["model_urls"]["glb"], D / (nome + ".glb"))
    urllib.request.urlretrieve(r["thumbnail_url"], D / (nome + "-miniatura.png"))
    print("baixou", D / (nome + ".glb"))
