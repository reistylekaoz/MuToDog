#!/bin/bash
# Grava a vitrine da aura e do brilho +7 a +15 (Xvfb :77) e monta os videos do painel de aprovacao em
# godot/build/web/baixar/aura/ (a pagina fonte e ferramentas/aura/index.html). Uso: bash ferramentas/aura/gravar.sh
cd "$(dirname "$0")/../../godot" || exit 1
G=${GODOT:-$HOME/casa/trabalho/.ferramentas/godot/Godot_v4.7.2-stable_linux.x86_64}
T=/tmp/aura_vitrine; D=build/web/baixar/aura
rm -rf $T; mkdir -p $T $D
rodar() { DISPLAY=:77 timeout 900 $G --path . --rendering-driver opengl3 --fixed-fps 20 "$@" >/dev/null 2>&1; }
for e in A B C; do rodar --resolution 480x400 --script res://testes/aura_vitrine.gd -- $T perto $e 60 & done; wait
for e in A B C; do rodar --resolution 960x540 --script res://testes/aura_vitrine.gd -- $T jogo $e 60 & done; wait
for p in "espada 0,14" "cajado 5,9" "arco 4,17" "escudo 6,15" "set set"; do
  set -- $p; rodar --resolution 1000x320 --script res://testes/brilho_vitrine.gd -- $T brilho-$1 $2 100 &
done; wait
mp4() { ffmpeg -loglevel error -y -framerate 20 -i $1/%04d.png $3 -c:v libx264 -pix_fmt yuv420p -crf 25 -preset slow -movflags +faststart $2.mp4
  ffmpeg -loglevel error -y -framerate 20 -i $1/%04d.png $3 -c:v libvpx-vp9 -b:v 0 -crf 36 -row-mt 1 -deadline good -cpu-used 4 -pix_fmt yuv420p $2.webm; }
for p in $T/[ABC][1-7]; do n=$(basename $p); mp4 $p $D/$n; convert $p/0030.png -quality 80 $D/$n.webp; done
for e in A B C; do mp4 $T/${e}jogo $D/${e}jogo "-vf crop=960:280:0:110"; convert $T/${e}jogo/0030.png -crop 960x280+0+110 -quality 82 $D/${e}jogo.webp; done
for p in $T/brilho-*; do n=$(basename $p); mp4 $p $D/$n; convert $p/0025.png -quality 82 $D/$n.webp; done
cp ../ferramentas/aura/index.html $D/index.html
du -sh $D
