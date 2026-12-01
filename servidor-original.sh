#!/bin/bash
# OpenMU ORIGINAL (v0.11.0, so o patch do socket Unix) pro cliente MuMain: ./servidor-original.sh ligar | desligar | status
# Convive com o OpenMU do estudo: banco proprio (pg-original, socket em sock-original), portas proprias
# (connect 44505/44506, que o MuMain exige entre 44288 e 44543; jogo 55901-55906; chat 55980, fixo no MuMain) em sockmu/, que a ponte /ws/<porta> do mu-estudo leva pra fora.
# Roda pelo apphost (./MUnique.OpenMU.Startup), nao por "dotnet ...dll", pra nao se confundir com o do estudo.
cd "$(dirname "$0")"
P=$HOME/.local/opt/pgsql17/usr/pgsql-17
export LD_LIBRARY_PATH=$P/lib DOTNET_ROOT=$HOME/.dotnet
export DB_HOST=$PWD/sock-original DB_ADMIN_USER=postgres DB_ADMIN_PW=local
export OPENMU_SOCKET_DIR=$PWD/sockmu ASPNETCORE_URLS=http://unix:$PWD/sock-original/kestrel.sock
PROC='^\./MUnique\.OpenMU\.Startup -autostart'
case "$1" in
  ligar)
    $P/bin/pg_ctl -D pg-original status >/dev/null || $P/bin/pg_ctl -D pg-original -l pg-original.log start >/dev/null
    pgrep -u "$USER" -f "$PROC" >/dev/null && { echo "ja esta ligado"; exit 0; }
    rm -f sock-original/kestrel.sock
    (cd openmu-original/src/Startup/bin/Release && nohup ./MUnique.OpenMU.Startup -autostart -adminpanel:disabled -resolveIP:loopback > ../../../../../openmu-original.log 2>&1 &)
    echo "ligando, veja openmu-original.log" ;;
  desligar)
    pkill -u "$USER" -f "$PROC"
    for i in $(seq 25); do pgrep -u "$USER" -f "$PROC" >/dev/null || break; sleep 1; done
    pkill -9 -u "$USER" -f "$PROC"
    $P/bin/pg_ctl -D pg-original stop >/dev/null; echo "desligado" ;;
  *)
    pgrep -u "$USER" -f "$PROC" >/dev/null && echo "OpenMU original ligado" || echo "OpenMU original desligado"
    $P/bin/pg_ctl -D pg-original status | head -1 ;;
esac
