"""DAYCUT 종목 인물 스티커 엔진: 파인라인 윤곽 인물 (100 x 100 단위, 위가 y = 0).

몸은 머리 · 목 · 몸통 · 팔 · 다리를 굵기가 줄어드는 캡슐로 만들고, 그 **윤곽선만** 한 가지 굵기(`S`)로 그린다.
뒤에 있는 부분의 선은 앞에 오는 부분이 덮은 자리에서 끊어 지운다 (겹친 선이 엉키지 않게).
그다음 정한 자리에서 선을 살짝 끊어 여백을 준다 (에디토리얼 드로잉 느낌).

결과는 design.py 요소와 같은 꼴: ("line", 경로, 두께, 점선) · ("fill", 경로).
"""
import math

S = 1.6            # 선 두께 (100 단위, 화면에 맞춘 뒤). 인물 · 장비 모두 이 굵기 하나
MARGIN = S * 0.95  # 앞 부분 윤곽에서 이만큼 떨어진 자리까지 뒤 선을 지운다
STEP = 0.4         # 선 샘플 간격

# ---------------------------------------------------------------- 기하

def add(a, b): return (a[0] + b[0], a[1] + b[1])
def sub(a, b): return (a[0] - b[0], a[1] - b[1])
def mul(a, k): return (a[0] * k, a[1] * k)
def length(a): return math.hypot(a[0], a[1])
def lerp(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

def norm(a):
    l = length(a)
    return (a[0] / l, a[1] / l) if l > 1e-9 else (0.0, 0.0)

def polar(p, deg, r):
    """p 에서 deg 방향(0 = 오른쪽, 90 = 아래)으로 r 만큼"""
    a = math.radians(deg)
    return (p[0] + math.cos(a) * r, p[1] + math.sin(a) * r)

def chain(start, *bones):
    """뼈 (각도, 길이) 를 차례로 이어 관절 목록을 만든다"""
    pts = [start]
    for deg, r in bones:
        pts.append(polar(pts[-1], deg, r))
    return pts

def catmull(pts, closed=False):
    """관절을 지나는 부드러운 곡선 (centripetal Catmull-Rom) → 촘촘한 점"""
    if len(pts) < 2:
        return list(pts)
    P = list(pts)
    if closed:
        P = [P[-1]] + P + [P[0], P[1]]
    else:
        P = [sub(mul(P[0], 2), P[1])] + P + [sub(mul(P[-1], 2), P[-2])]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        t0 = 0.0
        t1 = t0 + max(length(sub(p1, p0)), 1e-6) ** 0.5
        t2 = t1 + max(length(sub(p2, p1)), 1e-6) ** 0.5
        t3 = t2 + max(length(sub(p3, p2)), 1e-6) ** 0.5
        n = max(2, int(length(sub(p2, p1)) / STEP))
        for k in range(n):
            t = t1 + (t2 - t1) * k / n
            a1 = add(mul(p0, (t1 - t) / (t1 - t0)), mul(p1, (t - t0) / (t1 - t0)))
            a2 = add(mul(p1, (t2 - t) / (t2 - t1)), mul(p2, (t - t1) / (t2 - t1)))
            a3 = add(mul(p2, (t3 - t) / (t3 - t2)), mul(p3, (t - t2) / (t3 - t2)))
            b1 = add(mul(a1, (t2 - t) / (t2 - t0)), mul(a2, (t - t0) / (t2 - t0)))
            b2 = add(mul(a2, (t3 - t) / (t3 - t1)), mul(a3, (t - t1) / (t3 - t1)))
            out.append(add(mul(b1, (t2 - t) / (t2 - t1)), mul(b2, (t - t1) / (t2 - t1))))
    if not closed:
        out.append(pts[-1])
    return out

def cumlen(poly):
    acc = [0.0]
    for a, b in zip(poly, poly[1:]):
        acc.append(acc[-1] + length(sub(b, a)))
    return acc

def resample(poly, step=STEP):
    if len(poly) < 2:
        return poly
    acc = cumlen(poly)
    total = acc[-1]
    n = max(1, int(total / step))
    out, j = [], 0
    for k in range(n + 1):
        d = total * k / n
        while j < len(poly) - 2 and acc[j + 1] < d:
            j += 1
        seg = acc[j + 1] - acc[j]
        out.append(lerp(poly[j], poly[j + 1], 0 if seg < 1e-9 else (d - acc[j]) / seg))
    return out

def normals(poly):
    out = []
    for i in range(len(poly)):
        a = poly[max(0, i - 1)]; b = poly[min(len(poly) - 1, i + 1)]
        d = norm(sub(b, a))
        out.append((-d[1], d[0]))
    return out

def profile(keys, t):
    """keys = [(t, w), ...] 사이를 곧게(선형) 잇는다 — 기하학적인 굵기 변화"""
    if t <= keys[0][0]:
        return keys[0][1]
    for (ta, wa), (tb, wb) in zip(keys, keys[1:]):
        if t <= tb:
            u = (t - ta) / (tb - ta) if tb > ta else 1
            return wa + (wb - wa) * u
    return keys[-1][1]


def rounded(pts, r=2.4):
    """관절에서 분명히 꺾이되 모서리만 살짝 둥근 선 (곧은 뼈 + 둥근 코너)"""
    if len(pts) < 3:
        return resample(list(pts))
    out = [pts[0]]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        ra = min(r, length(sub(b, a)) * 0.45); rc = min(r, length(sub(c, b)) * 0.45)
        p0 = add(b, mul(norm(sub(a, b)), ra)); p1 = add(b, mul(norm(sub(c, b)), rc))
        out.append(p0)
        for k in range(1, 8):
            t = k / 8
            out.append(add(add(mul(p0, (1 - t) ** 2), mul(b, 2 * (1 - t) * t)), mul(p1, t * t)))
        out.append(p1)
    out.append(pts[-1])
    return resample(out)


def _seg_x(p1, p2, p3, p4):
    d = (p2[0] - p1[0]) * (p4[1] - p3[1]) - (p2[1] - p1[1]) * (p4[0] - p3[0])
    if abs(d) < 1e-12:
        return None
    t = ((p3[0] - p1[0]) * (p4[1] - p3[1]) - (p3[1] - p1[1]) * (p4[0] - p3[0])) / d
    u = ((p3[0] - p1[0]) * (p2[1] - p1[1]) - (p3[1] - p1[1]) * (p2[0] - p1[0])) / d
    if 0 <= t <= 1 and 0 <= u <= 1:
        return add(p1, mul(sub(p2, p1), t))
    return None


def unloop(poly, window=60):
    """안쪽으로 굽은 관절에서 생기는 작은 꼬임(고리)을 잘라 낸다"""
    out = list(poly)
    i = 0
    while i < len(out) - 3:
        hit = None
        for j in range(i + 2, min(len(out) - 1, i + window)):
            x = _seg_x(out[i], out[i + 1], out[j], out[j + 1])
            if x is not None:
                hit = (j, x)
        if hit:
            j, x = hit
            out = out[:i + 1] + [x] + out[j + 1:]
        i += 1
    return out

def inside(pt, poly):
    x, y = pt; c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]; xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi:
            c = not c
        j = i
    return c

