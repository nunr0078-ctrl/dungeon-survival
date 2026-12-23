# 오른쪽 메뉴 열 칸의 그림(12-23 사용자 「정수 2배·경험치 2배·골드·영혼석 그림마냥 싹」)
#   1차(물건을 작게 줄여 넣은 것)는 「다시 제대로 — 골드·영혼석·드롭률 2배·VIP 가 어떻게 통과했나 딱 그렇게만」 → 통과한 그림의 규칙 그대로:
#     동전 하나(색마다 다름) · 가운데 문양 하나만 크게(16칸 안팎) · 문양은 세 톤(밝음·본색·어두운 테) · 손으로 찍은 점 그림(줄인 그림 아님)
#   python3 tools/ui/pixel_menu.py <출력 폴더>  → m_<이름>.png
import os, sys
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pixel_menu"
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], OUT]
exec(open(os.path.join(HERE, "pixel_coins.py")).read().split("GOLD = dict(")[0])


def P(face, hi, lo, rim, rhi, rlo, groove, out): return dict(outline=out, rim=rim, rim_hi=rhi, rim_lo=rlo, groove=groove, face=face, face_hi=hi, face_lo=lo, spark="ffffff")


# 문양 글자: o 어두운 테 · H 밝음 · M 본색 · L 그늘 · 나머지 글자는 물건마다
ART = {
    # 가방: 주황 동전 + 크림빛 배낭
    "bag": (P("d9762b", "f7a35a", "a8521a", "e88a3c", "ffc48a", "a8521a", "6b300c", "2e1405"), dict(o="5a270a", H="fff4da", M="f2d6a0", L="c99a58", b="8a4414"), [
        "......oooo......",
        ".....oHooMo.....",
        ".....oH..Mo.....",
        "...oooooooooo...",
        "..oHHHHHHMMMMo..",
        ".oHHHHHHHMMMMMo.",
        ".oHHHHHHMMMMMLo.",
        ".oHHHHooooMMMLo.",
        ".ooooooHMoooooo.",
        ".oHHHHoHMoMMMLo.",
        ".oHHHHooooMMMLo.",
        ".oHHHHHMMMMMMLo.",
        ".oHooooooooooLo.",
        ".oHoHHHMMMMMoLo.",
        ".oHoHHHMMMMMoLo.",
        "..oooooooooooo.."]),
    # 장비: 붉은 동전 + 은빛 검
    "equip": (P("b52a2e", "e25a52", "801a1e", "d84a48", "ff9a8c", "801a1e", "4e0e12", "240507"), dict(o="3a0a0e", H="ffffff", M="d7dfea", L="93a0b4", g="ffd45e", G="b97a1c", w="8a5426"), [
        "............oooo",
        "...........oHHMo",
        "..........oHHMLo",
        ".........oHHMLo.",
        "........oHHMLo..",
        ".......oHHMLo...",
        "......oHHMLo....",
        ".oo..oHHMLo.....",
        "ogGooHHMLo......",
        "oggGoHMLo.......",
        ".oggGoLo........",
        "..oggGo.........",
        ".owoggGo........",
        "owwo.oGGo.......",
        "ogwo..oo........",
        ".oo............."]),
    # 스탯: 남색 동전 + 금빛 막대 셋(오르는)
    "stats": (P("2f55b8", "6288ea", "1f3a86", "4c74dc", "a3bcff", "1f3a86", "122354", "070f28"), dict(o="0f1c46", H="fff0b0", M="ffcf52", L="d8922a"), [
        "..........ooooo",
        "..........oHMLo",
        "..........oHMLo",
        "..........oHMLo",
        ".....ooooooHMLo",
        ".....oHMLooHMLo",
        ".....oHMLooHMLo",
        ".....oHMLooHMLo",
        "ooooooHMLooHMLo",
        "oHMLooHMLooHMLo",
        "oHMLooHMLooHMLo",
        "oHMLooHMLooHMLo",
        "oHMLooHMLooHMLo",
        "ooooooooooooooo"]),
    # 스킬: 하늘 동전 + 노란 번개
    "skill": (P("2a94dc", "74c8ff", "1a689f", "46aef0", "b4e4ff", "1a689f", "0d3f66", "051c30"), dict(o="0b3352", H="fffbd0", M="ffe04a", L="f2a41e"), [
        "......oooooo..",
        ".....oHHMMMo..",
        ".....oHMMMo...",
        "....oHHMMo....",
        "....oHMMo.....",
        "...oHHMMoooo..",
        "...oHMMMMMMo..",
        "..oHHHMMMLo...",
        "..ooooMMLo....",
        ".....oMLo.....",
        "....oMLo......",
        "....oLLo......",
        "...oLLo.......",
        "...oLo........",
        "...oo........."]),
    # 퀘스트: 갈색 동전 + 양피지 두루마리
    "quest": (P("9a5a2e", "c98650", "6e3c1b", "b8733c", "eeb07c", "6e3c1b", "452209", "1f0e03"), dict(o="42210a", H="fffaea", M="f3deb0", L="cfa968", r="d8352f", t="a87d48"), [
        ".oooooooooooo..",
        "oHHHHHHHHMMMMo.",
        "oLoooooooooooo.",
        ".ooHHHHHMMMMo..",
        "..oHttttttMMo..",
        "..oHHHHHMMMMo..",
        "..oHttttttMMo..",
        "..oHHHHHMMMMo..",
        "..oHtttMMrrMo..",
        "..oHHHHMrrrro..",
        "..oHHHHMMrrMo..",
        ".oooooooooooooo",
        ".oHHHHHHHHMMMLo",
        "..oooooooooooo."]),
    # 정수: 청록 동전 + 보라 구슬(정수 드롭률 그림과 한 벌)
    "essence": (P("2aa5b8", "69d8dc", "16748c", "2391a6", "7fe6ea", "125c72", "0b3f52", "06222c"), dict(o="3a1060", H="e2b0ff", M="b765f5", L="8a35d6", w="ffffff"), [
        ".....ooooo.....",
        "...ooHHHHHoo...",
        "..oHHHHHHMMMo..",
        ".oHHwwHHMMMMMo.",
        ".oHwwHHMMMMMMo.",
        "oHHwHHMMMMMMLLo",
        "oHHHHMMMMMMMLLo",
        "oHHHMMMMMMMLLLo",
        "oHHMMMMMMMMLLLo",
        "oHMMMMMMMMLLLLo",
        ".oMMMMMMMLLLLo.",
        ".oMMMMMLLLLLLo.",
        "..oMMLLLLLLLo..",
        "...ooLLLLLoo...",
        ".....ooooo....."]),
    # 파티: 초록 동전 + 두 사람
    "party": (P("3fa04a", "7fd87c", "2a7034", "58bc60", "aef2a6", "2a7034", "16441e", "081f0c"), dict(o="123a18", H="ffffff", M="e9f2dc", L="b4cfa4", d="7fae78", D="5c8c58"), [
        "....ooo..........",
        "...oHHMo..ooo....",
        "..oHHHMMooddDo...",
        "..oHHHMMoodddDo..",
        "..oHHHMLooddDDo..",
        "..oHHMMLooddDDo..",
        "...oHMLo.oDDDo...",
        "..oooooooooooo...",
        ".oHHHHMMModdddDo.",
        "oHHHHHMMMModdddDo",
        "oHHHHMMMMModddDDo",
        "oHHHHMMMMLodddDDo",
        "oHHHMMMMLLoddDDDo",
        "oooooooooooooooo."]),
    # 종족: 자줏빛 동전 + 뿔 투구
    "race": (P("a03a86", "d772bd", "722560", "bf55a4", "f5a8df", "722560", "48123b", "20061a"), dict(o="380d2e", H="ffffff", M="d3dbe6", L="94a0b2", h="fff0c4", n="dfc07c", e="380d2e", g="ffcf52"), [
        "oo.............oo",
        "oho...........ono",
        "ohho..ooooo..onno",
        "ohhhooHHgMMoonnno",
        ".ohhoHHHgMMMonno.",
        "..ooHHHHgMMMLoo..",
        "...oHHHHgMMMLo...",
        "...oHHHHgMMMLo...",
        "...oHeeegeeeLo...",
        "...oHHeegeeMLo...",
        "...oHHHHgMMMLo...",
        "...oHHHeeeMMLo...",
        "...oHHHeeeMLLo...",
        "....oHHeeeMLo....",
        ".....ooooooo....."]),
    # 상점: 분홍 동전 + 차양 가게
    "shop": (P("e8568c", "ff94b8", "b23566", "f47aa6", "ffc4d8", "b23566", "701a3e", "35081b"), dict(o="5a1230", H="ffffff", M="ffe9c8", L="e0b884", r="f0453e", R="b82a28", y="ffd45e", w="a86832"), [
        "..ooooooooooooo..",
        ".oHHrrrHHHrrrMMo.",
        ".oHHrrrHHHrrrMMo.",
        "oHHHrrrHHHrrRMMMo",
        "oHHrrrrHHHrrRRMMo",
        "oHHrrrrHHHrrRRMMo",
        ".ooRRRooooRRRooo.",
        "..oMoooMMMoooMo..",
        "..oMMMMMMMMMMLo..",
        "..oMooooMoooMLo..",
        "..oMoyyoMowoMLo..",
        "..oMoyyoMowoMLo..",
        "..oMooooMowoLLo..",
        "..oMMMMMMowoLLo..",
        "..ooooooooooooo.."]),
    # 설정: 회청 동전 + 톱니
    "settings": (P("5f6f86", "93a5bf", "414e61", "7888a2", "bccbe2", "414e61", "262f3d", "10151d"), dict(o="1d2532", H="ffffff", M="dbe3ee", L="a2b0c4"), [
        "......oooo......",
        "..oo..oHMo..oo..",
        ".oHHoooHMoooMMo.",
        ".oHHHHHHMMMMMMo.",
        "..oHHHHHMMMMMo..",
        "..oHHHooooMMMo..",
        "oooHHoo..ooMMooo",
        "oHHHHo....oMMMLo",
        "oHHHHo....oMMLLo",
        "oooHMoo..ooMLooo",
        "..oHMMooooMLLo..",
        "..oHMMMMMMLLLo..",
        ".oHMMMMMMLLLLLo.",
        ".oMMoooMLoooLLo.",
        "..oo..oMLo..oo..",
        "......oooo......"]),
}
for n, (pal, col, rows) in ART.items():
    w, h = max(map(len, rows)), len(rows)

    def em(px, p, rows=rows, col=col, w=w, h=h):
        x0, y0 = 16 - (w + 1) // 2, 16 - (h + 1) // 2
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in col: px[x0 + i, y0 + j] = hexc(col[ch])
    coin(pal, em, "m_" + n)

