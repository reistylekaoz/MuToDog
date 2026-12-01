#!/bin/bash
# Goblins do bau ao vivo (12/11/2026) contra o OpenMU daqui (../servidor.sh ligar-teste), com ferramentas/goblins_openmu.py
# no banco: o testgmDk vai pro Deep Dungeon, cria cada goblin (910 Green, 911 Blue, 912 Red) N vezes, mata e pega o que cair.
# Cada morte tem que soltar 1 item so: Green = ancient ou joia (Shimmer, Luck, Skill); Blue = joia; Red = Box of Luck
# nivel 12 (Kundun +5), Box of Weapon +5, Box of Necklace ou joia. O aviso de morte com o nome sai no log do cliente.
# Uso: testes/goblins_vivo.sh [vezes de cada, padrao 3]      (MONSTROS="912" testa so um)
#      testes/goblins_vivo.sh aviso SEGUNDOS                    espera a invasao de teste (goblins_openmu.py --teste HH:MM,
#                                                               todos em 100,128) e mata os 6: aviso de nascer e de morrer
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
N=${1:-3}
R="e:8;d:/move_testgmDk_1_99_128;e:5"
[ "$1" = aviso ] || for m in ${MONSTROS:-910 911 912}; do for i in $(seq $N); do R="$R;d:/createmonster_$m;e:2;X:$m;e:14;X:0;p;e:5"; done; done
if [ "$1" = aviso ]; then
  R="e:8;d:/move_testgmDk_1_99_128;e:${2:-200}"
  for m in 910 911 912; do R="$R;X:$m;e:25"; done
  SEG=$((30 + ${2:-200} + 80))
else
SEG=$((25 + N * $(echo ${MONSTROS:-910 911 912} | wc -w) * 30))
fi
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout $((SEG + 30)) "$GODOT" --headless --path . -- --auto testgm,testgm,testgmDk --roteiro "$R" --sair "$SEG" 2>&1 \
  | grep --line-buffered -i -E "TESTE (aviso|roteiro (bate|pega)|mapa mudou|item no chao|matou|morreu)|defeated|goblin|ERROR|SCRIPT"
