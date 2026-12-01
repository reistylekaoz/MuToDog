#!/bin/bash
# Aura por forca ao vivo (14/11): o test1Rf (GS 4608, degrau 7) e o test300Dk (GS 1324, degrau 2) a 4 casas um do outro fora
# da cidade em Lorencia. O servidor manda o C1 FB 70 (AuraForca.cs): cada um recebe o proprio degrau e o do outro, e o
# boneco acende. O test1Rf tira as botas (GS cai abaixo de 4600): o test300Dk ve o degrau 6; botas de volta, 7 de novo.
# Com tela (Xvfb :77) e uma pasta: foto do test300Dk vendo os dois (degrau 7 e degrau 2 lado a lado).
# Volta botas e posicoes no fim. Precisa do OpenMU com socket (../servidor.sh ligar-teste ou o vigia).
# Uso: bash testes/aura_vivo.sh [pasta das fotos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
FOTOS=${1:-}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; falhas=0
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
tem() { if echo "$1" | grep -q "$2"; then echo "ok    $3"; else echo "FALHA $3"; falhas=$((falhas+1)); fi; }
INV="(select \"InventoryId\" from data.\"Character\" where \"Name\"='test1Rf')"
BOTAS=$($Q -c "select \"Id\" from data.\"Item\" where \"ItemStorageId\"=$INV and \"ItemSlot\"=6")
[ -n "$BOTAS" ] || { echo "FALHA test1Rf sem botas no 6"; exit 1; }
# um lugar 2x2 livre na mochila (8 x 8, slots 12 a 75) pras botas
LIVRE=$($Q -c "select i.\"ItemSlot\", d.\"Width\", d.\"Height\" from data.\"Item\" i join config.\"ItemDefinition\" d on d.\"Id\"=i.\"DefinitionId\"
  where i.\"ItemStorageId\"=$INV and i.\"ItemSlot\" between 12 and 75" | python3 -c "
import sys
oc = set()
for l in sys.stdin:
    s, w, h = map(int, l.split('|')); x, y = (s - 12) % 8, (s - 12) // 8
    oc |= {(x + i, y + j) for i in range(w) for j in range(h)}
for y in range(7):
    for x in range(7):
        if not {(x + i, y + j) for i in range(2) for j in range(2)} & oc:
            print(12 + y * 8 + x); sys.exit()")
echo "botas vao pro slot $LIVRE"
POS=$($Q -c "select \"Name\"||'|'||\"CurrentMapId\"||'|'||\"PositionX\"||'|'||\"PositionY\" from data.\"Character\" where \"Name\" in ('test1Rf','test300Dk')")
LOR=00000300-0000-0000-0000-000000000000
$Q -c "update data.\"Character\" set \"CurrentMapId\"='$LOR', \"PositionX\"=183, \"PositionY\"=128 where \"Name\"='test1Rf';
  update data.\"Character\" set \"CurrentMapId\"='$LOR', \"PositionX\"=179, \"PositionY\"=128 where \"Name\"='test300Dk'" >/dev/null
roda() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $(($3 + 40)) $G $4 --path . -- --auto $1 --roteiro "$2" --sair $3 2>&1; }

# 1) o test300Dk fica olhando; o test1Rf entra, tira as botas e poe de volta
roda test300,test300,test300Dk "e:75" 75 --headless > /tmp/aura_outro.log &
sleep 14
S=$(roda test1,test1,test1Rf "e:12;m:6-$LIVRE;e:6;m:$LIVRE-6;e:6" 45 --headless)
wait
O=$(grep "TESTE aura" /tmp/aura_outro.log)
echo "$S" | grep "TESTE aura" | cut -c1-120 | sed 's/^/test1Rf:   /'
echo "$O" | cut -c1-120 | sed 's/^/test300Dk: /'
tem "$S" "TESTE aura test1Rf degrau 7 gs 4[6-9][0-9][0-9] boneco 7" "test1Rf recebe o proprio degrau 7 e o boneco acende"
tem "$S" "TESTE aura test300Dk degrau 2 gs 1[0-9]* boneco 2" "test1Rf ve o test300Dk no degrau 2"
tem "$O" "TESTE aura test300Dk degrau 2 gs 1[0-9]* boneco 2" "test300Dk recebe o proprio degrau 2"
tem "$O" "TESTE aura test1Rf degrau 7 gs 4[6-9][0-9][0-9] boneco 7" "test300Dk ve o test1Rf entrar no degrau 7"
L=$(echo "$O" | grep "TESTE aura test1Rf" | sed 's/.*degrau \([0-9]\).*/\1/' | tr -d '\n')
confere "$(echo "$L" | grep -c "76\+7")" "1" "test300Dk ve o degrau cair pra 6 sem as botas e voltar pra 7 (sequencia $L)"
confere "$($Q -c "select \"ItemSlot\" from data.\"Item\" where \"Id\"='$BOTAS'")" "6" "botas de volta no 6"
confere "$(grep -c "SCRIPT ERROR" /tmp/aura_outro.log)$(echo "$S" | grep -c "SCRIPT ERROR")" "00" "sem SCRIPT ERROR nos 2 clientes"

# 2) foto: o test300Dk (degrau 2) com tela ve o test1Rf (degrau 7) do lado
if [ -n "$FOTOS" ]; then
  mkdir -p "$FOTOS"
  roda test1,test1,test1Rf "e:60" 60 --headless > /dev/null &
  sleep 14
  F=$(DISPLAY=${DISPLAY:-:77} roda test300,test300,test300Dk "e:14;q:$FOTOS/degrau7_e_degrau2.png;e:3;q:$FOTOS/degrau7_e_degrau2_b.png" 30 "--rendering-driver opengl3 --resolution 1280x720")
  wait
  echo "$F" | grep -E "foto|TESTE aura" | cut -c1-160
  confere "$(ls "$FOTOS"/degrau7_e_degrau2.png 2>/dev/null | wc -l)" "1" "foto gravada"
fi

# volta as posicoes (e as botas, se o teste caiu no meio)
$Q -c "update data.\"Item\" set \"ItemSlot\"=6 where \"Id\"='$BOTAS'" >/dev/null
while IFS='|' read n m x y; do $Q -c "update data.\"Character\" set \"CurrentMapId\"='$m', \"PositionX\"=$x, \"PositionY\"=$y where \"Name\"='$n'" >/dev/null; done <<< "$POS"
echo "falhas: $falhas"
