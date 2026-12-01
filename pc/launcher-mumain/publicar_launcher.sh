#!/bin/bash
# Compila o launcher (MuTD.exe, Windows) em publicado/ e poe no versao.json do ar: quem abrir um launcher antigo
# baixa este e se troca sozinho. publicado/ fica fora do git (o exe leva a chave dentro).
# Uso: bash pc/launcher-mumain/publicar_launcher.sh
set -e
D=$(cd "$(dirname "$0")" && pwd)
cd $D && PATH=$HOME/.dotnet:$PATH dotnet publish -c Release -o $D/publicado -p:DebugType=none | tail -1
python3 $D/publicar_cliente.py --so-launcher
