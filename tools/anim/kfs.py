# 애니메이션 데이터(JSON) → 로블록스 KeyframeSequence(.rbxmx) (12-11)
#   JSON: {"name","loop","priority","fps","frames":[{"t":초,"poses":{"관절(부품 이름)":[px,py,pz, r00..r22]},"markers":[["Hit",""]...]}]}
#   포즈 값 = Motor6D.Transform(부품 기준 로컬). 모든 프레임을 직접 구워 넣으므로 보간은 Linear.
#   usage: python3 tools/anim/kfs.py in.json out.rbxmx
import json, sys
from xml.sax.saxutils import escape

# R15 뼈대(부모 → 자식). 포즈는 이 순서대로 중첩해 넣는다.
R15 = {
    "HumanoidRootPart": ["LowerTorso"],
    "LowerTorso": ["UpperTorso", "LeftUpperLeg", "RightUpperLeg"],
    "UpperTorso": ["Head", "LeftUpperArm", "RightUpperArm"],
    "Head": [],
    "LeftUpperArm": ["LeftLowerArm"], "LeftLowerArm": ["LeftHand"], "LeftHand": [],
    "RightUpperArm": ["RightLowerArm"], "RightLowerArm": ["RightHand"], "RightHand": [],
    "LeftUpperLeg": ["LeftLowerLeg"], "LeftLowerLeg": ["LeftFoot"], "LeftFoot": [],
    "RightUpperLeg": ["RightLowerLeg"], "RightLowerLeg": ["RightFoot"], "RightFoot": [],
}
PRIORITY = {"Idle": 0, "Movement": 1, "Action": 2, "Action2": 3, "Action3": 4, "Action4": 5, "Core": 1000}
IDENT = [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]

class Ref:
    n = 0
    @classmethod
    def new(cls):
        cls.n += 1
        return "RBX%d" % cls.n

def cf_xml(v):
    tags = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
    return '<CoordinateFrame name="CFrame">' + "".join("<%s>%.6g</%s>" % (t, x, t) for t, x in zip(tags, v)) + "</CoordinateFrame>"

def pose_xml(name, poses, used):
    v = poses.get(name)
    kids = "".join(pose_xml(c, poses, used) for c in R15[name] if c in used)
    w = 1 if v is not None else 0
    return ('<Item class="Pose" referent="%s"><Properties>%s<token name="EasingDirection">0</token><token name="EasingStyle">0</token>'
            '<string name="Name">%s</string><float name="Weight">%d</float></Properties>%s</Item>') % (Ref.new(), cf_xml(v or IDENT), name, w, kids)

def subtree_used(name, joints):
    """joints 에 든 관절과 그 조상만 남긴다."""
    used = set()
    def walk(n):
        hit = n in joints
        for c in R15[n]:
            if walk(c):
                hit = True
        if hit:
            used.add(n)
        return hit
    walk("HumanoidRootPart")
    return used

def to_rbxmx(a):
    joints = set()
    for f in a["frames"]:
        joints |= set(f["poses"].keys())
    used = subtree_used("HumanoidRootPart", joints)
    out = ['<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">']
    out.append('<Item class="KeyframeSequence" referent="%s"><Properties><string name="Name">%s</string><bool name="Loop">%s</bool><token name="Priority">%d</token></Properties>'
               % (Ref.new(), escape(a["name"]), "true" if a.get("loop") else "false", PRIORITY[a.get("priority", "Action")]))
    for f in a["frames"]:
        out.append('<Item class="Keyframe" referent="%s"><Properties><string name="Name">Keyframe</string><float name="Time">%.5f</float></Properties>' % (Ref.new(), f["t"]))
        out.append(pose_xml("HumanoidRootPart", f["poses"], used))
        for m in f.get("markers", []):
            out.append('<Item class="KeyframeMarker" referent="%s"><Properties><string name="Name">%s</string><string name="Value">%s</string></Properties></Item>'
                       % (Ref.new(), escape(m[0]), escape(m[1] if len(m) > 1 else "")))
        out.append("</Item>")
    out.append("</Item></roblox>")
    return "\n".join(out)

if __name__ == "__main__":
    a = json.load(open(sys.argv[1]))
    open(sys.argv[2], "w").write(to_rbxmx(a))
    print("wrote", sys.argv[2], len(a["frames"]), "frames")