def dist_seg(p, a, b):
    ab = sub(b, a); l2 = ab[0] ** 2 + ab[1] ** 2
    t = 0 if l2 < 1e-12 else max(0, min(1, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / l2))
    return length(sub(p, add(a, mul(ab, t))))

def near(pt, poly, r):
    for a, b in zip(poly, poly[1:] + poly[:1]):
        if dist_seg(pt, a, b) < r:
            return True
    return False

def arc_pts(c, r, a0, a1, rx=None):
    rx = r if rx is None else rx
    n = max(4, int(abs(a1 - a0) / 180 * math.pi * max(r, rx) / STEP))
    return [(c[0] + rx * math.cos(math.radians(a0 + (a1 - a0) * k / n)),
             c[1] + r * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]

def bbox(polys):
    xs = [p[0] for poly in polys for p in poly]; ys = [p[1] for poly in polys for p in poly]
    return min(xs), min(ys), max(xs), max(ys)

# ---------------------------------------------------------------- 장면

class Scene:
    """뒤에서 앞으로 부분을 쌓는다. 앞 부분이 덮은 자리의 뒤 선은 지워진다."""

    corner = 2.6      # 관절 모서리 반지름

    def __init__(self):
        self.lines = []   # [(점 목록, 점선)]
        self.fills = []   # [점 목록]

    def occlude(self, poly, margin=MARGIN):
        kept = []
        box = bbox([poly])
        for pts, dash in self.lines:
            run = []
            for p in pts:
                hidden = (box[0] - margin <= p[0] <= box[2] + margin and box[1] - margin <= p[1] <= box[3] + margin
                          and (inside(p, poly) or near(p, poly, margin)))
                if hidden:
                    if len(run) > 1:
                        kept.append((run, dash))
                    run = []
                else:
                    run.append(p)
            if len(run) > 1:
                kept.append((run, dash))
        self.lines = [(pts, dash) for pts, dash in kept if cumlen(pts)[-1] > 1.2]

    def part(self, outline, strokes, occluder=None, fills=()):
        """outline: 덮는 영역 (None 이면 덮지 않음), strokes: 새로 그릴 선들"""
        cover = occluder if occluder is not None else outline
        if cover:
            self.occlude(cover)
        for s in strokes:
            if isinstance(s, tuple) and len(s) == 2 and isinstance(s[1], (list, type(None))) and s and isinstance(s[0], list):
                self.lines.append((resample(s[0]), s[1]))
            else:
                self.lines.append((resample(s), None))
        for f in fills:
            self.fills.append(f)

    def cut(self, at, gap=3.2):
        """at 근처를 지나는 선을 gap 길이만큼 끊는다 (에디토리얼 여백)"""
        out = []
        for pts, dash in self.lines:
            best = min(range(len(pts)), key=lambda i: length(sub(pts[i], at)))
            if length(sub(pts[best], at)) > 2.5:
                out.append((pts, dash)); continue
            acc = cumlen(pts); mid = acc[best]
            a = [p for p, d in zip(pts, acc) if d < mid - gap / 2]
            b = [p for p, d in zip(pts, acc) if d > mid + gap / 2]
            for run in (a, b):
                if len(run) > 1 and cumlen(run)[-1] > 1.2:
                    out.append((run, dash))
        self.lines = out

    # -------------------------------------------------------- 몸

    def capsule(self, joints, widths, start="open", end="round", occlude=True, extra_cover=None, ends_only=False,
                widths_right=None, skip=()):
        """관절을 지나는 굵기 변하는 몸 부분. widths = [(t, 반폭)], t 는 0(시작)~1(끝) 길이 비율.
        start/end: "open"(선 없음, 다른 부분에 이어짐) · "round"(둥근 끝)"""
        center = rounded(joints, self.corner)
        acc = cumlen(center); total = acc[-1]
        ws = [profile(widths, d / total) for d in acc]
        wr = [profile(widths_right, d / total) for d in acc] if widths_right else ws
        ns = normals(center)
        left = unloop([add(c, mul(n, w)) for c, n, w in zip(center, ns, ws)])
        right = unloop([sub(c, mul(n, w)) for c, n, w in zip(center, ns, wr)])
        d_end = norm(sub(center[-1], center[-2])); d_start = norm(sub(center[0], center[1]))
        def cap(c, d, w, from_pt):
            a = math.degrees(math.atan2(from_pt[1] - c[1], from_pt[0] - c[0]))
            tip = math.degrees(math.atan2(d[1], d[0]))
            # from_pt → tip → 반대쪽 으로 반원
            sweep = ((tip - a + 540) % 360) - 180
            return arc_pts(c, w, a, a + 2 * sweep)
        end_cap = cap(center[-1], d_end, (ws[-1] + wr[-1]) / 2, left[-1])
        start_cap = cap(center[0], d_start, (ws[0] + wr[0]) / 2, right[0])
        poly = left + end_cap[1:-1] + list(reversed(right)) + start_cap[1:-1]
        strokes = []
        if end == "round" and start == "round":
            strokes = [left + end_cap[1:-1] + list(reversed(right)) + start_cap[1:]]
        elif end == "round":
            strokes = [left + end_cap[1:-1] + list(reversed(right))]
        elif start == "round":
            strokes = [list(reversed(right)) + start_cap[1:-1] + left]
        else:
            strokes = [left, right]
        # skip: (옆, t0, t1) — 그 구간의 윤곽선을 비운다 (여백). 옆 = "l" · "r"
        if skip:
            n = len(center)
            def drop(stroke_list):
                out = []
                for st in stroke_list:
                    run = []
                    for p in st:
                        hidden = False
                        for side, t0, t1 in skip:
                            src = left if side == "l" else right
                            i0, i1 = int(t0 * (n - 1)), int(t1 * (n - 1))
                            if any(length(sub(p, q)) < 0.05 for q in src[i0:i1 + 1]):
                                hidden = True; break
                        if hidden:
                            if len(run) > 1: out.append(run)
                            run = []
                        else:
                            run.append(p)
                    if len(run) > 1: out.append(run)
                return out
            strokes = drop(strokes)
        cover = poly if occlude else None
        if extra_cover:
            self.occlude(extra_cover)
        self.part(poly, [] if ends_only else strokes, occluder=cover)
        return poly

    def head(self, c, r=4.6, gap_at=None, gap=70):
        """작은 머리 (이목구비 없음). gap_at 각도 쪽 원을 조금 비운다"""
        poly = arc_pts(c, r, 0, 360)
        if gap_at is None:
            stroke = poly
        else:
            stroke = arc_pts(c, r, gap_at + gap / 2, gap_at + 360 - gap / 2)
        self.part(poly, [stroke])
        return poly

    def fill(self, pts, occlude=True):
        if occlude:
            self.occlude(pts, margin=0.6)
        self.fills.append(pts)

    def line(self, pts, dash=None, smooth=True, cover=None):
        if cover:
            self.occlude(cover)
        pts = catmull(pts) if smooth and len(pts) > 2 else pts
        self.lines.append((resample(pts), dash))

    # -------------------------------------------------------- 내보내기

    def elements(self, fit=True, pad=6):
        lines = [(pts, dash) for pts, dash in self.lines if len(pts) > 1]
        fills = list(self.fills)
        if fit:
            x0, y0, x1, y1 = bbox([p for p, _ in lines] + fills)
            x0 -= S / 2; y0 -= S / 2; x1 += S / 2; y1 += S / 2
            k = (100 - 2 * pad) / max(x1 - x0, y1 - y0)
            ox = (100 - (x1 - x0) * k) / 2 - x0 * k
            oy = (100 - (y1 - y0) * k) / 2 - y0 * k
            tf = lambda p: (p[0] * k + ox, p[1] * k + oy)
            lines = [([tf(p) for p in pts], dash) for pts, dash in lines]
            fills = [[tf(p) for p in f] for f in fills]
        els = []
        for f in fills:
            els.append(("fill", path(simplify(f, 0.12), closed=True)))
        for pts, dash in lines:
            els.append(("line", path(simplify(pts, 0.12)), S, dash))
        return els

# ---------------------------------------------------------------- 경로 문자열

def fnum(v):
    s = f"{v:.1f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def simplify(pts, tol):
    """Ramer-Douglas-Peucker"""
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts); keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        i, j = stack.pop()
        best, bi = 0, -1
        for k in range(i + 1, j):
            d = dist_seg(pts[k], pts[i], pts[j])
            if d > best:
                best, bi = d, k
        if best > tol and bi > 0:
            keep[bi] = True
            stack += [(i, bi), (bi, j)]
    return [p for p, k in zip(pts, keep) if k]

