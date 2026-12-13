#!/bin/bash
# usage: vidsheet.sh <staged mp4> <out.jpg> <start_s> <fps> <n>
f=$1; out=$2; ss=${3:-0}; fps=${4:-10}; n=${5:-24}
d=$(mktemp -d); ffmpeg -v error -ss $ss -i "$f" -vf "fps=$fps,scale=480:-1" -frames:v $n $d/f_%03d.jpg
python3 -c "
from PIL import Image;import glob,sys
fs=sorted(glob.glob('$d/f_*.jpg'));w,h=Image.open(fs[0]).size;c=4;r=(len(fs)+c-1)//c
o=Image.new('RGB',(w*c,h*r))
for i,f in enumerate(fs): o.paste(Image.open(f),((i%c)*w,(i//c)*h))
o.save('$out',quality=85)"
