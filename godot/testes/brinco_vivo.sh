#!/bin/bash
# Brinco do S21 contra o OpenMU daqui (../servidor.sh ligar-teste, patch ferramentas/openmu-brinco.patch e
# ferramentas/brincos_openmu.py gravado). Antes, com a conta fora do jogo, o par na mochila:
#   ferramentas/dar_item.sh test1 test1 test1Dk 12 449 0 1 && ferramentas/dar_item.sh test1 test1 test1Dk 12 457 0 1
# 1a entrada: veste o Rage Earring esquerdo (12,449) e o direito (12,457) com o botao direito (vao pro 238 e
# pro 237) e mostra o que esta vestido. 2a entrada: o servidor guardou os dois? tira o esquerdo pra mochila.
# Uso: testes/brinco_vivo.sh
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
CONTA=${CONTA:-test1,test1,test1Dk}
rodar() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout 90 "$GODOT" --headless --path . -- --auto "$CONTA" --roteiro "$1" --sair "$2" 2>&1 \
    | grep --line-buffered -E "TESTE (inventario|roteiro)|SCRIPT ERROR|REDE erro" | grep --line-buffered -v "templo"
}
echo "== 1a entrada: veste o par"
rodar "e:3;V;u:12,449;e:3;u:12,457;e:3;V" 30
sleep 4
echo "== 2a entrada: o servidor guardou? tira o esquerdo"
rodar "e:3;V;u:12,449;e:3;V" 20
