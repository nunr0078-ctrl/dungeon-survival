# 막대 이름 대신 쓰는 작은 픽셀 그림 셋(12-23): 심장(체력 HP) · 영혼 불꽃(영혼력 MP) · 번개(기력 SP). 16×16, 어두운 테 + 세 톤
#   python3 tools/ui/pixel_vital.py <출력 폴더>  → v_hp.png · v_mp.png · v_sp.png (16칸 그대로)
import os, sys
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pixel_vital"
os.makedirs(OUT, exist_ok=True)
ART = {
    "v_hp": (dict(o="2a0808", H="f2a08c", M="c0423a", L="7e2220"), [
        "................",
        "..oooo....oooo..",
        ".oHHMMo..oMMMMo.",
        "oHHMMMMooMMMMMLo",
        "oHMMMMMMMMMMMMLo",
        "oHMMMMMMMMMMMMLo",
        "oMMMMMMMMMMMMLLo",
        "oMMMMMMMMMMMMLLo",
        ".oMMMMMMMMMMLLo.",
        "..oMMMMMMMMLLo..",
        "...oMMMMMMLLo...",
        "....oMMMMLLo....",
        ".....oMMLLo.....",
        "......oLLo......",
        ".......oo.......",
        "................"]),
    "v_mp": (dict(o="160c2e", H="e2d6ff", M="9a7ce0", L="5c43a0", W="ffffff"), [
        ".......o........",
        "......oMo.......",
        "......oMMo......",
        ".....oMMMo..o...",
        "....oHMMMMooMo..",
        "...oHMMMMMMMMo..",
        "..oHMMMMMMMMMLo.",
        "..oHMMMHHMMMMLo.",
        ".oHMMMHHHHMMMLLo",
        ".oHMMHHWWHHMMLLo",
        ".oMMMHWWWWHMMLLo",
        ".oMMMHWWWWHMLLLo",
        "..oMMHHWWHHMLLo.",
        "...oMMHHHHMLLo..",
        "....ooMMMLLoo...",
        "......ooooo....."]),
    "v_sp": (dict(o="2c1c04", H="fff0b4", M="d8ac48", L="96691f"), [
        "........oooooo..",
        ".......oHMMMLo..",
        "......oHMMMLo...",
        "......oHMMLo....",
        ".....oHMMLo.....",
        "....oHMMMoooo...",
        "...oHMMMMMMMLo..",
        "...oooMMMMMLo...",
        ".....oHMMMLo....",
        ".....oHMMLo.....",
        "....oHMMLo......",
        "....oHMLo.......",
        "...oHMLo........",
        "...oMLo.........",
        "...oLo..........",
        "...oo..........."]),
}
for n, (col, rows) in ART.items():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in col: c = col[ch]; px[x, y] = tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    im.save(os.path.join(OUT, n + ".png"))
