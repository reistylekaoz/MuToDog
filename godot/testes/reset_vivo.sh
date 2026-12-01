#!/bin/bash
# Reset System ao vivo (12/11): test400Dw entra, o icone do reset na barra (do lado da agenda) acende, abre a janela e faz o reset (FB 35);
# depois com 50 resets e 200 mi faz o grand reset pelo botao (FB 36). Confere no banco e volta o personagem como era.
# Precisa do OpenMU de pe com ./servidor.sh ligar-teste.
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd); P=$HOME/.local/opt/pgsql17/usr/pgsql-17; export LD_LIBRARY_PATH=$P/lib PGPASSWORD=local
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
Q="$P/bin/psql -h $RAIZ/sock -U postgres -d openmu -At"; T=$(mktemp -d); falhas=0
W="from data.\"Character\" c where c.\"Name\"='test400Dw'"
$Q -c "\copy (select * $W) to '$T/c.csv' csv"
$Q -c "\copy (select a.* from data.\"StatAttribute\" a join data.\"Character\" c on c.\"Id\"=a.\"CharacterId\" where c.\"Name\"='test400Dw') to '$T/s.csv' csv"
$Q -c "\copy (select i.* from data.\"ItemStorage\" i join data.\"Character\" c on c.\"InventoryId\"=i.\"Id\" where c.\"Name\"='test400Dw') to '$T/i.csv' csv"
volta() { $Q >/dev/null <<SQL
create temp table st (like data."StatAttribute"); \copy st from '$T/s.csv' csv
create temp table ch (like data."Character"); \copy ch from '$T/c.csv' csv
create temp table iv (like data."ItemStorage"); \copy iv from '$T/i.csv' csv
update data."StatAttribute" a set "Value"=st."Value" from st where a."Id"=st."Id";
update data."Character" c set "Experience"=ch."Experience","LevelUpPoints"=ch."LevelUpPoints","CurrentMapId"=ch."CurrentMapId","PositionX"=ch."PositionX","PositionY"=ch."PositionY" from ch where c."Id"=ch."Id";
update data."ItemStorage" i set "Money"=iv."Money" from iv where i."Id"=iv."Id";
SQL
}
stat() { $Q -c "select string_agg(d.\"Designation\"||'='||a.\"Value\"::int, ' ' order by d.\"Designation\") from data.\"StatAttribute\" a join data.\"Character\" c on c.\"Id\"=a.\"CharacterId\" join config.\"AttributeDefinition\" d on d.\"Id\"=a.\"DefinitionId\" where c.\"Name\"='test400Dw' and d.\"Designation\" in ('Resets','Level','Grand Resets')"; }
pts() { $Q -c "select c.\"LevelUpPoints\" $W"; }
roda() { MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu timeout 90 $G --headless --path . -- --auto test400,test400,test400Dw \
  --roteiro "e:6;s:botao;e:2;s:fazer;e:6" --sair 30 2>&1 | grep -E "TESTE reset" | cut -c1-90; }
confere() { if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "FALHA $3 ($1)"; falhas=$((falhas+1)); fi; }
$Q -c "update data.\"StatAttribute\" a set \"Value\"=0 from data.\"Character\" c, config.\"AttributeDefinition\" d where c.\"Id\"=a.\"CharacterId\" and d.\"Id\"=a.\"DefinitionId\" and c.\"Name\"='test400Dw' and d.\"Designation\" in ('Resets','Grand Resets')" >/dev/null
roda
confere "$(stat) $(pts)" "Grand Resets=0 Level=10 Resets=1 500" "reset pelo botao e pela janela"
volta
$Q -c "update data.\"StatAttribute\" a set \"Value\"=50 from data.\"Character\" c, config.\"AttributeDefinition\" d where c.\"Id\"=a.\"CharacterId\" and d.\"Id\"=a.\"DefinitionId\" and c.\"Name\"='test400Dw' and d.\"Designation\"='Resets'; update data.\"ItemStorage\" i set \"Money\"=200000000 from data.\"Character\" c where c.\"InventoryId\"=i.\"Id\" and c.\"Name\"='test400Dw'" >/dev/null
roda
confere "$(stat) $(pts)" "Grand Resets=1 Level=10 Resets=0 3000" "grand reset pelo botao e pela janela"
volta; rm -rf "$T"
echo "falhas: $falhas"
