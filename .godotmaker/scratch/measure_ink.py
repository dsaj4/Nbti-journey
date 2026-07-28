import sys

import numpy as np
from PIL import Image

path = sys.argv[1] if len(sys.argv) > 1 else "e2e/screenshots/scene_JudgmentView_final.png"
img = np.array(Image.open(path).convert("RGB")).astype(int)
dark = img.sum(axis=2) < 300


def longest_run(row):
    longest = 0
    cur = 0
    for v in row:
        cur = cur + 1 if v else 0
        if cur > longest:
            longest = cur
    return longest


def report(name, x0, x1, y0, y1):
    border_rows = []
    ink = []
    for y in range(y0, y1):
        row = dark[y, x0:x1]
        longest = longest_run(row)
        count = int(row.sum())
        if longest > 300:
            border_rows.append(y)
        elif 10 < count:
            ink.append((y, count))
    print(f"== {name} x={x0}..{x1} y={y0}..{y1}")
    print("border rows:", border_rows)
    groups = []
    for y, c in ink:
        if groups and y - groups[-1][1] <= 2:
            groups[-1] = (groups[-1][0], y)
        else:
            groups.append((y, y))
    print("ink groups (top,bottom):", groups)


report("facts-panel", 750, 1235, 100, 330)
report("observation-band", 110, 595, 420, 670)
