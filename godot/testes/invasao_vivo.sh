#!/bin/bash
# Invasao de dourados e Vulcanus PvP livre ao vivo (08/11/2026) contra o OpenMU daqui (../servidor.sh ligar-teste),
# com ferramentas/invasao_dourada.py no banco e ferramentas/openmu-invasao-dourada.patch no servidor.
#   A testgmDk   GM: cria um Golden Derkon (79) no Vulcanus e mata (tem que cair Box of Necklace), depois um
#                Golden Budge Dragon (43) em Lorencia (Box of Luck nivel 8 = Kundun +1, ou Box of Weapon +1)
#   B test400Dl  entra no Vulcanus pelo Mover (sem gens: antes o servidor barrava), sai da zona segura e mata o C
#   C quest1Dk   entra no Vulcanus pelo Mover e espera
# Depois: o B tem que seguir com State e PlayerKillCount de antes (sem PK). O aviso da invasao aparece se ela
# estiver no ar (o horario do teste se marca no banco; o log do OpenMU diz "Invasao: N x monstro em mapa").
# Uso: testes/invasao_vivo.sh [segundos]
cd "$(dirname "$0")/.."
RAIZ=$(cd .. && pwd)
GODOT=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
[ -S "$RAIZ/sockmu/44405" ] || { echo "ligue antes: $RAIZ/servidor.sh ligar-teste"; exit 2; }
SEG=${1:-150}
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
q() { LD_LIBRARY_PATH=$P/lib PGPASSWORD=local $P/bin/psql -h "$RAIZ/sock" -U postgres -d openmu -At -c "$1"; }
PK="select \"Name\" || ' estado ' || \"State\" || ' pk ' || \"PlayerKillCount\" from data.\"Character\" where \"Name\" in ('test400Dl', 'quest1Dk') order by 1"
echo "antes: $(q "$PK" | tr '\n' ' ')"
roda() {
  MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$RAIZ/sockmu \
    timeout $((SEG + 30)) "$GODOT" --headless --path . -- --auto "$1" $4 --roteiro "$2" --sair "$SEG" 2>&1 \
    | grep --line-buffered -i -E "TESTE (roteiro|mapa mudou|mirando|entrou|item no chao|mover|morreu|morte)|invasion|derkon|golden|ERROR|SCRIPT" \
    | grep --line-buffered -v "TESTE objeto" | sed -u "s/^/[$3] /"
}
roda testgm,testgm,testgmDk "e:8;d:/move_testgmDk_63_141_112;e:4;d:/createmonster_79;e:2;X:79;e:20;X:0;p;e:4;d:/move_testgmDk_0_150_150;e:4;d:/createmonster_43;e:2;X:43;e:10;X:0;p;e:4" a &
sleep 2
roda test400,test400,test400Dl "e:16;w:141,113;e:6;A:quest1Dk;e:40" b "--mover 42" &
sleep 2
roda quest1,quest1,quest1Dk "e:14;w:142,114;e:60" c "--mover 42" &
wait
echo "depois: $(q "$PK" | tr '\n' ' ')"
grep "Invasao:" "$RAIZ/openmu.log" | tail -9
