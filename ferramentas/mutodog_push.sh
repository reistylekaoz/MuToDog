#!/bin/bash
# Manda o branch mumain (~/casa/trabalho/mutodog-mumain) pro MuToDog. Token em .segredos/github-mutodog, so no
# cabecalho (sem remote salvo). O token precisa de Contents e Workflows (escrita) e Actions (leitura).
# Uso: bash ferramentas/mutodog_push.sh
T=$(cat ~/casa/trabalho/.segredos/github-mutodog); B=$(printf 'x-access-token:%s' "$T" | base64 -w0)
cd ~/casa/trabalho/mutodog-mumain && git -c http.extraheader="Authorization: Basic $B" \
  push https://github.com/reistylekaoz/MuToDog.git mumain:refs/heads/mumain 2>&1 | sed "s/$T/***/g"
