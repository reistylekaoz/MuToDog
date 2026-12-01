#!/bin/bash
# Excellent Bonus Options (ferramentas/openmu-bonus-excelente.patch) contra o OpenMU daqui (../servidor.sh ligar-teste).
# Entra com o test1Dk e mostra a vida maxima do servidor, as linhas que o cliente tirou da semente e os status que a
# janela C soma. Troque a semente da armadura pelo banco com a conta fora do jogo (PetExperience = (semente + 1) * 16):
# a vida muda 3 x a vitalidade das linhas (Dark Knight: 3 de vida por vitalidade).
# Uso: testes/bonus_excelente_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout 60 "$GODOT" --headless --path . -- --auto test1,test1,test1Dk --sair 8 2>&1 \
  | grep -oE "TESTE entrou .*|TESTE bonus .*|TESTE status dos itens .*|TESTE gear score [0-9]+|SCRIPT ERROR.*|REDE erro.*" \
  | sed -E 's/TESTE entrou .*("vida_max": [0-9]+).*/\1/'
