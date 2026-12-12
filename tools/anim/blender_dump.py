# 블렌더 안에서 실행: 믹사모 FBX → 뼈 세계 회전 JSON (tools/anim/mixamo.py 가 읽는 꼴)
#   exec(open(r"...\tools\anim\blender_dump.py", encoding="utf-8").read()); dump_all(["sword and shield slash", ...])
#   JSON: {"name","fps","rest":{뼈:[3x3 세계 회전]},"hipsRest":[x,y,z],"frames":[{뼈:[3x3], "_hips":[x,y,z]}]}
#   (12-11 밤 처음 쓸 때는 블렌더 MCP 에 바로 넣어 돌렸고, 12-12 밤 평타 작업 때 파일로 남김)
import json
import os

import bpy

SRC = r"C:\Users\a0106\Documents\DungeonAssets\anim\mixamo"
DST = r"C:\Users\a0106\Documents\DungeonAssets\anim\mixamo_json"
BONES = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
         "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
         "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]


def _m3(m):
    r = m.to_3x3().normalized()
    return [round(r[i][j], 6) for i in range(3) for j in range(3)]


def dump(fbx_name, out_name=None):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, fbx_name + ".fbx"))
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    pre = ""
    for b in arm.pose.bones:
        if b.name.endswith("Hips"):
            pre = b.name[: -len("Hips")]
    act = arm.animation_data.action
    f0, f1 = (int(round(x)) for x in act.frame_range)
    sc = bpy.context.scene
    fps = sc.render.fps / sc.render.fps_base
    mw = arm.matrix_world
    rest = {}
    for n in BONES:
        b = arm.data.bones.get(pre + n)
        if b:
            rest[n] = _m3(mw @ b.matrix_local)
    hb = arm.data.bones[pre + "Hips"]
    hips_rest = list(mw @ hb.head_local)
    frames = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        fr = {}
        for n in BONES:
            pb = arm.pose.bones.get(pre + n)
            if pb:
                fr[n] = _m3(mw @ pb.matrix)
        hp = arm.pose.bones[pre + "Hips"]
        fr["_hips"] = [round(x, 5) for x in (mw @ hp.head)]
        frames.append(fr)
    name = out_name or fbx_name.replace(" ", "_").replace("(", "").replace(")", "")
    os.makedirs(DST, exist_ok=True)
    json.dump({"name": name, "fps": fps, "rest": rest, "hipsRest": [round(x, 6) for x in hips_rest], "frames": frames},
              open(os.path.join(DST, name + ".json"), "w"))
    return "%s %d frames %.0ffps" % (name, len(frames), fps)


def dump_all(names):
    return [dump(n) for n in names]
