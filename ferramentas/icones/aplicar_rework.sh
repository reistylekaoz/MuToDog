#!/bin/bash
# Folhas de icone de skill em HD com rework -> godot/dados/hud/hd/ (o jogo usa no lugar da original, mesmo recorte).
# ampliar.py 4x (rede forte) + rework.py; master_icones_apagados = cinza do rework (0,56 x luminancia + 3, igual a original).
# Uso: bash ferramentas/icones/aplicar_rework.sh   (depois exporte o jogo)
set -e
cd "$(dirname "$0")/../.."
PY=$HOME/casa/trabalho/.ferramentas/esrgan/bin/python
export TORCH_CPP_LOG_LEVEL=ERROR
T=saida/icones_rework; mkdir -p $T/orig $T/hd godot/dados/hud/hd
for n in skill1 skill2 skill3 master_icones; do cp godot/dados/hud/$n.png $T/orig/; done
$PY ferramentas/ampliar.py $T/orig $T/hd --escala 4 --rede forte | tail -1
for n in skill1 skill2 skill3 master_icones; do
  $PY ferramentas/icones/rework.py $T/orig/$n.png $T/hd/$n.png godot/dados/hud/hd/$n.png
done
$PY - <<'P'
import numpy as np
from PIL import Image
a = np.asarray(Image.open('godot/dados/hud/hd/master_icones.png').convert('RGBA')).astype(float)
l = a[..., :3] @ [0.299, 0.587, 0.114] * 0.56 + 3
Image.fromarray(np.dstack([l, l, l, a[..., 3]]).clip(0, 255).astype(np.uint8)).save('godot/dados/hud/hd/master_icones_apagados.png')
P
ls -la godot/dados/hud/hd
