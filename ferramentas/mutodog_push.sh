#!/bin/bash
# Manda o estudo pro MuToDog (publico): branch mumain (~/casa/trabalho/mutodog-mumain), openmu (mu-online/openmu,
# historico inteiro do MUnique + o nosso) e main (mu-online so com codigo: sem imagem, modelo e log, foto do HEAD
# em cima do branch local github-main, sem mexer no historico daqui). Token em .segredos/github-mutodog, so no
# cabecalho (sem remote salvo). O token precisa de Contents e Workflows (escrita) e Actions (leitura).
# Uso: bash ferramentas/mutodog_push.sh [mumain|openmu|main ...]   (sem nada: os tres)
T=$(cat ~/casa/trabalho/.segredos/github-mutodog); B=$(printf 'x-access-token:%s' "$T" | base64 -w0)
URL=https://github.com/reistylekaoz/MuToDog.git; MU=~/casa/trabalho/mu-online
envia() { git -c http.extraheader="Authorization: Basic $B" push "$URL" "$1" 2>&1 | sed "s/$T/***/g"; }
for alvo in ${@:-mumain openmu main}; do
  case $alvo in
    mumain) (cd ~/casa/trabalho/mutodog-mumain && envia mumain:refs/heads/mumain) ;;
    openmu) (cd $MU/openmu && envia HEAD:refs/heads/openmu) ;;
    main) (cd $MU && export GIT_INDEX_FILE=$(mktemp -u) && git read-tree HEAD &&
      git ls-files | grep -iE '\.(png|jpg|jpeg|webp|glb|log|npy|import)$' | git update-index --force-remove --stdin &&
      A=$(git write-tree) && rm -f $GIT_INDEX_FILE &&
      if [ "$A" != "$(git rev-parse github-main^{tree})" ]; then
        git branch -f github-main $(git commit-tree $A -p github-main -m "Estudo MU: $(git log -1 --format=%s HEAD)"); fi &&
      envia github-main:refs/heads/main) ;;
  esac
done
