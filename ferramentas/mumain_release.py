#!/usr/bin/env python3
# Baixa o release mumain-<n> do MuToDog (feito pelo workflow MuMain) e monta as camadas do launcher:
# mumain-dist/build/windows (Main.exe e DLLs, sem Data/ e fonts/), mumain-dist/build/linux (pra testar aqui) e
# mumain-dist/build/data (telas RmlUi do repositorio local ~/casa/trabalho/mutodog-mumain).
# Depois publica: cliente + build/windows + dream (publicar_cliente.py). Quem ja tem o cliente baixa so o que mudou.
# Uso: python3 ferramentas/mumain_release.py [n] [--nao-publicar] [--nome=v1.0]   (sem n: o release mumain mais novo;
# --nome poe o nome da versao no launcher, ex.: "MuMain v1.0 (mumain-35)", rodada 22)
import io, json, os, shutil, subprocess, sys, tarfile, urllib.request
from pathlib import Path
RAIZ = Path(__file__).resolve().parents[1]
API = "https://api.github.com/repos/reistylekaoz/MuToDog"
TOKEN = (Path.home() / "casa/trabalho/.segredos/github-mutodog").read_text().strip()

def pedir(url, binario=False):
    h = {"Authorization": f"Bearer {TOKEN}", "Accept": "application/octet-stream" if binario else "application/vnd.github+json"}
    with urllib.request.urlopen(urllib.request.Request(url, headers=h)) as r:
        return r.read()

rels = [r for r in json.loads(pedir(f"{API}/releases?per_page=30")) if r["tag_name"].startswith("mumain-")]
n = [a for a in sys.argv[1:] if not a.startswith("--")]
nome = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--nome=")), None)
rel = next(r for r in rels if not n or r["tag_name"] == f"mumain-{n[0]}")
print(rel["tag_name"], rel["body"])
for a in rel["assets"]:
    alvo = "windows" if "windows" in a["name"] else "linux" if "linux" in a["name"] else None
    if not alvo:
        continue
    pasta = RAIZ / "mumain-dist/build" / alvo
    shutil.rmtree(pasta, ignore_errors=True); pasta.mkdir(parents=True)
    # 24/11: o pacote do Windows tem ~600 MB (pdb) e o download na memoria travou 2 vezes; MU_TAR_WINDOWS=<arquivo>
    # usa um ja baixado (curl -C - retoma)
    local = os.environ.get("MU_TAR_" + alvo.upper())
    with (tarfile.open(local) if local else tarfile.open(fileobj=io.BytesIO(pedir(a["url"], True)))) as t:
        t.extractall(pasta, filter="data")
    for fora in ("Data", "fonts"):
        shutil.rmtree(pasta / fora, ignore_errors=True)
    for f in [*pasta.glob("*.map"), *pasta.glob("*.pdb"), *pasta.glob("*.lib"), *pasta.glob("*.a")]:
        f.unlink()  # so pra depurar; o jogo nao usa
    (pasta / "release-version.txt").write_text(rel["tag_name"] + "\n")
    print(alvo, sum(1 for f in pasta.rglob("*") if f.is_file()), "arquivos")
# Telas RmlUi do MuToDog (Data/Interface/RmlUi do repositorio): o pacote do release nao leva Data/, entao vao numa
# camada propria. So o que mudou em relacao ao cliente tem sha novo, entao so isso e baixado.
dados = RAIZ / "mumain-dist/build/data/Data/Interface/RmlUi"
shutil.rmtree(dados.parents[2], ignore_errors=True)
shutil.copytree(Path.home() / "casa/trabalho/mutodog-mumain/src/bin/Data/Interface/RmlUi", dados)
if "--nao-publicar" not in sys.argv:
    d = RAIZ / "mumain-dist"
    subprocess.run([sys.executable, str(RAIZ / "pc/launcher-mumain/publicar_cliente.py"),
                    f"{nome + ' (' + rel['tag_name'] + ')' if nome else rel['tag_name']} visual dream 1 + tema Obsidiana com HUD e janelas + F10 em grade, Reset System, Coleções (vitrine, carrinho com zen), Alma (pontos por reset), Eventos (H), barra do boss com a disputa, Log de caça (K), Gear Score (GS e coleções nos buffs), Missões do Zoak (T, rastreio arrastável), nomes e ícones dos NPCs (também no minimapa), Mercado (F10, vender no jogo), Baú de joias (F10, Ctrl + botão direito guarda), joias da casa (arrastar em cima do item), caixas, brincos e pet (casas novas no inventário), tiers dos excelentes (Comum a Lendário), bônus de +13 a +15, Deep Dungeon e Crimson Icarus no lugar do Dungeon e do Icarus, Séphora com aura e golpe especial, Zoak sábio, goblins, monstros da Deep Dungeon e Boneco de Treino nos modelos do estudo, corte automático abaixo de 25 FPS (MSAA e sombras) + fonte nítida em 1080p e texto nítido nas janelas do estudo (Missões, Coleções, Alma, Mercado, F10 e as outras) + câmera na roda do mouse (perto e longe), MU HELPER na barra de baixo, janela C e Log de caça mais legíveis, rastreio das missões na borda da tela", str(d / "cliente"), str(d / "build/windows"), str(d / "build/data"), str(d / "dream")], check=True)
