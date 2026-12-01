#!/bin/bash
# Skills da Summoner ao vivo (16/11, o Murilo: "a chain lightning da summoner ta com efeitos de skill e animacao
# errados"), contra o OpenMU daqui (../servidor.sh ligar-teste). O test1Sum caca em Lorencia (204,166, aranhas), longe da Sephora de Devias, com cada skill
# por SEG segundos, com tela (Xvfb :77): o roteiro tira 12 fotos seguidas (uma a cada 250 ms) depois de 6 s, pra ver
# a acao em quadros e o efeito. Conta os pedidos (TESTE skill), os golpes (TESTE golpe) e, na Chain Lightning, as
# correntes do servidor (TESTE corrente, C1 BF 0A). Erro de script = falha.
# Uso: testes/sum_skills_vivo.sh <pasta das fotos> [SEG] [skills]   (falhas: 0)
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
FOTOS=${1:?pasta das fotos}; shift
SEG=${1:-14}; shift
SKILLS=${*:-"214 215 217 218 219 221 222 230"}
mkdir -p "$FOTOS"
POS=$(q "select \"CurrentMapId\"||' '||\"PositionX\"||' '||\"PositionY\" from data.\"Character\" where \"Name\"='test1Sum'")
falhas=0
for sk in $SKILLS; do
    q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0000-0000-0000-000000000000', \"PositionX\" = 204, \"PositionY\" = 166 where \"Name\" = 'test1Sum'" >/dev/null
    log=$(DISPLAY=${DISPLAY:-:77} MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
      timeout $((SEG + 40)) "$GODOT" --rendering-driver opengl3 --resolution 1280x720 --path . -- --auto test1,test1,test1Sum \
      --cacar 999 --skill $sk --roteiro "e:4;z:$FOTOS/$sk,12,250" --sair "$SEG" 2>&1)
    pedidos=$(grep -c "^TESTE skill $sk " <<<"$log")
    golpes=$(grep -c "^TESTE golpe " <<<"$log")
    correntes=$(grep -c "^TESTE corrente skill 215 " <<<"$log")
    acoes=$(grep "^TESTE corrente acao " <<<"$log" | sort | uniq -c | tr -s " " | tr "\n" ";")
    erro=$(grep -m1 -A3 "SCRIPT ERROR" <<<"$log" | tr -s " \n" " ")
    fotos=$(ls "$FOTOS/${sk}_"*.png 2>/dev/null | wc -l)
    case $sk in
        215) bom=$([ "$correntes" -gt 0 ] && echo 1) ;;
        217|218|219|221|222) bom=1 ;;   # buffs e debuffs: sem dano
        *) bom=$([ "$golpes" -gt 0 ] && echo 1) ;;
    esac
    [ -z "$erro" ] && [ "$pedidos" -gt 0 ] && [ -n "$bom" ] && [ "$fotos" -gt 0 ] && r="ok   " || { r="FALHA"; falhas=$((falhas + 1)); }
    echo "$r skill $sk: pedidos $pedidos, golpes $golpes, correntes $correntes (${acoes:-}), fotos $fotos ${erro:+| $erro}"
    sleep 1
done
set -- $POS
q "update data.\"Character\" set \"CurrentMapId\" = '$1', \"PositionX\" = $2, \"PositionY\" = $3 where \"Name\" = 'test1Sum'" >/dev/null
echo "falhas: $falhas"
[ $falhas = 0 ]
