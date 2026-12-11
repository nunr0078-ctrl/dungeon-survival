#!/bin/sh
# 바뀐 스크립트를 rbxm 한 묶음으로 만들고(→ /mnt/user-data/outputs/vfx_stage/ds_sync.rbxm) 대조용 「이름 길이 해시」를 찍는다
cd "$(dirname "$0")/.." || exit 1
python3 tools/mkrbxm.py /mnt/user-data/outputs/vfx_stage/ds_sync.rbxm "$@" >/dev/null && \
timeout 60 python3 /home/claude/tools/verify_lua.py "$@" | head -1 | grep -oE '"[A-Za-z0-9_]+"\},[0-9]+,[0-9]+' | sed 's/"//g; s/},/ /; s/,/ /'
