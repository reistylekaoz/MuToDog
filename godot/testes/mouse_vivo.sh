#!/bin/bash
# Hitbox e contorno do mouse ao vivo (13/11): testgmDk na cidade poe o mouse do lado do NPC mais perto (foto com o
# contorno verde e uma longe, sem), vai pra fora, cria um Budge Dragon, poe o mouse 0,5 m do lado dele (antes o
# limite era 0,43), foto com o vermelho, clica ali e confere que mirou e bateu. Com tela (Xvfb :77).
# Uso: bash testes/mouse_vivo.sh [pasta das fotos]. Precisa de ../servidor.sh ligar-teste.
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); F=${1:-/tmp/mouse_vivo}; mkdir -p "$F"
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
R="e:6;d:/move_testgmDk_0_130_128;e:4;l:npc=Zyro,2.5,$F/npc_longe.png;l:npc=Zyro,0.5,$F/npc_perto.png"
R="$R;d:/move_testgmDk_0_180_130;e:5;d:/createmonster_2;e:4;l:monstro,2.5,$F/mob_longe.png;l:monstro,0.5,$F/mob_perto.png,clica;e:2"
OUT=$(DISPLAY=${DISPLAY:-:77} MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 150 $G --path . --rendering-driver opengl3 \
  --resolution 1280x720 -- --auto testgm,testgm,testgmDk --roteiro "$R" --sair 90 2>&1)
echo "$OUT" | grep -E "TESTE mouse|SCRIPT ERROR" | cut -c1-200
falhas=0
confere() { if echo "$OUT" | grep -q "$1"; then echo "ok    $2"; else echo "FALHA $2"; falhas=$((falhas+1)); fi; }
confere "TESTE mouse npc.* a 0.50 m .*contorno true" "NPC: mouse a 0,5 m acende o contorno"
confere "TESTE mouse npc.* a 2.50 m .*sob o mouse ninguem" "NPC: a 2,5 m ninguem"
confere "TESTE mouse monstro .* a 0.50 m .*contorno true" "monstro: mouse a 0,5 m acende o contorno"
confere "TESTE mouse clicou: alvo .*(mirou)" "clique a 0,5 m mira o monstro"
confere "TESTE mouse depois de 5 s: dano visto 0 -> [1-9]\|morto true" "e bate nele"
echo "falhas: $falhas"
