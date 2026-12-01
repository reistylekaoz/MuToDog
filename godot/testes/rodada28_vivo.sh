#!/bin/bash
# Rodada 28 ao vivo (alma, 12/11): o testgmDk com 10 resets tem 100 pontos de alma. Pela janela: 40 no Dano (liga o
# marco de 40: dano base +580), 10 no Vigor (+2% de vida), e +10 no Golpe excelente ate acabar (50, o sexto e
# recusado). Relogar mantem tudo. Refazer com zen tira 100 mi e zera; com joias, sem joia e recusado e com 10
# Jewel of Bless na mochila zera e as joias somem. Volta resets, zen e mochila. Precisa de ./servidor.sh ligar-teste.
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib PGPASSWORD=local
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; falhas=0
INV="(select \"InventoryId\" from data.\"Character\" where \"Name\"='testgmDk')"
PID=$($Q -c "select \"Id\" from data.\"Character\" where \"Name\"='testgmDk'")
RST="(select \"Id\" from config.\"AttributeDefinition\" where \"Designation\"='Resets')"
RES=$($Q -c "select \"Value\" from data.\"StatAttribute\" where \"CharacterId\"='$PID' and \"DefinitionId\"=$RST")
ZEN=$($Q -c "select \"Money\" from data.\"ItemStorage\" where \"Id\"=$INV")
JOIA="(select \"Id\" from config.\"ItemDefinition\" where \"Group\"=14 and \"Number\"=13)"
JOIAS=$($Q -c "select coalesce(string_agg(\"Id\"::text || ':' || \"Durability\", ' '), '') from data.\"Item\" where \"ItemStorageId\"=$INV and \"DefinitionId\"=$JOIA")
ANTES=$($Q -c "select coalesce(string_agg(\"Id\"::text, ','), '') from data.\"Item\" where \"ItemStorageId\"=$INV")
$Q -c "delete from estudo.alma where personagem='$PID'" >/dev/null 2>&1
$Q -c "update data.\"StatAttribute\" set \"Value\"=10 where \"CharacterId\"='$PID' and \"DefinitionId\"=$RST" >/dev/null
$Q -c "update data.\"ItemStorage\" set \"Money\"=150000000 where \"Id\"=$INV" >/dev/null
roda() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout $(($2 + 40)) $G --headless --path . -- --auto testgm,testgm,testgmDk \
  --roteiro "$1" --sair $2 2>&1 | grep -E "TESTE alma (estado|refazer)" | tail -2 | cut -c1-120; }
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
pontos() { $Q -c "select coalesce((select pontos from estudo.alma where personagem='$PID' and elemento=$1), 0)"; }
log() { tail -n +$1 $RAIZ/openmu.log | grep -o "Alma: \"testgmDk\" com [^)]*)" | sed -n "${2}p"; }
L0=$(( $(wc -l < $RAIZ/openmu.log) + 1 ))
R="e:3;s:alma;e:2"
for i in 1 2 3 4; do R="$R;s:almapoe,0,10;e:1"; done
R="$R;s:almapoe,6,10;e:1"
for i in 1 2 3 4 5 6; do R="$R;s:almapoe,1,10;e:1"; done
roda "$R;e:3" 70
confere "$(pontos 0) $(pontos 6) $(pontos 1)" "40 10 50" "Dano 40, Vigor 10, Golpe excelente 50 no banco"
echo "entrou:  $(log $L0 1)"
echo "40 dano: $(log $L0 5)"
echo "+vigor:  $(log $L0 6)"
confere "$(log $L0 1 | grep -o 'dano base +[0-9]*')" "dano base +0" "sem alma: dano base +0"
confere "$(log $L0 5 | grep -o 'dano base +[0-9]*')" "dano base +580" "40 no Dano: 480 do ponto + 100 do marco de 40"
V0=$(log $L0 5 | grep -o 'vida max [0-9.]*' | cut -d' ' -f3); V1=$(log $L0 6 | grep -o 'vida max [0-9.]*' | cut -d' ' -f3)
confere "$(python3 -c "print(round($V1 / $V0, 3))")" "1.02" "10 no Vigor: vida max x1,02 ($V0 -> $V1)"
confere "$(tail -n +$L0 $RAIZ/openmu.log | grep -c 'Alma: "testgmDk" poe 10 em "Golpe excelente"')" "5" "o sexto +10 sem ponto livre e recusado"
# relogar mantem; refazer com zen
L1=$(( $(wc -l < $RAIZ/openmu.log) + 1 ))
roda "e:3;s:alma;e:2;s:almarefazer,zen;e:3" 30
confere "$(log $L1 1 | grep -o 'com [0-9]* pontos em uso')" "com 100 pontos em uso" "relogar mantem os 100 pontos"
confere "$($Q -c "select count(*) from estudo.alma where personagem='$PID'")" "0" "refazer com zen zera o banco"
confere "$($Q -c "select \"Money\" from data.\"ItemStorage\" where \"Id\"=$INV")" "50000000" "refazer tirou 100 mi de zen"
# com joias: sem joia recusa; com 10 Jewel of Bless zera e elas somem
L2=$(( $(wc -l < $RAIZ/openmu.log) + 1 ))
R="e:3;s:alma;e:2;s:almapoe,12,10;e:2;s:almarefazer,joia;e:3"
for i in 1 2 3 4 5 6 7 8 9 10; do R="$R;d:/item_14_13;e:2;p"; done
roda "$R;e:3;s:almarefazer,joia;e:3" 150
confere "$(tail -n +$L2 $RAIZ/openmu.log | grep -c 'Alma: "testgmDk" refez a alma ("10 joias")')" "1" "refazer com joias: so a segunda vez, com 10 na mochila"
confere "$($Q -c "select count(*) from estudo.alma where personagem='$PID'")" "0" "refazer com joias zera o banco"
J0=0; for j in $JOIAS; do J0=$((J0 + ${j#*:})); done
confere "$($Q -c "select coalesce(sum(greatest(\"Durability\", 1)), 0) from data.\"Item\" where \"ItemStorageId\"=$INV and \"DefinitionId\"=$JOIA")" "$J0" "as 10 joias do teste sumiram (sobra o que ja tinha, $J0)"
$Q -c "update data.\"StatAttribute\" set \"Value\"=${RES:-0} where \"CharacterId\"='$PID' and \"DefinitionId\"=$RST" >/dev/null
$Q -c "update data.\"ItemStorage\" set \"Money\"=$ZEN where \"Id\"=$INV" >/dev/null
$Q -c "delete from estudo.alma where personagem='$PID'" >/dev/null
for j in $JOIAS; do $Q -c "update data.\"Item\" set \"Durability\"=${j#*:} where \"Id\"='${j%%:*}'" >/dev/null; done
[ -n "$ANTES" ] && $Q -c "delete from data.\"Item\" where \"ItemStorageId\"=$INV and \"Id\" not in (select unnest(string_to_array('$ANTES', ','))::uuid)" | sed 's/^/limpou: /'
echo "falhas: $falhas"
