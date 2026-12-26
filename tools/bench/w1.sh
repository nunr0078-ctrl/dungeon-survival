cd /home/claude/dungeon-survival; unset FAST
python3 tools/floor5_paint.py /tmp/f5/w1 $1 0/2 > /tmp/f5/w1.0.log 2>&1 &
python3 tools/floor5_paint.py /tmp/f5/w1 $1 1/2 > /tmp/f5/w1.1.log 2>&1
wait
