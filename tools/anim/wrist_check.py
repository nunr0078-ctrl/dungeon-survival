# 손목 꺾임 검사(12-16): 오른 아래팔과 무기 방향 사이 각(키 시점마다). 당기는 자세는 40° 아래가 좋다(VFX_GUIDE 7-10)
#   python3 tools/anim/wrist_check.py warrior_spear
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, importlib
from rig import fk
def bend(b,ts):
    out=[]
    for t in ts:
        p=fk(b.pose_at(t))
        fa=p['RightHand']-p['RightLowerArm']; fa/=np.linalg.norm(fa)
        bl=p['BladeB']-p['RightGrip']; bl/=np.linalg.norm(bl)
        out.append((t,round(float(np.degrees(np.arccos(np.clip(fa@bl,-1,1)))))))
    return out
if __name__=="__main__":
    mod=importlib.import_module(sys.argv[1])
    for f in mod.ALL:
        b=f(); ts=sorted(set(round(k[0],3) for k in b.ch['rhand']))
        print(b.name,bend(b,ts))
