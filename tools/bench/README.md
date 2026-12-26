# 작업대 — 굽고 재고 견주는 짧은 도구들 (12-26, 5층에서 쓴 그대로)

중간 결과를 모두 `/tmp/f5/` 에 두고 씀. 작업 공간이 새로 열리면 비어 있으니 **먼저**:
```
mkdir -p /tmp/f5/shot && cp tools/bench/*.sh tools/bench/*.py /tmp/f5/ && cp -r assets/floor5/ref /tmp/f5/ref
python3 tools/floor5_tiles.py /tmp/f5/tile          # 바닥 그림(소품 붓도 이것을 씀)
```

| 도구 | 무엇 |
|---|---|
| `w1.sh 이름,…` | 모형 여러 개를 두 개씩 구워 `/tmp/f5/w1` 에(기록 `w1.0.log` · `w1.1.log`). 먼 모형은 앞에 `F5_LOW=.2` |
| `calm.sh <폴더> 이름,…` | 갓 구운 망령 바위의 푸른 기 덜기 — **한 번만** |
| `w3.sh` | 망령 벽 셋 · 해골 절벽 둘을 다시 굽고 벽 묶음(`ds_f5t_props` · `ds_f5t_low`)까지 — 다른 묶음도 이 꼴로 |
| `sceneview.py` · `rowview.py` | 게임에 넣기 전에 구운 모형을 한 자리에서 보거나 옆으로 늘어놓고 보기 |
| `holescan.py` · `openscan.py` | 뚫린 가장자리 · 면이 빠진 모형 찾기 |
| `frontlum.py` | 새로 구운 것이 옛것보다 앞면이 어두워졌는지 |
| `last.sh <이름> <시안 번호> [몇 번째 전]` | 방금 찍은 게임 화면을 시안과 나란히 놓고 밝기 · 색 재기(`cmp.py`). 시안 24장은 `assets/floor5/ref/` |
| `board.py` | 시안과 게임 화면을 짝지어 `assets/floor5/5층_완성_*.jpg` 로 |
| `quality_boards.py` | `assets/quality/` 비교 그림(찍은 화면은 `/tmp/f5/q/`) |
| `sync_prep.sh <파일…>` | 코드 묶음 만들기 + 대조표(`HANDOFF` 3장 순서의 첫걸음) |
