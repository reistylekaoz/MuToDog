#!/bin/bash
# Dourado marcado como boss no painel (08/11/2026): barra de 10 vidas e disputa de dano como a Sephora, o top 1
# leva o drop. Marca o Golden Tantallos (82) como boss no bosses.json, religa o OpenMU, o testgmDk cria um em
# Lorencia, bate (q: mostra a barra no meio da luta), mata e pega o drop; no fim volta o bosses.json de antes.
#   A testgmDk  GM: cria um Golden Tantallos (82, 32 mil de vida) em Lorencia, deixa o B bater, bate e mata
#   B test1Dk   nivel 11: bate primeiro (a barra tem que aparecer com ele no topo), depois o GM passa na frente
# O drop vai pro top 1 (o GM), uma caixa so das marcadas.
# Uso: testes/boss_dourado_vivo.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
BOSSES=$RAIZ/openmu/src/Startup/bin/Release/bosses.json
SEG=${1:-110}
religa() {
  python3 -c "import sys; sys.path.insert(0, '$RAIZ/ferramentas'); import painel_dourados as p; p.reiniciar()"
  until [ -S "$RAIZ/sockmu/44405" ]; do sleep 2; done
}
ANTES=$(cat "$BOSSES" 2>/dev/null || echo "[]")
echo "[82]" > "$BOSSES"; religa
roda() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout $((SEG + 30)) "$GODOT" --headless --path . -- --auto "$1" --roteiro "$2" --sair "$SEG" 2>&1 \
    | grep --line-buffered -E "TESTE (roteiro|item no chao)|SCRIPT" | grep -v "TESTE objeto" | sed -u "s/^/[$3] /"
}
roda testgm,testgm,testgmDk "e:8;d:/move_testgmDk_0_170_100;e:2;d:/move_test1Dk_0_172_100;e:4;d:/createmonster_82;e:25;q;X:82;e:12;q;X:0;p;e:4;q" a &
sleep 2
roda test1,test1,test1Dk "e:45;X:82;e:4;q;e:8;q;e:20;q" b &
wait
echo "$ANTES" > "$BOSSES"; religa
echo "bosses.json de volta: $(cat "$BOSSES")"
