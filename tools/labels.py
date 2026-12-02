"""고정 글자(메뉴·창 제목·종족·직업·스킬 이름)를 본명조 Black 그림으로 만든다.

로블록스는 한글 글꼴을 바꿀 수 없어서, 글자가 정해진 곳은 그림으로 대신 넣는다.
- 글자는 흰색 + 얇은 검정 테두리 → 게임에서 ImageColor3로 색을 입힌다(테두리는 검정 그대로)
- 결과: assets/labels/<이름>.png, assets/labels/manifest.json (글자 → 파일)
- 로블록스 업로드 후 src/shared/Config/LabelImages.luau 에 글자 → rbxassetid 를 적는다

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
SIZE = 96  # 그릴 때 글자 크기(px). 게임에서는 줄여 쓰므로 크게 그린다
STROKE = 4  # 테두리 두께(px, SIZE 기준) — 게임 글자 크기 48 기준 약 2px
PAD = 8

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
    font = ImageFont.truetype(FONT, SIZE, index=font_index(FONT))
    manifest = {}
    for t in ordered:
        img = render(t, font)
        name = file_name(t)
        img.save(os.path.join(OUT, name))
        manifest[t] = {"file": name, "w": img.width, "h": img.height}
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    print(len(manifest), "labels")


if __name__ == "__main__":
    main()