def path(pts, closed=False):
    """점 목록 → 부드러운 3차 베지어 경로 (점을 지나는 Catmull-Rom, 장력 1/6)"""
    if len(pts) == 2:
        return f"M {fnum(pts[0][0])} {fnum(pts[0][1])} L {fnum(pts[1][0])} {fnum(pts[1][1])}"
    P = pts
    n = len(P)
    def get(i):
        if closed:
            return P[i % n]
        return P[max(0, min(n - 1, i))]
    out = [f"M {fnum(P[0][0])} {fnum(P[0][1])}"]
    last = n if closed else n - 1
    for i in range(last):
        p0, p1, p2, p3 = get(i - 1), get(i), get(i + 1), get(i + 2)
        c1 = add(p1, mul(sub(p2, p0), 1 / 6)); c2 = sub(p2, mul(sub(p3, p1), 1 / 6))
        out.append(f"C {fnum(c1[0])} {fnum(c1[1])} {fnum(c2[0])} {fnum(c2[1])} {fnum(p2[0])} {fnum(p2[1])}")
    if closed:
        out.append("Z")
    return " ".join(out)

# ---------------------------------------------------------------- 몸 비율 (단위)

HEAD_R = 4.2
NECK = 3.0
TORSO = 24.0       # 목 아래 ~ 골반
UPPER_ARM = 14.0
FOREARM = 13.0
HAND = 3.2
THIGH = 22.0
SHIN = 21.0
FOOT = 6.5

