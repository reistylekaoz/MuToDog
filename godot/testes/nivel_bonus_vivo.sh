#!/bin/bash
# Bonus de +13/+14/+15 (ferramentas/openmu-nivel-bonus.patch) contra o OpenMU daqui (../servidor.sh ligar-teste).
# Entra com o test1Dk e mostra a vida maxima que o servidor manda. Rode 2x: sem e com o equipamento +13 a +15
# (troque pelo banco com a conta fora do jogo); a diferenca e a soma da tabela (anel +15 = 300, luva +13 = 600).
# Uso: testes/nivel_bonus_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 60 "$GODOT" --headless --path . -- --auto test1,test1,test1Dk --sair 8 2>&1 \
  | grep -oE "TESTE entrou .*|SCRIPT ERROR.*|REDE erro.*" | grep -oE "\"vida_max\": [0-9]+|SCRIPT ERROR.*|REDE erro.*|conta.*"