# 게임에 넣는 한 장(menu_coins.png): 동전 열 개 5×2(칸 34) + 셋째 줄에 막대 그림 셋(pixel_vital.py, 칸 18)
#   12-23 사용자 「색감만 살짝 죽여서 톤다운」 → 「가. 살짝」 = 채도 ×0.74 · 밝기 ×0.92
if os.path.exists(os.path.join(OUT, "v_hp.png")) and os.path.exists(os.path.join(OUT, "m_quest.png")):
    import numpy as np
    S_ = Image.new("RGBA", (170, 86), (0, 0, 0, 0))
    for i, n in enumerate(("bag", "equip", "stats", "skill", "quest", "essence", "party", "race", "shop", "settings")):
        a = np.asarray(Image.open(os.path.join(OUT, f"m_{n}.png")).convert("RGBA").resize((32, 32), Image.NEAREST)).astype(np.float32)
        g = (a[..., :3] * [.3, .59, .11]).sum(-1, keepdims=True); a[..., :3] = (g + (a[..., :3] - g) * .74) * .92
        S_.paste(Image.fromarray(a.clip(0, 255).round().astype(np.uint8), "RGBA"), ((i % 5) * 34 + 1, (i // 5) * 34 + 1))
    for i, n in enumerate(("hp", "mp", "sp")): S_.paste(Image.open(os.path.join(OUT, f"v_{n}.png")), (i * 18 + 1, 69))
    S_.save(os.path.join(OUT, "menu_coins.png"))