ARM_W = [(0, 1.9), (0.46, 1.45), (0.89, 1.0), (1, 0.8)]
LEG_W = [(0, 3.5), (0.44, 2.3), (0.84, 1.25), (1, 0.85)]
TORSO_W = [(0, 1.3), (0.1, 4.3), (0.25, 4.4), (0.62, 3.3), (0.9, 3.7), (1, 3.5)]
NECK_W = [(0, 1.3), (1, 1.4)]


class Body:
    """관절 각도로 인물을 세운다. 각도는 도, 0 = 오른쪽, 90 = 아래, -90 = 위.
    near/far: 보는 쪽에 가까운 팔다리 / 먼 팔다리 (먼 쪽을 먼저 그린다)."""

    def __init__(self, pelvis, spine=-90, spine_bend=0, neck=None, head_dx=0.0):
        self.pelvis = pelvis
        self.spine = spine
        self.bend = spine_bend
        self.neck_angle = spine if neck is None else neck
        top = polar(pelvis, spine, TORSO)
        mid = polar(lerp(pelvis, top, 0.5), spine + 90, spine_bend)
        self.torso_joints = [top, pelvis]  # 몸통은 곧은 기하학 라인
        self.top = top
        self.shoulder = polar(top, spine + 180, 2.0)  # 목 아래 조금
        self.neck_top = polar(top, self.neck_angle, NECK)
        self.head_c = polar(self.neck_top, self.neck_angle, HEAD_R - 0.6)
        self.head_c = (self.head_c[0] + head_dx, self.head_c[1])
        self.hip = polar(pelvis, spine + 180, 1.2)

    def arm(self, a1, a2, a3=None, shoulder=None, upper=UPPER_ARM, fore=FOREARM):
        s = shoulder or polar(self.top, self.spine + 180, 3.4)
        e = polar(s, a1, upper); w = polar(e, a2, fore); h = polar(w, a2 if a3 is None else a3, HAND)
        return [s, e, w, h]

    def leg(self, a1, a2, a3=None, hip=None, thigh=THIGH, shin=SHIN, foot=FOOT):
        h = hip or self.hip
        k = polar(h, a1, thigh); a = polar(k, a2, shin)
        t = polar(a, a3 if a3 is not None else 0, foot)
        return [h, k, a, t]


