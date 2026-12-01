#!/bin/bash
# Skills do Rage Fighter ao vivo (15/11, o Murilo: "as skills do RF ainda nao funcionam corretamente"), contra o
# OpenMU daqui (../servidor.sh ligar-teste). O test1Rf caca em Devias (225,213) com cada skill de 260 a 270 por SEG
# segundos e o roteiro conta: pedidos que sairam (TESTE skill), golpes que voltaram do servidor (TESTE golpe), os
# alvos do Dark Side (TESTE rage, C1 4B), os buffs que ligaram em mim (TESTE meu buff) e, no Beast Uppercut, Chain
# Drive e Dragon Slasher, o pulo pro lado do alvo (TESTE rf avanca, C1 15). Erro de script = falha.
# Uso: testes/rf_skills_vivo.sh [SEG] [skills]   (falhas: 0)
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib $P/bin/psql -h $RAIZ/sock -U postgres -d openmu -Atc "$1"; }
SEG=${1:-14}; shift
SKILLS=${*:-"260 261 262 263 264 265 266 267 268 269 270"}
POS=$(q "select \"CurrentMapId\"||' '||\"PositionX\"||' '||\"PositionY\" from data.\"Character\" where \"Name\"='test1Rf'")
falhas=0
perto() { local a=(${1/,/ }) b=(${2/,/ }); [ ${#a[@]} = 2 ] && [ ${#b[@]} = 2 ] && (( ${a[0]}-${b[0]} <= 1 && ${b[0]}-${a[0]} <= 1 && ${a[1]}-${b[1]} <= 1 && ${b[1]}-${a[1]} <= 1 )); }
for sk in $SKILLS; do
    q "update data.\"Character\" set \"CurrentMapId\" = '00000300-0002-0000-0000-000000000000', \"PositionX\" = 225, \"PositionY\" = 213 where \"Name\" = 'test1Rf'" >/dev/null
    log=$(MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
      timeout $((SEG + 40)) "$GODOT" --headless --path . -- --auto test1,test1,test1Rf --cacar 999 --skill $sk --sair "$SEG" 2>&1)
    pedidos=$(grep -c "^TESTE skill $sk " <<<"$log")
    golpes=$(grep -c "^TESTE golpe " <<<"$log")
    rage=$(grep "^TESTE rage $sk " <<<"$log" | head -1)
    buff=$(grep "^TESTE meu buff .* liga" <<<"$log" | head -1)
    erro=$(grep -m1 "SCRIPT ERROR" <<<"$log")
    avanca=$(grep -c "^TESTE rf avanca " <<<"$log")
    sleep 1
    # onde o cliente acabou e onde o servidor guardou (o C1 15 do pulo precisa bater com o servidor). Ate 1 tile de
    # diferenca passa: o --sair fecha no meio de um passo (o helper anda pegando item) e o servidor guarda o passo antes
    fim=$(grep -o "eu em ([0-9]*, [0-9]*)" <<<"$log" | tail -1 | tr -dc '0-9,')
    srv=$(q "select \"PositionX\"||','||\"PositionY\" from data.\"Character\" where \"Name\"='test1Rf'")
    case $sk in
        266|267|268) bom=$([ -n "$buff" ] && echo 1) ;;
        263) bom=$([ "$golpes" -gt 0 ] && [ -n "$rage" ] && echo 1) ;;
        261|262|265) bom=$([ "$golpes" -gt 0 ] && [ "$avanca" -gt 0 ] && perto "$fim" "$srv" && echo 1) ;;
        *) bom=$([ "$golpes" -gt 0 ] && echo 1) ;;
    esac
    [ -z "$erro" ] && [ "$pedidos" -gt 0 ] && [ -n "$bom" ] && r="ok   " || { r="FALHA"; falhas=$((falhas + 1)); }
    echo "$r skill $sk: pedidos $pedidos, golpes $golpes, avancos $avanca, cliente em $fim servidor em $srv ${rage:+| $rage} ${buff:+| $buff} ${erro:+| $erro}"
done
set -- $POS
q "update data.\"Character\" set \"CurrentMapId\" = '$1', \"PositionX\" = $2, \"PositionY\" = $3 where \"Name\" = 'test1Rf'" >/dev/null
echo "falhas: $falhas"
[ $falhas = 0 ]
