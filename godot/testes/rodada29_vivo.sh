#!/bin/bash
# Rodada 29 ao vivo (13/11, pet separado da montaria): o test400Dw (Fenrir no 8) recebe um Guardian Angel e um Imp na
# mochila. Tira o Fenrir, Imp na casa da montaria (recusado), Fenrir na casa do pet (recusado), Fenrir de volta no 8 e
# o anjo no 239: os dois vestidos juntos. Relogar mantem. O test300Dk do lado ve o test400Dw com montaria e pet e ve o
# anjo sair e voltar (C1 25 com slot 15). Com tela (DISPLAY, Xvfb :77) tira as fotos do inventario e do boneco.
# Volta mochila e posicao no fim. Precisa do OpenMU com socket (./servidor.sh ligar-teste ou o vigia).
# Uso: bash testes/rodada29_vivo.sh [pasta das fotos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
FOTOS=${1:-}
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; falhas=0
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
INV="(select \"InventoryId\" from data.\"Character\" where \"Name\"='test400Dw')"
DEF() { echo "(select \"Id\" from config.\"ItemDefinition\" where \"Group\"=$1 and \"Number\"=$2)"; }
slot_de() { $Q -c "select coalesce(string_agg(\"ItemSlot\"::text, ','), '-') from data.\"Item\" where \"ItemStorageId\"=$INV and \"DefinitionId\"=$(DEF $1 $2)"; }
# sobra de rodada interrompida: anjo ou imp que ficou no test400Dw (o 239 ocupado faz o anjo novo ser recusado)
$Q -c "delete from data.\"Item\" where \"ItemStorageId\"=$INV and \"DefinitionId\" in ($(DEF 13 0), $(DEF 13 1))" >/dev/null
ANTES=$($Q -c "select string_agg(\"Id\"::text, ',' order by \"Id\") from data.\"Item\" where \"ItemStorageId\"=$INV")
POS=$($Q -c "select \"Name\"||'|'||\"CurrentMapId\"||'|'||\"PositionX\"||'|'||\"PositionY\" from data.\"Character\" where \"Name\" in ('test400Dw','test300Dk')")
confere "$(slot_de 13 37)" "8" "test400Dw com o Fenrir no 8 antes"
# 3 lugares livres na mochila (8 x 8, slots 12 a 75): A e B 1x1, C 2x2 pro Fenrir
LIVRES=$($Q -c "select i.\"ItemSlot\", d.\"Width\", d.\"Height\" from data.\"Item\" i join config.\"ItemDefinition\" d on d.\"Id\"=i.\"DefinitionId\"
  where i.\"ItemStorageId\"=$INV and i.\"ItemSlot\" between 12 and 75" | python3 -c "
import sys
oc = set()
for l in sys.stdin:
    s, w, h = map(int, l.split('|')); x, y = (s - 12) % 8, (s - 12) // 8
    oc |= {(x + i, y + j) for i in range(w) for j in range(h)}
def livre(w, h, menos):
    for y in range(8 - h + 1):
        for x in range(8 - w + 1):
            c = {(x + i, y + j) for i in range(w) for j in range(h)}
            if not c & (oc | menos):
                return 12 + y * 8 + x, c
r = []; usado = set()
for w, h in [(2, 2), (1, 1), (1, 1), (1, 1)]:
    s, c = livre(w, h, usado); usado |= c; r.append(s)
print(*r)")
read C A B D <<< "$LIVRES"; echo "livres: Fenrir $C, anjo $A, imp $B, anjo fora $D"
novo() { $Q -c "insert into data.\"Item\" (\"Id\",\"ItemStorageId\",\"DefinitionId\",\"ItemSlot\",\"Durability\",\"Level\",\"HasSkill\",\"SocketCount\",\"StorePrice\",\"PetExperience\")
    values (gen_random_uuid(), $INV, $(DEF $1 $2), $3, 255, 0, false, 0, null, 0) returning \"Id\"" | head -1; }
ANJO=$(novo 13 0 $A); IMP=$(novo 13 1 $B)
FEN=$($Q -c "select \"Id\" from data.\"Item\" where \"ItemStorageId\"=$INV and \"ItemSlot\"=8")
slot_id() { $Q -c "select coalesce((select \"ItemSlot\"::text from data.\"Item\" where \"Id\"='$1'), '-')"; }
# os dois fora da cidade em Lorencia, um do lado do outro (a montaria some na zona segura)
LOR=00000300-0000-0000-0000-000000000000
$Q -c "update data.\"Character\" set \"CurrentMapId\"='$LOR', \"PositionX\"=180, \"PositionY\"=128 where \"Name\"='test400Dw';
  update data.\"Character\" set \"CurrentMapId\"='$LOR', \"PositionX\"=182, \"PositionY\"=128 where \"Name\"='test300Dk'" >/dev/null
roda() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $(($3 + 40)) $G $4 --path . -- --auto $1 --roteiro "$2" --sair $3 2>&1; }

