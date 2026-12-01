#!/bin/bash
# Sephora e a disputa de dano ao vivo (06/11/2026) contra o OpenMU daqui (../servidor.sh ligar-teste), com o
# DisputaDano.cs no servidor e o monstro 900 no banco (ferramentas/sephora_openmu.py), em Devias 3 (222,216).
#   A testgmDk   GM: so leva os outros dois pra perto dela (o GM bate demais e mata antes do teste)
#   B test400Dl  bate e lidera; depois para e se afasta uns 25 tiles: 5 s depois perde o dano acumulado e o C assume
#                ("TESTE boss lider agora test1Dk"); volta e bate de novo, com o dano comecando do zero
#   C test1Dk    bate o tempo todo (o segundo colocado)
# Cada um mostra a barra (q:) e quem leva o drop. Grava dados/gravacao_sephora{a,b,c}.txt (fotos pelo tela_jogo.mjs).
# FOTOS=<pasta> roda o C com tela no Xvfb :77 e tira foto em cada q (c-1.png, c-2.png ...).
# Uso: testes/sephora_vivo.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
SEG=${1:-130}
roda() {
  : > dados/gravacao_sephora$3.txt
  MU_GRAVAR=$PWD/dados/gravacao_sephora$3.txt MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout $((SEG + 30)) "$GODOT" ${4:---headless} --path . -- --auto "$1" --roteiro "$2" --sair "$SEG" 2>&1 \
    | grep --line-buffered -E "TESTE (roteiro|boss|mapa mudou|boss|mirando|entrou|item no chao)|ERROR|SCRIPT" \
    | grep --line-buffered -v "TESTE objeto" | sed -u "s/^/[$3] /"
}
roda testgm,testgm,testgmDk "e:12;d:/move_testgmDk_2_212_208;e:2;d:/move_test400Dl_2_225_213;e:2;d:/move_test1Dk_2_220_219;e:80" a &
sleep 3
roda test400,test400,test400Dl "e:24;X:900;e:20;q;X:0;w:209,207;e:3;q;e:4;q;e:4;q;w:224,214;X:900;e:10;q" b &
sleep 3
RC="e:22;X:900;e:16;q;e:4;q;e:4;q;e:4;q;e:4;q;e:12;q"
if [ -n "$FOTOS" ]; then
  mkdir -p "$FOTOS"; n=0
  RC=$(echo "$RC" | tr ';' '\n' | while read -r p; do [ "$p" = q ] && { n=$((n+1)); p="q:$FOTOS/c-$n.png"; }; printf '%s;' "$p"; done)
  DISPLAY=${DISPLAY:-:77} roda test1,test1,test1Dk "${RC%;}" c "--rendering-driver opengl3 --resolution 1280x720" &
else
  roda test1,test1,test1Dk "$RC" c &
fi
wait
echo "fim"
