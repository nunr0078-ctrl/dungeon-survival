# calm.sh <굽기 폴더> 이름,… : 갓 구운 망령 바위의 푸른 기를 한 번만 덜어 냄(두 번 돌리면 잿빛이 되므로 이름을 적어 갓 구운 것에만)
D=$1; R=$D/one; rm -rf $R; mkdir -p $R/tex $R/mesh $R/out; cd /home/claude/dungeon-survival
for n in ${2//,/ }; do cp $D/tex/T_$n.jpg $R/tex/; cp $D/mesh/${n}__Body.npz $R/mesh/; done
python3 tools/floor5_touch.py $R /tmp/f5/tile /tmp/f5/tile2 $R/out
for n in ${2//,/ }; do python3 -c "import cv2; cv2.imwrite('$D/tex/T_$n.jpg', cv2.imread('$R/out/T_$n.png'), [cv2.IMWRITE_JPEG_QUALITY,93])"; done
