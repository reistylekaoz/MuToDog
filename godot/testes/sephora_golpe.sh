#!/bin/bash
# Golpe especial da Sephora ao vivo (07/11/2026) contra o OpenMU daqui (../servidor.sh ligar-teste), com o
# GolpeBoss.cs no servidor. 8 s depois do primeiro dano ela marca um circulo embaixo de cada jogador perto (Chuva
# de Cinzas) e 3 s depois quem ficou dentro morre; a cada 15 s vem o proximo (Coroa de Chamas, Eclipse).
#   A testgmDk   GM: leva os outros dois pra perto dela e fica olhando de longe
#   B test400Dl  bate sem parar (fica dentro do circulo: tem que morrer)
#   C test1Dk    bate, e quando chega o aviso foge 7 tiles pra tras (tem que escapar)
# Confere nas linhas: "TESTE golpe boss ... aviso", "... impacto" e "TESTE eu morri" so no B.
# Uso: testes/sephora_golpe.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
SEG=${1:-60}
roda() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout $((SEG + 30)) "$GODOT" --headless --path . -- --auto "$1" --roteiro "$2" --sair "$SEG" 2>&1 \
    | grep --line-buffered -E "TESTE (roteiro|golpe boss|eu morri|boss lider|entrou)|SCRIPT|ERROR" | sed -u "s/^/[$3] /"
}
roda testgm,testgm,testgmDk "e:12;d:/move_testgmDk_2_200_200;e:2;d:/move_test400Dl_2_225_213;e:2;d:/move_test1Dk_2_220_219;e:40" a &
sleep 3
roda test400,test400,test400Dl "e:24;X:900;e:30" b &
sleep 3
# C: bate ate chegar o aviso (y:) e foge 7 tiles na hora
roda test1,test1,test1Dk "e:22;X:900;y:20,216,224;e:30" c &
wait
echo "fim"
