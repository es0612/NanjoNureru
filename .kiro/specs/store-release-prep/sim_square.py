# 床の 1m 四方を塗ったとき、アプリの数え方（5cm マス・中心が円の中）で何 m² と出るかの見積もり。
# アプリの値: 半径 = size*0.4, size ~ U(0.12, 0.24)。散らばりは画面で ±22pt（距離で変わるので 5cm と 10cm の 2 通り）。
import random, math
def run(margin, scatter, shots, seed):
    rnd = random.Random(seed); cell = 0.05; cells = set()
    for _ in range(shots):
        cx = rnd.uniform(margin, 1 - margin) + rnd.uniform(-scatter, scatter)
        cy = rnd.uniform(margin, 1 - margin) + rnd.uniform(-scatter, scatter)
        r = 0.4 * rnd.uniform(0.12, 0.24)
        a0, a1 = math.floor((cx - r) / cell) - 1, math.ceil((cx + r) / cell) + 1
        b0, b1 = math.floor((cy - r) / cell) - 1, math.ceil((cy + r) / cell) + 1
        for a in range(a0, a1 + 1):
            for b in range(b0, b1 + 1):
                px, py = (a + .5) * cell, (b + .5) * cell
                if (px - cx) ** 2 + (py - cy) ** 2 <= r * r: cells.add((a, b))
    return len(cells) * cell * cell
print("照準の範囲      散らばり  発数  → 面積(5回の最小〜最大)")
for margin, label in [(0.0, "印いっぱいまで"), (0.10, "印の10cm内側"), (0.15, "印の15cm内側")]:
    for scatter in (0.05, 0.10):
        for shots in (300, 500, 700):
            v = [run(margin, scatter, shots, s) for s in range(5)]
            print(f"{label:<10} ±{scatter*100:.0f}cm  {shots:>4}  → {min(v):.2f}〜{max(v):.2f}")
print("同じ所を60秒（手ぶれ±3cm・720発）")
for scatter in (0.05, 0.10, 0.20):
    v = []
    for s in range(5):
        rnd = random.Random(s); cells=set(); cell=0.05
        for _ in range(720):
            cx = rnd.uniform(-0.03,0.03)+rnd.uniform(-scatter,scatter); cy = rnd.uniform(-0.03,0.03)+rnd.uniform(-scatter,scatter)
            r = 0.4*rnd.uniform(0.12,0.24)
            for a in range(math.floor((cx-r)/cell)-1, math.ceil((cx+r)/cell)+2):
                for b in range(math.floor((cy-r)/cell)-1, math.ceil((cy+r)/cell)+2):
                    px,py=(a+.5)*cell,(b+.5)*cell
                    if (px-cx)**2+(py-cy)**2<=r*r: cells.add((a,b))
        v.append(len(cells)*cell*cell)
    print(f"散らばり ±{scatter*100:.0f}cm → {min(v):.2f}〜{max(v):.2f}")
