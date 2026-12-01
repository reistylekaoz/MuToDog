#!/usr/bin/env python3
# Publica o cliente MuMain pro launcher (MuTD.exe) baixar do mu-estudo.
# Uso: python3 publicar_cliente.py <versao> <pasta> [<pasta> ...]
#      python3 publicar_cliente.py --so-launcher   (troca so o launcher no versao.json que ja esta no ar)
#   O launcher (publicado/MuTD.exe, que publicar_launcher.sh compila) vai junto como "launcher": quem abre
#   um launcher com outro sha256 baixa este e se troca sozinho.
#   As pastas sao camadas: a de baixo e o cliente oficial (mumain-dist/cliente), as de cima
#   as nossas mudancas (dados ou Main.exe compilado); arquivo de cima substitui o de baixo.
# Grava godot/build/web/baixar/mumain/versao.json e arquivos/<sha256>[.gz] (pelo conteudo: nome com
# espaco ou ! nao quebra a URL; gzip so quando encolhe 10% ou mais). O que ja existe nao e regravado;
# o que nenhum arquivo da versao usa mais e apagado.
import gzip, hashlib, json, os, sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DESTINO = RAIZ / "godot/build/web/baixar/mumain"
# connect server do cliente 2.04d (o MuMain). Tem que ficar entre 44288 e 44543: fora disso o MuMain acha
# que e servidor de jogo e criptografa (IsGameServerPort no WSclient.cpp); o chat ele fixa em 55980.
# Servidor do MU Estudo (o mesmo do cliente Godot): connect 44406 (Open Source Client), jogo 45901-45906,
# chat 45980. O launcher escuta 55980 aqui e leva pra 45980 no servidor (REMOTAS).
# (O OpenMU original, servidor-original.sh, era 44506, 55901-55906 e 55980.)
CONNECT = 44406
PORTAS = [44406, 45901, 45902, 45903, 45904, 45905, 45906, 55980]
REMOTAS = {"55980": 45980}

LAUNCHER = Path(__file__).resolve().parent / "publicado/MuTD.exe"
saida = DESTINO / "arquivos"
saida.mkdir(parents=True, exist_ok=True)


def guardar(nome, dados):
    """Grava o arquivo pelo sha256 (gz quando encolhe 10%) se ainda nao existe; devolve (entrada, blob, novo)."""
    sha = hashlib.sha256(dados).hexdigest()
    novo = False
    if (saida / (sha + ".gz")).exists():
        comp_tam, gz = (saida / (sha + ".gz")).stat().st_size, True
    elif (saida / sha).exists():
        comp_tam, gz = 0, False
    else:
        novo = True
        comp = gzip.compress(dados, 6, mtime=0)
        gz = len(comp) <= len(dados) * 0.9
        (saida / (sha + (".gz" if gz else ""))).write_bytes(comp if gz else dados)
        comp_tam = len(comp) if gz else 0
    return {"nome": nome, "tam": len(dados), "sha256": sha, "gz": gz, "tamGz": comp_tam}, sha + (".gz" if gz else ""), novo


def gravar(manifesto):
    tmp = DESTINO / "versao.json.parte"
    tmp.write_text(json.dumps(manifesto, separators=(",", ":")))
    os.replace(tmp, DESTINO / "versao.json")


if sys.argv[1:] == ["--so-launcher"]:
    manifesto = json.loads((DESTINO / "versao.json").read_text())
    velho = manifesto.get("launcher")
    manifesto["launcher"], blob, _ = guardar(LAUNCHER.name, LAUNCHER.read_bytes())
    gravar(manifesto)
    usados = {a["sha256"] + (".gz" if a["gz"] else "") for a in manifesto["arquivos"]}
    if velho and velho["sha256"] + (".gz" if velho["gz"] else "") not in usados | {blob}:
        (saida / (velho["sha256"] + (".gz" if velho["gz"] else ""))).unlink(missing_ok=True)
    print(f"launcher {manifesto['launcher']['sha256'][:12]} no ar ({LAUNCHER.stat().st_size / 1048576:.1f} MB)")
    sys.exit(0)

versao, camadas = sys.argv[1], [Path(p) for p in sys.argv[2:]]
arquivos = {}
for camada in camadas:
    for f in sorted(camada.rglob("*")):
        if f.is_file():
            arquivos[f.relative_to(camada).as_posix()] = f

lista, novos, usados = [], 0, set()
for nome, f in sorted(arquivos.items()):
    entrada, blob, novo = guardar(nome, f.read_bytes())
    novos += novo
    usados.add(blob)
    lista.append(entrada)
launcher = None
if LAUNCHER.exists():
    launcher, blob, _ = guardar(LAUNCHER.name, LAUNCHER.read_bytes())
    usados.add(blob)

for velho in saida.iterdir():
    if velho.name not in usados:
        velho.unlink()

manifesto = {"versao": versao, "connect": CONNECT, "portas": PORTAS, "remotas": REMOTAS, "arquivos": lista}
if launcher:
    manifesto["launcher"] = launcher
gravar(manifesto)
total = sum(a["tamGz"] if a["gz"] else a["tam"] for a in lista)
print(f"{versao}: {len(lista)} arquivos, {novos} gravados agora, {total / 1048576:.0f} MB pra baixar do zero")
