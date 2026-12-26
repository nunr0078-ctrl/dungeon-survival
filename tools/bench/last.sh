#!/bin/bash
# last.sh <저장 이름> <자리 번호> : 방금 찍은 화면을 복사하고 시안과 견줌
S=$(ls -t /tmp/claude-tool-results/*/*blob*.jpg | sed -n "${3:-1}p"); cp "$S" /tmp/f5/shot/$1.jpg; python3 /tmp/f5/cmp.py /tmp/f5/shot/$1.jpg $2 /tmp/f5/shot/c_$1.jpg
