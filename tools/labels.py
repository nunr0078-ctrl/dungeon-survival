"""고정 글자(메뉴·창 제목·종족·직업·스킬 이름)를 본명조 Black 그림으로 만든다.

로블록스는 한글 글꼴을 바꿀 수 없어서, 글자가 정해진 곳은 그림으로 대신 넣는다.
- 글자는 흰색 + 얇은 검정 테두리 → 게임에서 ImageColor3로 색을 입힌다(테두리는 검정 그대로)
- 결과: 1024×1024 시트 몇 장(assets/labels/sheet_N.png)에 모아 담고(업로드 횟수 절약),
  src/shared/Config/LabelAtlas.luau 에 글자 → 시트 번호·위치를 적는다
- 시트를 로블록스에 올린 뒤 LabelAtlas.luau 의 SHEETS 에 rbxassetid 를 적는다(다시 만들어도 SHEETS 는 유지)

실행: python3 tools/labels.py  (Noto Serif CJK 글꼴 필요, 상업 무료 OFL)
"""
import hashlib
import json
import os
import re

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "labels")
FONT = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Black.ttc"
SIZE = 72  # 그릴 때 글자 크기(px). 게임에서는 줄여 쓰므로 크게 그린다
STROKE = 3  # 테두리 두께(px, SIZE 기준) — 게임 글자 크기 48 기준 약 2px
PAD = 6
SHEET = 1024  # 로블록스는 1024보다 큰 그림을 줄여 버리므로 시트는 1024×1024

# 코드 곳곳의 고정 글자
FIXED = [
    # 메뉴
    "가방", "장비", "스탯", "스킬", "정수", "종족", "상점", "설정",
    # 종족 창
    "현재 종족", "종족 능력", "다시 뽑기 확률", "장점", "단점", "다시 뽑기", "변경권", "입력", "지금", "남은 뽑기",
    # 전투·기타
    "공격", "회피", "직업 선택", "영혼력", "기력",
]


def from_config(path, key="name"):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return re.findall(r'\b%s = "([^"]+)"' % key, f.read())


def font_index(path, want="KR"):
    for i in range(16):
        try:
            if want in ImageFont.truetype(path, 20, index=i).getname()[0]:
                return i
        except OSError:
            break
    return 0


def file_name(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12] + ".png"


def render(text, font):
    left, top, right, bottom = font.getbbox(text, stroke_width=STROKE)
    w, h = right - left + PAD * 2, bottom - top + PAD * 2
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((PAD - left, PAD - top), text, font=font, fill=(255, 255, 255, 255),
                             stroke_width=STROKE, stroke_fill=(0, 0, 0, 255))
    return img


def pack(images):
    """선반 방식으로 1024 시트에 차곡차곡 담는다. 반환: [(sheet, x, y)]"""
    order = sorted(range(len(images)), key=lambda i: -images[i].height)
    places = [None] * len(images)
    sheet, x, y, shelf = 0, 0, 0, 0
    for i in order:
        w, h = images[i].size
        if x + w > SHEET:
            x, y, shelf = 0, y + shelf, 0
        if y + h > SHEET:
            sheet, x, y, shelf = sheet + 1, 0, 0, 0
        places[i] = (sheet, x, y)
        x += w
        shelf = max(shelf, h)
    return places


def read_sheet_ids(path):
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as f:
        m = re.search(r"LabelAtlas\.SHEETS = \{(.*?)\}", f.read(), re.S)
    return dict(re.findall(r'\[(\d+)\] = "([^"]*)"', m.group(1))) if m else {}


def lua_str(t):
    return '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    texts = list(FIXED)
    texts += from_config("src/shared/Config/Races.luau")
    texts += from_config("src/shared/Config/Jobs.luau")  # 직업·스킬·기본 공격 이름
    seen, ordered = set(), []
    for t in texts:
        if t not in seen:
            seen.add(t)
            ordered.append(t)
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".png") or f == "manifest.json":
            os.remove(os.path.join(OUT, f))
    font = ImageFont.truetype(FONT, SIZE, index=font_index(FONT))
    images = [render(t, font) for t in ordered]
    places = pack(images)
    n = max(p[0] for p in places) + 1
    sheets = [Image.new("RGBA", (SHEET, SHEET), (0, 0, 0, 0)) for _ in range(n)]
    for img, (si, x, y) in zip(images, places):
        sheets[si].paste(img, (x, y))
    for i, sh in enumerate(sheets):
        sh.save(os.path.join(OUT, "sheet_%d.png" % (i + 1)))

    atlas = os.path.join(ROOT, "src", "shared", "Config", "LabelAtlas.luau")
    ids = read_sheet_ids(atlas)
    lines = [
        "-- 자동 생성: tools/labels.py (손으로 고치지 말 것 — SHEETS 의 업로드 번호만 직접 적는다)",
        "-- 고정 글자를 본명조 Black 그림으로 보여 주기 위한 시트 위치표. 흰 글자 + 얇은 검정 테두리라 ImageColor3로 색을 입힌다.",
        "local LabelAtlas = {}",
        "",
        "LabelAtlas.SIZE = %d -- 그릴 때 글자 크기(px)" % SIZE,
        "LabelAtlas.SHEETS = {",
    ]
    for i in range(n):
        lines.append('\t[%d] = "%s", -- assets/labels/sheet_%d.png' % (i + 1, ids.get(str(i + 1), ""), i + 1))
    lines += ["}", "", "-- 글자 → { 시트, x, y, 너비, 높이 }", "LabelAtlas.list = {"]
    for t, img, (si, x, y) in zip(ordered, images, places):
        lines.append("\t[%s] = { %d, %d, %d, %d, %d }," % (lua_str(t), si + 1, x, y, img.width, img.height))
    lines += ["}", "", "return LabelAtlas", ""]
    with open(atlas, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(len(ordered), "labels in", n, "sheet(s)")


if __name__ == "__main__":
    main()
