#!/bin/bash
# sync_prep.sh <파일…> : 묶음 만들고 대조표 저장
cd /home/claude/dungeon-survival; python3 tools/scope_check.py "$@"; bash tools/sync.sh "$@" > /tmp/sync.log; cat /tmp/sync.log