def draw_body(sc, body, arms_far=(), legs_far=(), legs_near=(), arms_near=(),
              head_gap=None, extras_back=None, extras_mid=None, legs_front=False):
    """먼 팔 · 먼 다리 · 가까운 다리 → 몸통(골반이 다리 윗부분을 덮음) → 목 · 머리 → 가까운 팔 순으로 그린다.
    legs_front: 가까운 다리를 몸통 앞에 (앉거나 다리를 들어 올린 자세)"""
    for joints in arms_far:
        sc.capsule(joints, ARM_W, start="round")
    for joints in legs_far:
        sc.capsule(joints, LEG_W, start="open")
    if extras_back:
        extras_back(sc)
    if not legs_front:
        for joints in legs_near:
            sc.capsule(joints, LEG_W, start="open")
    torso = sc.capsule(body.torso_joints, TORSO_W, start="open", end="round")
    if legs_front:
        for joints in legs_near:
            sc.capsule(joints, LEG_W, start="round")
    if extras_mid:
        extras_mid(sc)
    sc.capsule([body.top, body.neck_top], NECK_W, start="open", end="open", occlude=False)
    sc.head(body.head_c, HEAD_R, gap_at=head_gap)
    for joints in arms_near:
        sc.capsule(joints, ARM_W, start="round")
    return torso


