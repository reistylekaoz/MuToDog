#!/bin/bash
# Export Web com os mapas de fora (PacoteMapa.FORA) em pacotes a parte.
# Uso: bash testes/exportar_web.sh [pasta em build/, padrao web_novo]
# Grava build/<pasta>/index.* e build/<pasta>/mapas/mundo<N>.pck; modelos/ aponta pro de build/web.
# O site le build/web direto: exporte em web_novo, teste, e so depois copie pra web.
# Depois de copiar pra web, rode testes/publicar_pc.sh: o launcher do PC pega a mesma versao.
set -e
cd "$(dirname "$0")/.."
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
# textura da Sephora (2048, Tripo) em WebP com perda: 5,8 MB a menos no index.pck (09/11)
sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=0.7$/compress\/lossy_quality=0.85/" dados/boss/sephora_tripo_image_*.jpg.import 2>/dev/null || true
# modelos da Dungeon das 3 etapas (rodada 3, 15/11: textura 1024 com PBR) em WebP com perda 0,85: sem isso o mundo2.pck passava de 80 MB
sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=0.7$/compress\/lossy_quality=0.85/" dados/boss/dg_*.jpg.import 2>/dev/null || true
# pecas grandes do tema 3 (fundo de obsidiana, ruido do material) em WebP com perda 0,9: ~2 MB a menos (14/11)
for f in $(find dados/hud/tema3 -name "*.png" -size +60k); do
  sed -i "s/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=0.7$/compress\/lossy_quality=0.9/" $f.import 2>/dev/null || true
done
D=build/${1:-web_novo}
FORA=$(grep -o 'const FORA := \[[0-9, ]*\]' scripts/pacote_mapa.gd | grep -o '[0-9]\+' | tr '\n' ' ')
# 0 = PacoteMapa.MONSTROS: os monstros dos eventos (dados/monstros_mapa.json "0"), baixados quando um aparece
FORA="$FORA 0"
# 990 = PacoteMapa.AURA: as texturas da aura por forca (efeitos/aura), baixadas na primeira aura (14/11)
FORA="$FORA 990"
# 991 = PacoteMapa.AZUL: as pecas do azul de 09/11 (dados/hud/janela), so com ?tema=azul (14/11: o padrao e o tema 3)
FORA="$FORA 991"
# 992 = PacoteMapa.INVOCACAO: os bichos da Summoner (dados/efeitos/summon_*, facas da Neil), na primeira invocacao (14/11)
FORA="$FORA 992"
# presets Mapa<N>: so os arquivos de dados/mundo<N> (refeitos a cada export, os dados mudam)
python3 - $FORA <<'PY'
import os, re, sys
cfg = open('export_presets.cfg').read()
cfg = re.split(r'\n\[preset\.\d+\]\n\nname="Mapa', cfg)[0].rstrip('\n') + '\n'
# o Web deixa de fora os mapas que vao em pacote
# os monstros de cada mapa novo (dados/monstros_mapa.json) vao no pacote do mapa, nao no index.pck
import json
mons = json.load(open('dados/monstros_mapa.json')) if os.path.exists('dados/monstros_mapa.json') else {}
import glob
# o modelo e as texturas que o conversor tirou dele (<nome>_0.png, <nome>_1.png ...)
def arquivos_mons(m):
    return [f'dados/personagens/{m}.glb'] + sorted(f for f in glob.glob(f'dados/personagens/{m}_*.png') if re.fullmatch(re.escape(m) + r'_\d+\.png', os.path.basename(f)))
