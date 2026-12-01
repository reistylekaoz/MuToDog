#!/bin/bash
# Prova o caminho do launcher do MuMain sem Windows: o OpenMU-MuMain (build linux-x64) liga o tunel em
# socket Unix e o cliente Godot entra no OpenMU original por ele, via wss do site no ar.
# Uso: bash testes/original_tunel.sh <pasta do OpenMU-MuMain linux>
cd "$(dirname "$0")/.."
T=$(mktemp -d)
MU_LAUNCHER_PASTA=${MU_LAUNCHER_PASTA:-$T/cliente} MU_TUNEL_UNIX=$T "$1/OpenMU-MuMain" > $T/launcher.log 2>&1 &
L=$!
for i in $(seq 60); do [ -S $T/44506 ] && break; sleep 0.5; done
MU_PONTE=$PWD/testes/ponte_unix.py MU_SOCKETS=$T timeout 60 ${GODOT:-../../.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64} \
  --headless --path . -s testes/original_tunel.gd 2>&1 | grep TESTE
R=${PIPESTATUS[0]}
kill $L; rm -rf $T
exit $R