# ---------------------------------------------------------------- 역운동학 · 보조 모양

def ik(a, target, l1, l2, bend=1):
    """a 에서 target 까지 두 뼈(l1, l2)로 닿게 하는 가운데 관절. bend = 1 / -1 (굽는 쪽)"""
    d = length(sub(target, a))
    d = max(abs(l1 - l2) + 0.01, min(l1 + l2 - 0.01, d))
    base = math.degrees(math.atan2(target[1] - a[1], target[0] - a[0]))
    cosv = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
    alpha = math.degrees(math.acos(max(-1, min(1, cosv))))
    return polar(a, base + bend * alpha, l1)


def arm_to(shoulder, wrist, bend=1, hand_deg=None, upper=UPPER_ARM, fore=FOREARM):
    e = ik(shoulder, wrist, upper, fore, bend)
    w = polar(e, math.degrees(math.atan2(wrist[1] - e[1], wrist[0] - e[0])), fore)
    deg = math.degrees(math.atan2(w[1] - e[1], w[0] - e[0])) if hand_deg is None else hand_deg
    return [shoulder, e, w, polar(w, deg, HAND)]


def leg_to(hip, ankle, bend=1, foot_deg=0, thigh=THIGH, shin=SHIN, foot=FOOT):
    k = ik(hip, ankle, thigh, shin, bend)
    a = polar(k, math.degrees(math.atan2(ankle[1] - k[1], ankle[0] - k[0])), shin)
    return [hip, k, a, polar(a, foot_deg, foot)]


def taper(points, w0, w1=0.0):
    """가운데 선을 따라 굵기가 w0 → w1 로 줄어드는 면 (머리 묶음 · 꼬리)"""
    c = resample(catmull(points), STEP)
    acc = cumlen(c); total = acc[-1]
    ns = normals(c)
    ws = [w0 + (w1 - w0) * (d / total) for d in acc]
    left = [add(p, mul(n, w)) for p, n, w in zip(c, ns, ws)]
    right = [sub(p, mul(n, w)) for p, n, w in zip(c, ns, ws)]
    return left + list(reversed(right))


def circle_pts(c, r):
    return arc_pts(c, r, 0, 360)


def wave_pts(x0, x1, y, amp, period, phase=0):
    n = max(8, int((x1 - x0) / STEP))
    return [(x0 + (x1 - x0) * k / n, y + amp * math.sin(2 * math.pi * ((x1 - x0) * k / n) / period + phase)) for k in range(n + 1)]