# modelos de fora do conversor que so aparecem num mapa: vao no pacote dele (12/11: os goblins do bau so no Deep Dungeon)
# 15/11: os subchefes e bosses da Dungeon das 3 etapas (dg_*, ferramentas/dungeon_bosses/juntar.py) tambem
# 16/11: a dungeon vai pro Dungeon original (mapa 90, pasta mundo91): os dg_* vao no pacote dele; o portal (dg_pb e o
# vortice/fogo) fica no Deep Dungeon
PORTAL = sorted(f for f in glob.glob('dados/boss/dg_p*') if f.endswith(('.glb', '.jpg', '.png')))
EXTRA = {'2': sorted(glob.glob('dados/boss/goblin_*.glb')) + sorted(glob.glob('dados/boss/goblin_*_Image_0.jpg')) + PORTAL,
         # 24/11: o portal tambem no 91 (nasce onde cai o ultimo chefe de cada andar)
         '91': sorted(f for f in glob.glob('dados/boss/dg_*') if f.endswith(('.glb', '.jpg', '.png'))),
         '990': sorted(glob.glob('efeitos/aura/*.webp')),
         '992': sorted(f for n in ['summon_sahamutt', 'summon_neil', 'summon_lagul', 'nelleff_nife01', 'nell_nifegrund01']
                       for f in [f'dados/efeitos/{n}.glb'] + glob.glob(f'dados/efeitos/{n}_[0-9].png'))}
# so no pacote (o Web ja deixa dados/hud/janela/* de fora no export_presets.cfg)
SO_PACOTE = {'991': sorted(os.path.join(r, x) for r, _, f in os.walk('dados/hud/janela') for x in f if x.endswith('.png'))}
fora_mons = sorted({a for n in sys.argv[1:] for m in mons.get(n, []) for a in arquivos_mons(m)} | {a for n in sys.argv[1:] for a in EXTRA.get(n, [])})
cfg = re.sub(r'exclude_filter="((dados/mundo\d+/\*|dados/personagens/\w+\.(glb|png)|dados/boss/(goblin|dg)_\w+\.(glb|jpg|png)|efeitos/aura/\w+\.webp|dados/efeitos/(summon_\w+|nelleff_nife01\w*|nell_nifegrund01\w*)\.(glb|png)),)*', 'exclude_filter="' + ''.join(f'dados/mundo{n}/*,' for n in sys.argv[1:]) + ''.join(f'{a},' for a in fora_mons), cfg, count=1)
base = max(int(i) for i in re.findall(r'^\[preset\.(\d+)\]', cfg, re.M)) + 1
opcoes = re.search(r'\[preset\.0\.options\]\n(.*?)(?=\n\[|\Z)', cfg, re.S).group(1).strip()
for k, n in enumerate(sys.argv[1:]):
    fs = sorted('res://' + os.path.join(r, x) for r, _, f in os.walk(f'dados/mundo{n}') for x in f if x.endswith(('.png', '.glb', '.mp3', '.wav')))
    fs += ['res://' + a for m in mons.get(n, []) for a in arquivos_mons(m)]
    fs += ['res://' + a for a in EXTRA.get(n, [])]
    fs += ['res://' + a for a in SO_PACOTE.get(n, [])]
    i = base + k
    cfg += f'''
[preset.{i}]

name="Mapa{n}"
platform="Web"
runnable=false
dedicated_server=false
custom_features=""
export_filter="resources"
export_files=PackedStringArray({", ".join(f'"{x}"' for x in fs)})
include_filter="dados/mundo{n}/*.json"
exclude_filter=""
export_path=""

[preset.{i}.options]

{opcoes}
'''
open('export_presets.cfg', 'w').write(cfg)
PY
mkdir -p $D/mapas
# os bonecos do conversor tem 1 quadro por segundo: importar a 1 qps guarda os mesmos quadros
# (o padrao de 30 qps reamostra e deixa cada boneco de classe 4x maior; o index.pck passava de 80 MB)
sed -i 's|^animation/fps=30$|animation/fps=1|' dados/personagens/*.glb.import
$G --headless --import >/dev/null 2>&1 || true
$G --headless --export-release "Web" $D/index.html 2>&1 | grep -i "error" || true
for n in $FORA; do
  $G --headless --export-pack "Mapa$n" $D/mapas/mundo$n.pck 2>&1 | grep -i "error" || true
done
[ "$D" != build/web ] && [ ! -e $D/modelos ] && ln -s ../web/modelos $D/modelos
ls -la $D/index.pck $D/mapas/
[ "$D" = build/web ] && bash testes/publicar_pc.sh
