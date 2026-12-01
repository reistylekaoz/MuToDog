#!/bin/bash
# A Sephora volta pro portao de Devias 3 (06/11/2026, pedido do Murilo: "faz ela voltar pro portao").
#   A testgmDk   GM: leva o B pra perto dela (222,216), depois pra cidade (ninguem olhando: ela aparece no ponto)
#                e de volta pra perto do portao
#   B test400Dl  bate e vai recuando pro oeste de 3 em 3 tiles: ela segue ate 12 tiles do ponto, larga ele e volta
#                ("TESTE roteiro boss ... em" mostra onde ela esta) e espera o GM levar e trazer
# Uso: testes/sephora_volta.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
SEG=${1:-260}
roda() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout $((SEG + 30)) "$GODOT" --headless --path . -- --auto "$1" --roteiro "$2" --sair "$SEG" 2>&1 \
    | grep --line-buffered -E "TESTE (roteiro (boss|anda)|mapa mudou)|SCRIPT" | sed -u "s/^/[$3] /"
}
roda testgm,testgm,testgmDk "e:12;d:/move_test400Dl_2_224_214;e:140;d:/move_test400Dl_2_218_60;e:30;d:/move_test400Dl_2_214_210;e:60" a &
sleep 3
P="e:20;q;X:900;e:6;q"
for xy in 219,213 216,212 213,211 210,210 207,209 204,208; do P="$P;X:0;w:$xy;e:2;X:900;e:3;q"; done
P="$P;X:0;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q;e:4;q"
roda test400,test400,test400Dl "$P" b
wait
echo "fim"