# 1) recusas e os dois juntos
S1=$(roda test400,test400,test400Dw "e:10;m:8-$C;e:3;m:$B-8;e:3;m:$C-239;e:3;m:$C-8;e:3;m:$A-239;e:3;V" 60 --headless)
echo "$S1" | grep -E "TESTE movido|TESTE nao moveu|vestidos:" | cut -c1-200
confere "$(slot_id $IMP)" "$B" "Imp na casa da montaria: recusado, segue na mochila"
confere "$(slot_id $FEN)" "8" "Fenrir na casa do pet: recusado; de volta no 8"
confere "$(slot_id $ANJO)" "239" "Guardian Angel no 239 (casa do pet)"
confere "$(echo "$S1" | grep -c "TESTE nao moveu")" "2" "o servidor respondeu 2 recusas (C1 24 FF)"
V=$(echo "$S1" | grep "vestidos:" | tail -1)
confere "$(echo "$V" | grep -c "8 Horn of Fenrir.*239 Guardian Angel")" "1" "cliente: Fenrir no 8 e anjo no 239 juntos"

# 2) relogar mantem; o outro ve os dois e ve o anjo sair e voltar
RF=""; [ -n "$FOTOS" ] && mkdir -p "$FOTOS" && RF=";V:abre;e:2;q:$FOTOS/inventario.png"
TELA=--headless; [ -n "$FOTOS" ] && TELA="--rendering-driver opengl3 --resolution 1280x720"
roda test300,test300,test300Dk "e:70" 70 --headless > /tmp/r29_outro.log &
sleep 12
S2=$(DISPLAY=${DISPLAY:-:77} roda test400,test400,test400Dw "e:14;V$RF;m:239-$D;e:5;m:$D-239;e:5" 55 "$TELA")
wait
echo "$S2" | grep -E "vestidos:|foto" | cut -c1-200
confere "$(echo "$S2" | grep "vestidos:" | head -1 | grep -c "8 Horn of Fenrir.*239 Guardian Angel")" "1" "relogou: Fenrir e anjo seguem vestidos"
O=$(grep -E "TESTE outro" /tmp/r29_outro.log)
echo "$O" | grep test400Dw | cut -c1-160
confere "$(echo "$O" | grep -c "TESTE outro test400Dw montaria 13,37 pet 13,0")" "1" "o test300Dk ve o test400Dw no Fenrir com o anjo"
confere "$(echo "$O" | grep -c "mudou test400Dw slot 239 =  (montaria 13,37 pet -)")" "1" "ve o anjo sair (slot 239 vazio, Fenrir fica)"
confere "$(echo "$O" | grep -c "mudou test400Dw slot 239 = 13,0 (montaria 13,37 pet 13,0)")" "1" "ve o anjo voltar"
confere "$(slot_id $ANJO)" "239" "anjo no 239 no banco depois"

# 3) foto do boneco de perto (o test400Dw visto pelo test300Dk, com tela)
if [ -n "$FOTOS" ]; then
  roda test400,test400,test400Dw "e:60" 60 --headless > /dev/null &
  sleep 12
  DISPLAY=${DISPLAY:-:77} roda test300,test300,test300Dk "e:16;q:$FOTOS/boneco.png" 30 "--rendering-driver opengl3 --resolution 1280x720" | grep "foto" | cut -c1-160
  wait
fi

# volta: tira anjo e imp, Fenrir no 8 e as posicoes de antes
$Q -c "delete from data.\"Item\" where \"ItemStorageId\"=$INV and not (\"Id\"::text = any(string_to_array('$ANTES', ',')))" >/dev/null
$Q -c "update data.\"Item\" set \"ItemSlot\"=8 where \"Id\"='$FEN'" >/dev/null
while IFS='|' read n m x y; do $Q -c "update data.\"Character\" set \"CurrentMapId\"='$m', \"PositionX\"=$x, \"PositionY\"=$y where \"Name\"='$n'" >/dev/null; done <<< "$POS"
confere "$(slot_id $ANJO)|$(slot_id $IMP)|$(slot_id $FEN)|$($Q -c "select string_agg(\"Id\"::text, ',' order by \"Id\") from data.\"Item\" where \"ItemStorageId\"=$INV")" "-|-|8|$ANTES" "mochila de volta como antes"
echo "falhas: $falhas"
