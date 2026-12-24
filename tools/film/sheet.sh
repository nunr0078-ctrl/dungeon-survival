#!/bin/bash
# sheet.sh in.mp4 out.jpg every_sec cols width
f=$1; out=$2; ev=${3:-1.5}; c=${4:-6}; w=${5:-330}; d=$(mktemp -d)
ffmpeg -v error -i "$f" -vf "fps=1/$ev,scale=$w:-1" $d/f_%03d.jpg
python3 - "$d" "$out" $c <<'P'
import sys,glob
from PIL import Image
fs=sorted(glob.glob(sys.argv[1]+'/f_*.jpg')); w,h=Image.open(fs[0]).size; c=int(sys.argv[3]); r=(len(fs)+c-1)//c
o=Image.new('RGB',(w*c,h*r))
for i,f in enumerate(fs): o.paste(Image.open(f),((i%c)*w,(i//c)*h))
o.save(sys.argv[2],quality=84); print(o.size,len(fs))
P
rm -rf $d
