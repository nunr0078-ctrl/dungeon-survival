#!/bin/bash
# 여러 영상을 한 장으로 훑어보기: multi.sh 나올그림.jpg 몇초마다 가로칸 칸너비 영상이름…  (영상은 $FILM_SRC, 없으면 /mnt/user-data/uploads/DungeonAssets/vids)
SRC=${FILM_SRC:-/mnt/user-data/uploads/DungeonAssets/vids}; HERE=$(dirname "$0"); mkdir -p /tmp/film; out=$1; ev=$2; c=$3; w=$4; shift 4; i=0; L=()
for n in "$@"; do bash $HERE/sheet.sh $SRC/$n.mp4 /tmp/film/_$i.jpg $ev $c $w >/dev/null; L+=("/tmp/film/_$i.jpg"); i=$((i+1)); done
python3 - "$out" "${L[@]}" <<'P'
import sys
from PIL import Image
a=[Image.open(f) for f in sys.argv[2:]]; w=max(i.width for i in a); h=sum(i.height+10 for i in a)
o=Image.new('RGB',(w,h),(200,40,40)); y=0
for i in a: o.paste(i,(0,y)); y+=i.height+10
o.thumbnail((1800,2400)); o.save(sys.argv[1],quality=82); print(o.size)
P
