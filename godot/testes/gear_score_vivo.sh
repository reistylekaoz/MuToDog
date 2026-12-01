#!/bin/bash
# Buff do gear score (ferramentas/openmu-gear-score.patch) contra o OpenMU daqui (../servidor.sh ligar-teste).
# Entra com o test1Dk e mostra a vida maxima que o servidor manda e o gear score que o cliente somou do vestido.
# Rode 2x, trocando o equipamento pelo banco com a conta fora do jogo: a vida muda 4 x a diferenca do gear score
# (vida +GS x 0,10 x 40), se o que mudou nao mexe na vida por outro caminho.
# Uso: testes/gear_score_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 60 "$GODOT" --headless --path . -- --auto test1,test1,test1Dk --sair 8 2>&1 \
  | grep -oE "TESTE entrou .*|TESTE gear score [0-9]+|SCRIPT ERROR.*|REDE erro.*" | grep -oE "\"vida_max\": [0-9]+|gear score [0-9]+|SCRIPT ERROR.*|REDE erro.*"
