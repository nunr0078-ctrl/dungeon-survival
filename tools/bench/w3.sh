rm -f /tmp/f5/w3.done; cd /home/claude/dungeon-survival; N=WailWallA,WailWallB,WailWallC,WailCliff,WailCliffB
bash /tmp/f5/w1.sh $N
F5_LOW=.2 python3 tools/floor5_paint.py /tmp/f5/w1low $N 0/2 > /tmp/f5/w1low.0.log 2>&1 &
F5_LOW=.2 python3 tools/floor5_paint.py /tmp/f5/w1low $N 1/2 > /tmp/f5/w1low.1.log 2>&1
wait
bash /tmp/f5/calm.sh /tmp/f5/w1 $N; bash /tmp/f5/calm.sh /tmp/f5/w1low $N
M=HellWallA,HellWallB,HellWallC,WailWallA,WailWallB,WailWallC,FrostWallA,FrostWallB,FrostWallC,ShardWallA,ShardWallB,ShardWallC,LavaFall,FrostFall,CaveGate,WailCliff,WailCliffB
python3 tools/floor5_paint.py /tmp/f5/w1 merge $M floor5t 2>&1 | tail -1; python3 tools/floor5_low.py /tmp/f5/w1 /tmp/f5/w1low /tmp/f5/w1pack CaveGate=.5 2>&1 | grep "①"
cp /tmp/f5/w1/floor5t_1.fbx /mnt/user-data/outputs/floor5/ds_f5t_props.fbx; cp /tmp/f5/w1pack/floor5_low.fbx /mnt/user-data/outputs/floor5/ds_f5t_low.fbx
echo 끝 > /tmp/f5/w3.done
