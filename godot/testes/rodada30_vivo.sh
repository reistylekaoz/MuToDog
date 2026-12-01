#!/bin/bash
# Rodada 30 (barra de boss contra o OpenMU de verdade): todo boss grande agora tem a disputa de dano e manda a barra
# do topo (C1 FA 01). O GM (testgmDk) cria um Red Dragon (44), um Selupan (459) e um Illusion of Kundun 7 (275) em
# Lorencia, bate em cada um e o cliente mostra a barra (barra_boss.atualizar imprime "TESTE boss barra <nome>...").
# A barra depende do servidor (DisputaDano.Bosses), por isso o teste e ao vivo. Uso: testes/rodada30_vivo.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
SEG=${1:-130}
# mapa limpo: os bosses tem vida enorme e ficam presos no ponto (nao morrem), entao sobram de uma rodada pra outra
export USER=${USER:-$(whoami)}
python3 -c "import sys; sys.path.insert(0, '$RAIZ/ferramentas'); import painel_dourados as p; p.reiniciar()" 2>&1 | tail -1
until [ -S "$RAIZ/sockmu/44405" ]; do sleep 2; done
SAIDA=$(MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
  timeout $((SEG + 30)) "$GODOT" --headless --path . -- \
  --auto testgm,testgm,testgmDk \
  --roteiro "e:7;d:/move_testgmDk_0_170_100;e:3;d:/createmonster_44;e:4;X:44;e:8;q;X:0;d:/move_testgmDk_0_170_160;e:7;d:/move_testgmDk_0_170_100;e:2;d:/createmonster_459;e:4;X:459;e:8;q;X:0;d:/move_testgmDk_0_170_160;e:7;d:/move_testgmDk_0_170_100;e:2;d:/createmonster_275;e:4;X:275;e:8;q;X:0" \
  --sair "$SEG" 2>&1 | grep --line-buffered -E "TESTE boss barra|TESTE roteiro (diz|bate|barra)")
echo "$SAIDA"
echo "---"
falhas=0
for par in "44:Red Dragon" "459:Selupan" "275:Kundun"; do
  nome=${par#*:}
  if echo "$SAIDA" | grep -q "TESTE boss barra $nome"; then
    echo "ok    barra apareceu pro $nome"
  else
    echo "FALHA barra NAO apareceu pro $nome"
    falhas=$((falhas + 1))
  fi
done
echo "falhas: $falhas"
