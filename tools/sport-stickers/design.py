"""DAYCUT 종목 스티커: 운동 소품 · 장비 손그림 두들 (사람 · 인물 그림 없음). 한 가지 색 펜선, 색은 앱이 고른다.
그림은 140 x 140 단위로 그리고(위가 y = 0), 맨 아래 `normalized` 가 100 x 100 · 같은 여백 · 같은 선 두께로 맞춘다.
요소 = ("line", d, width, dash) 또는 ("fill", d)."""
import math

K = 0.5523
W = 5.0     # 기본 선 두께
D = 3.5     # 잔선(스트링 · 그물 · 심) 두께

def f(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def rot(deg, cx, cy):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return lambda x, y: (cx + (x-cx)*c - (y-cy)*s, cy + (x-cx)*s + (y-cy)*c)

def mirror(cx):
    return lambda x, y: (2*cx - x, y)

def scale(k, cx, cy, tx=None, ty=None):
    """(cx, cy) 기준 k 배 → (tx, ty) 로 옮김"""
    tx = cx if tx is None else tx; ty = cy if ty is None else ty
    return lambda x, y: (tx + (x-cx)*k, ty + (y-cy)*k)

def chain(*tfs):
    def g(x, y):
        for t in tfs:
            if t: x, y = t(x, y)
        return (x, y)
    return g

class P:
    def __init__(self, tf=None):
        self.cmds = []; self.tf = tf
    def t(self, x, y): return self.tf(x, y) if self.tf else (x, y)
    def M(self, x, y): self.cmds.append(("M", [self.t(x, y)])); return self
    def L(self, x, y): self.cmds.append(("L", [self.t(x, y)])); return self
    def Q(self, cx, cy, x, y): self.cmds.append(("Q", [self.t(cx, cy), self.t(x, y)])); return self
    def C(self, a, b, c, d, x, y): self.cmds.append(("C", [self.t(a, b), self.t(c, d), self.t(x, y)])); return self
    def Z(self): self.cmds.append(("Z", [])); return self
    def d(self):
        return " ".join(c + (" " + " ".join(f"{f(x)} {f(y)}" for x, y in pts) if pts else "") for c, pts in self.cmds)

def ellipse(cx, cy, rx, ry, tf=None):
    p = P(tf); kx, ky = rx*K, ry*K
    p.M(cx+rx, cy).C(cx+rx, cy+ky, cx+kx, cy+ry, cx, cy+ry).C(cx-kx, cy+ry, cx-rx, cy+ky, cx-rx, cy)
    p.C(cx-rx, cy-ky, cx-kx, cy-ry, cx, cy-ry).C(cx+kx, cy-ry, cx+rx, cy-ky, cx+rx, cy).Z()
    return p.d()

def circle(cx, cy, r, tf=None): return ellipse(cx, cy, r, r, tf)

def rrect(x, y, w, h, r, tf=None):
    p = P(tf); k = r*K
    p.M(x+r, y).L(x+w-r, y).C(x+w-r+k, y, x+w, y+r-k, x+w, y+r).L(x+w, y+h-r).C(x+w, y+h-r+k, x+w-r+k, y+h, x+w-r, y+h)
    p.L(x+r, y+h).C(x+r-k, y+h, x, y+h-r+k, x, y+h-r).L(x, y+r).C(x, y+r-k, x+r-k, y, x+r, y).Z()
    return p.d()

def poly(pts, closed=True, tf=None):
    p = P(tf); p.M(*pts[0])
    for q in pts[1:]: p.L(*q)
    if closed: p.Z()
    return p.d()

def seg(x1, y1, x2, y2, tf=None): return poly([(x1, y1), (x2, y2)], False, tf)

def arc(cx, cy, rx, ry, a0, a1, tf=None):
    """타원 호 (각도는 도, y 아래 방향 = 시계 방향)"""
    p = P(tf); n = max(1, int(math.ceil(abs(a1-a0)/90)))
    step = math.radians((a1-a0)/n); k = 4/3*math.tan(step/4)
    a = math.radians(a0)
    p.M(cx + rx*math.cos(a), cy + ry*math.sin(a))
    for _ in range(n):
        b = a + step
        p.C(cx + rx*(math.cos(a) - k*math.sin(a)), cy + ry*(math.sin(a) + k*math.cos(a)),
            cx + rx*(math.cos(b) + k*math.sin(b)), cy + ry*(math.sin(b) - k*math.cos(b)),
            cx + rx*math.cos(b), cy + ry*math.sin(b))
        a = b
    return p.d()

def wave(x0, x1, y, amp, period, tf=None):
    p = P(tf); p.M(x0, y); half = period/2; n = int(round((x1-x0)/half))
    for i in range(n):
        sign = -1 if i % 2 == 0 else 1
        p.Q(x0 + half*(i+0.5), y + sign*2*amp, x0 + half*(i+1), y)
    return p.d()

def regular(cx, cy, r, sides, start):
    return poly([(cx + r*math.cos(start + i*2*math.pi/sides), cy + r*math.sin(start + i*2*math.pi/sides)) for i in range(sides)])

def star(cx, cy, outer, inner, n=5, start=-90):
    a0 = math.radians(start)
    return poly([(cx + (outer if i % 2 == 0 else inner)*math.cos(a0 + i*math.pi/n),
                  cy + (outer if i % 2 == 0 else inner)*math.sin(a0 + i*math.pi/n)) for i in range(2*n)])

def sparkle(cx, cy, r):
    c = r*0.2
    return P().M(cx, cy-r).Q(cx+c, cy-c, cx+r, cy).Q(cx+c, cy+c, cx, cy+r).Q(cx-c, cy+c, cx-r, cy).Q(cx-c, cy-c, cx, cy-r).Z().d()

def L(d, w=W, dash=None): return ("line", d, w, dash)
def F(d): return ("fill", d)

def motion(x, ys, lengths):
    """왼쪽으로 뻗는 움직임 선"""
    return [L(seg(x - l, y, x, y)) for y, l in zip(ys, lengths)]

# ------------------------------------------------------------------ 부품

def racket_tennis(cx, cy, rx, ry, tf, handle=38, strings=True):
    els = []
    if strings:
        for k in range(-2, 3):
            x = cx + k*rx*0.36; h = (ry-3)*math.sqrt(max(0, 1-((x-cx)/(rx-2))**2))
            els.append(L(seg(x, cy-h, x, cy+h, tf), D))
        for k in range(-3, 4):
            y = cy + k*ry*0.27; w = (rx-3)*math.sqrt(max(0, 1-((y-cy)/(ry-2))**2))
            els.append(L(seg(cx-w, y, cx+w, y, tf), D))
    top = cy + ry
    els += [
        L(ellipse(cx, cy, rx, ry, tf)),
        L(P(tf).M(cx - rx*0.45, top - 4).Q(cx - 3, top + 6, cx - 3, top + 16).d()),
        L(P(tf).M(cx + rx*0.45, top - 4).Q(cx + 3, top + 6, cx + 3, top + 16).d()),
        L(rrect(cx - 6, top + 16, 12, handle, 4, tf)),
        L(seg(cx - 6, top + 16 + handle*0.45, cx + 6, top + 16 + handle*0.3, tf), D),
        L(seg(cx - 6, top + 16 + handle*0.7, cx + 6, top + 16 + handle*0.55, tf), D),
    ]
    return els

def tennis_ball(cx, cy, r):
    return [
        L(circle(cx, cy, r)),
        L(arc(cx - r*1.55, cy, r*0.95, r*0.95, -38, 38)),
        L(arc(cx + r*1.55, cy, r*0.95, r*0.95, 142, 218)),
    ]

def shuttle(tf):
    t = tf
    return [
        L(P(t).M(48, 30).L(92, 30).L(80, 84).L(60, 84).Z().d()),
        L(seg(60, 30, 65, 84, t), D), L(seg(70, 30, 70, 84, t), D), L(seg(80, 30, 75, 84, t), D),
        L(P(t).M(50, 46).Q(70, 50, 90, 46).d(), D),
        L(P(t).M(58, 84).L(82, 84).L(82, 92).L(58, 92).Z().d()),
        L(P(t).M(58, 92).C(58, 110, 82, 110, 82, 92).d()),
    ]

def paddle(tf):
    """탁구 라켓: 둥근 판 + 넓어지는 손잡이"""
    return [
        L(P(tf).M(60, 84).C(36, 80, 24, 60, 30, 40).C(36, 18, 62, 10, 80, 18).C(100, 26, 110, 50, 100, 68)
          .C(96, 76, 88, 82, 80, 84).d()),
        L(P(tf).M(60, 84).L(62, 96).L(60, 120).C(60, 126, 80, 126, 80, 120).L(78, 96).L(80, 84).d()),
        L(seg(61, 98, 79, 98, tf), D),
        L(arc(66, 48, 24, 24, 195, 250, tf), D),
    ]

def glove(tf):
    """매달린 복싱 글러브 (커프가 위)"""
    return [
        L(P(tf).M(48, 40).L(84, 40).L(86, 56).C(100, 62, 104, 82, 100, 100).C(96, 120, 78, 128, 62, 126)
          .C(44, 124, 34, 110, 36, 92).C(37, 78, 40, 66, 46, 58).Z().d()),
        L(P(tf).M(46, 72).C(34, 74, 30, 90, 40, 98).C(46, 102, 54, 98, 56, 90).d()),
        L(seg(48, 50, 85, 50, tf), D),
        L(P(tf).M(66, 66).C(70, 84, 72, 100, 68, 116).d(), D),
    ]

def dumbbell(x0, x1, y):
    return [
        L(seg(x0 + 26, y, x1 - 26, y)),
        L(rrect(x0, y - 18, 13, 36, 4)), L(rrect(x1 - 13, y - 18, 13, 36, 4)),
        L(rrect(x0 + 13, y - 12, 9, 24, 3)), L(rrect(x1 - 22, y - 12, 9, 24, 3)),
    ]

# ------------------------------------------------------------------ 테니스 · 라켓 스포츠

def tennis():
    return racket_tennis(52, 48, 26, 34, rot(-32, 52, 70), handle=34) + tennis_ball(108, 40, 17) + \
        [L(seg(84, 70, 94, 64), D), L(seg(88, 80, 100, 74), D)]

def tennis_racket():
    return racket_tennis(70, 44, 30, 38, rot(-28, 70, 70), handle=36) + [L(sparkle(116, 30, 9), D)]

def tennis_ball_only():
    return tennis_ball(78, 68, 38) + motion(30, [52, 68, 84], [16, 22, 14]) + [L(sparkle(118, 24, 8), D)]

def tennis_court():
    els = [L(seg(10, 116, 130, 116)), L(seg(20, 62, 20, 116)), L(seg(120, 62, 120, 116)), L(seg(20, 62, 120, 62))]
    for x in range(30, 120, 10): els.append(L(seg(x, 66, x, 98), D))
    for y in (74, 86, 98): els.append(L(seg(20, y, 120, y), D))
    els += [L(circle(104, 28, 9)), L(P().M(30, 52).Q(60, 6, 92, 26).d(), D, [0.1, 8])]
    return els

def badminton():
    t = rot(30, 92, 60)
    els = racket_tennis(92, 40, 20, 28, t, handle=30, strings=False)
    for k in (-1, 0, 1):
        x = 92 + k*8; h = 25*math.sqrt(max(0, 1-((x-92)/18)**2)); els.append(L(seg(x, 40-h, x, 40+h, t), D))
    for k in (-2, -1, 0, 1, 2):
        y = 40 + k*9; w = 17*math.sqrt(max(0, 1-((y-40)/26)**2)); els.append(L(seg(92-w, y, 92+w, y, t), D))
    return els + shuttle(chain(scale(0.7, 70, 64, 36, 80), rot(-28, 36, 80)))

def badminton_shuttle():
    return shuttle(rot(-24, 70, 70)) + [L(sparkle(116, 28, 8), D), L(seg(112, 60, 126, 54), D), L(seg(116, 72, 130, 68), D)]

def table_tennis():
    return paddle(chain(scale(0.9, 70, 70, 60, 74), rot(-28, 60, 74))) + [
        L(circle(112, 30, 9)),
        L(P().M(98, 22).Q(90, 16, 82, 16).d(), D), L(P().M(100, 36).Q(94, 38, 88, 44).d(), D),
        L(P().M(112, 44).Q(116, 64, 120, 80).d(), D, [0.1, 8]),
    ]

def table_tennis_crossed():
    left = chain(scale(0.78, 70, 122, 70, 128), rot(-34, 70, 128))
    right = chain(mirror(70), scale(0.78, 70, 122, 70, 128), rot(34, 70, 128))
    return paddle(left) + paddle(right) + [L(circle(70, 16, 7))]

# ------------------------------------------------------------------ 러닝 · 헬스

def running():
    upper = P().M(34, 98).L(34, 62).C(34, 52, 42, 46, 50, 48).L(62, 52).C(66, 60, 74, 64, 84, 66).L(104, 70) \
        .C(118, 73, 126, 80, 126, 90).L(126, 98).d()
    return [
        L(upper),
        L(P().M(30, 98).L(130, 98).C(132, 104, 128, 110, 122, 110).L(36, 110).C(30, 110, 28, 104, 30, 98).Z().d()),
        L(P().M(50, 48).C(52, 40, 60, 38, 64, 43).d()),
        L(P().M(56, 86).C(74, 84, 90, 80, 108, 78).d(), D),
        L(seg(64, 58, 70, 54), D), L(seg(70, 62, 76, 58), D), L(seg(76, 65, 82, 61), D),
    ] + motion(24, [62, 76, 90], [16, 12, 18])

def stopwatch():
    els = [L(circle(70, 80, 40)), L(rrect(62, 22, 16, 10, 3)), L(seg(70, 32, 70, 40)),
           L(seg(100, 44, 108, 36)), L(seg(104, 32, 112, 40))]
    for a in (0, 90, 180, 270):
        r = math.radians(a - 90); els.append(L(seg(70 + 30*math.cos(r), 80 + 30*math.sin(r), 70 + 34*math.cos(r), 80 + 34*math.sin(r)), D))
    els += [L(seg(70, 80, 86, 62)), F(circle(70, 80, 4.5)), L(arc(70, 80, 50, 50, 200, 240), D)]
    return els

def run_cap():
    return [
        L(P().M(22, 88).C(20, 52, 44, 34, 70, 34).C(96, 34, 110, 54, 112, 80).d()),
        L(P().M(22, 88).C(50, 80, 90, 78, 112, 80).C(122, 80, 132, 86, 132, 94).C(118, 98, 104, 96, 96, 90).d()),
        L(P().M(66, 36).C(56, 50, 52, 66, 54, 82).d(), D),
        L(P().M(76, 36).C(88, 50, 92, 64, 92, 80).d(), D),
        L(seg(64, 30, 76, 30)),
        L(ellipse(40, 64, 5, 3.4), D),
    ]

def finish_flag():
    """피니시 깃발: 채움 없이 격자 선으로만 그린 체크 무늬 + 점선 코스"""
    els = [L(seg(28, 18, 28, 126)), L(rrect(28, 22, 80, 54, 3))]
    for x in (48, 68, 88): els.append(L(seg(x, 22, x, 76), D))
    for y in (40, 58): els.append(L(seg(28, y, 108, y), D))
    els += [L(P().M(44, 124).Q(90, 104, 132, 112).d(), D, [0.1, 9])]
    return els

def barbell():
    return [
        L(seg(8, 70, 132, 70)),
        L(rrect(22, 34, 14, 72, 4)), L(rrect(104, 34, 14, 72, 4)),
        L(rrect(38, 46, 10, 48, 3)), L(rrect(92, 46, 10, 48, 3)),
        L(seg(54, 64, 54, 76)), L(seg(86, 64, 86, 76)),
        L(sparkle(70, 26, 8), D),
    ]

def dumbbells():
    return dumbbell(10, 100, 44) + dumbbell(40, 130, 100) + [L(sparkle(122, 34, 8), D)]

def kettlebell():
    return [
        L(P().M(48, 66).C(38, 74, 30, 86, 32, 98).C(34, 116, 50, 124, 70, 124).C(90, 124, 106, 116, 108, 98)
          .C(110, 86, 102, 74, 92, 66).d()),
        L(P().M(48, 66).C(40, 28, 100, 28, 92, 66).d()),
        L(P().M(58, 64).C(54, 42, 86, 42, 82, 64).d()),
        L(seg(48, 66, 92, 66)),
        L(arc(70, 96, 26, 22, 200, 240), D),
        L(sparkle(114, 30, 9), D),
    ]

def shaker():
    return [
        L(P().M(44, 46).L(96, 46).L(90, 124).C(89, 128, 86, 130, 82, 130).L(58, 130).C(54, 130, 51, 128, 50, 124).Z().d()),
        L(rrect(40, 30, 60, 16, 4)),
        L(P().M(52, 30).L(56, 16).L(70, 16).L(72, 30).d()),
        L(arc(86, 22, 7, 7, 180, 450), D),
        L(wave(52, 88, 80, 2.4, 12), D),
        L(seg(84, 96, 90, 96), D), L(seg(84, 108, 89, 108), D),
    ]

def duffel():
    return [
        L(rrect(14, 58, 112, 56, 22)),
        L(P().M(46, 58).C(46, 24, 94, 24, 94, 58).d()),
        L(rrect(40, 54, 12, 10, 3), D), L(rrect(88, 54, 12, 10, 3), D),
        L(P().M(26, 74).Q(70, 68, 114, 74).d(), D),
        L(rrect(94, 72, 6, 12, 2), D),
        L(ellipse(28, 88, 8, 14), D), L(ellipse(112, 88, 8, 14), D),
    ]

def jump_rope():
    """손잡이 두 개(위) + 아래로 늘어진 줄 + 바닥을 치는 움직임"""
    return [
        L(rrect(18, 14, 14, 38, 6, rot(-30, 25, 33))),
        L(rrect(108, 14, 14, 38, 6, rot(30, 115, 33))),
        L(P().M(35, 49).C(40, 110, 54, 126, 70, 126).C(86, 126, 100, 110, 105, 49).d()),
        L(seg(44, 134, 56, 134), D), L(seg(84, 134, 96, 134), D),
        L(arc(70, 72, 52, 52, 140, 170), D), L(arc(70, 72, 52, 52, 10, 40), D),
    ]

# ------------------------------------------------------------------ 필라테스 · 요가

def pilates_ring():
    return [
        L(circle(70, 70, 44)), L(circle(70, 70, 35), D),
        L(rrect(14, 56, 16, 28, 6)), L(rrect(110, 56, 16, 28, 6)),
    ]

def yoga_mat():
    return [
        L(circle(100, 76, 28)),
        L(P().M(100, 76).C(100, 70, 110, 70, 110, 76).C(110, 86, 92, 88, 90, 76).C(88, 62, 116, 60, 118, 76).d(), D),
        L(seg(100, 48, 14, 48)), L(seg(14, 48, 14, 104)), L(seg(14, 104, 100, 104)),
        L(seg(66, 48, 66, 104), D, [0.1, 9]),
    ]

def gym_ball():
    return [
        L(circle(70, 64, 48)),
        L(P().M(30, 40).C(56, 56, 84, 56, 110, 40).d(), D),
        L(P().M(24, 74).C(54, 92, 86, 92, 116, 74).d(), D),
        L(arc(70, 64, 38, 38, 200, 245), D),
        L(seg(34, 126, 106, 126)),
    ]

def lotus():
    return [
        L(P().M(70, 104).C(54, 88, 56, 58, 70, 38).C(84, 58, 86, 88, 70, 104).d()),
        L(P().M(66, 104).C(44, 100, 34, 80, 36, 58).C(52, 66, 62, 82, 66, 104).d()),
        L(P().M(74, 104).C(96, 100, 106, 80, 104, 58).C(88, 66, 78, 82, 74, 104).d()),
        L(P().M(62, 106).C(40, 108, 20, 96, 12, 82).C(32, 80, 50, 92, 62, 106).d()),
        L(P().M(78, 106).C(100, 108, 120, 96, 128, 82).C(108, 80, 90, 92, 78, 106).d()),
        L(wave(30, 110, 120, 2, 20), D),
        L(sparkle(30, 30, 7), D), L(sparkle(112, 24, 9), D),
    ]

def breath():
    return [
        L(wave(14, 126, 48, 6, 40)),
        L(wave(28, 112, 74, 6, 42)),
        L(wave(14, 126, 100, 6, 40)),
        F(circle(14, 48, 4)), F(circle(126, 100, 4)),
        L(circle(110, 24, 7), D),
    ]

# ------------------------------------------------------------------ 수영 · 아웃도어

def goggles():
    return [
        L(ellipse(44, 64, 22, 17)), L(ellipse(96, 64, 22, 17)),
        L(P().M(64, 60).C(67, 52, 73, 52, 76, 60).d()),
        L(P().M(22, 62).C(14, 62, 10, 70, 8, 80).d()), L(P().M(118, 62).C(126, 62, 130, 70, 132, 80).d()),
        L(arc(44, 64, 13, 9, 200, 260), D), L(arc(96, 64, 13, 9, 200, 260), D),
        L(wave(20, 120, 108, 3, 25), D),
    ]

def snorkel():
    return [
        L(P().M(18, 66).C(18, 50, 30, 44, 46, 44).L(82, 44).C(98, 44, 106, 52, 106, 66).C(106, 82, 96, 92, 82, 92)
          .C(74, 92, 70, 84, 62, 84).C(54, 84, 50, 92, 42, 92).C(28, 92, 18, 82, 18, 66).Z().d()),
        L(seg(62, 48, 62, 78), D),
        L(P().M(116, 112).L(116, 24).C(116, 16, 124, 14, 128, 20).d()),
        L(P().M(116, 112).C(116, 122, 104, 124, 98, 116).d()),
        L(circle(30, 116, 5), D), L(circle(44, 124, 3.5), D), L(circle(22, 28, 4), D),
    ]

def waves():
    return [L(wave(10, 130, 62, 6, 30)), L(wave(10, 130, 92, 6, 30)),
            L(circle(40, 30, 5), D), L(circle(56, 20, 3.5), D), L(circle(100, 122, 4), D)]

def hiking():
    return [
        L(poly([(8, 120), (52, 46), (70, 72), (90, 40), (132, 120)])),
        L(poly([(40, 66), (48, 72), (56, 64), (62, 70)], False), D),
        L(poly([(80, 56), (88, 62), (96, 54), (102, 60)], False), D),
        L(seg(90, 40, 90, 12)),
        L(poly([(90, 12), (112, 18), (90, 26)])),
        L(P().M(30, 120).Q(50, 104, 70, 112).d(), D, [0.1, 8]),
    ]

def road_bike():
    return [
        L(circle(30, 92, 24)), L(circle(110, 92, 24)),
        L(poly([(30, 92), (64, 92), (54, 58), (30, 92)], False)),
        L(poly([(54, 58), (96, 58), (64, 92)], False)),
        L(seg(96, 58, 110, 92)),
        L(seg(54, 58, 50, 46)), L(seg(42, 44, 58, 44)),
        L(P().M(96, 58).L(98, 48).L(110, 48).C(119, 48, 119, 60, 110, 60).d()),
        L(circle(64, 92, 6), D),
    ]

def helmet():
    return [
        L(P().M(20, 90).C(20, 52, 50, 32, 82, 34).C(106, 36, 124, 54, 130, 82).C(122, 88, 108, 90, 96, 90).Z().d()),
        L(P().M(48, 52).C(56, 44, 66, 42, 74, 44).d(), D),
        L(P().M(80, 46).C(90, 46, 100, 50, 106, 58).d(), D),
        L(P().M(36, 70).C(48, 62, 60, 60, 72, 62).d(), D),
        L(seg(20, 90, 96, 90)),
        L(P().M(44, 90).L(56, 118).L(78, 90).d(), D),
        L(rrect(52, 114, 10, 8, 2), D),
    ]

# ------------------------------------------------------------------ 구기 · 기타

def soccer():
    cx, cy = 80, 70
    els = [L(circle(cx, cy, 46))] + motion(26, [50, 70, 90], [14, 20, 14])
    els.append(F(regular(cx, cy, 13, 5, -math.pi/2)))
    for i in range(5):
        a = -math.pi/2 + i*2*math.pi/5
        els.append(L(seg(cx + 13*math.cos(a), cy + 13*math.sin(a), cx + 28*math.cos(a), cy + 28*math.sin(a)), D))
        b = a + math.pi/5
        els.append(F(regular(cx + 36*math.cos(b), cy + 36*math.sin(b), 8, 5, b)))
        els.append(L(seg(cx + 28*math.cos(a), cy + 28*math.sin(a), cx + 29*math.cos(b), cy + 29*math.sin(b)), D))
        els.append(L(seg(cx + 28*math.cos(a), cy + 28*math.sin(a), cx + 29*math.cos(a - math.pi/5), cy + 29*math.sin(a - math.pi/5)), D))
    return els

def whistle():
    return [
        L(P().M(30, 66).L(30, 52).L(84, 52).C(104, 52, 116, 66, 116, 84).C(116, 104, 100, 118, 82, 118)
          .C(62, 118, 48, 104, 48, 86).L(48, 66).Z().d()),
        L(rrect(64, 60, 14, 8, 3), D),
        L(circle(98, 40, 9)),
        L(P().M(98, 31).C(96, 14, 114, 8, 128, 16).d(), D),
        L(seg(16, 42, 8, 34), D), L(seg(16, 58, 6, 58), D), L(seg(16, 74, 8, 82), D),
    ]

def boxing():
    """끈으로 묶어 매단 글러브 한 쌍"""
    left = chain(scale(0.72, 66, 40, 38, 52), rot(8, 38, 52))
    right = chain(mirror(70), scale(0.72, 66, 40, 38, 52), lambda x, y: (x + 64, y), rot(-8, 102, 52))
    return glove(left) + glove(right) + [
        L(P().M(40, 52).C(44, 30, 60, 18, 70, 14).C(80, 18, 96, 30, 100, 52).d(), D),
        F(circle(70, 13, 4)),
    ]

def heavy_bag():
    return [
        L(rrect(42, 40, 56, 86, 16)),
        L(seg(42, 56, 98, 56), D), L(seg(42, 110, 98, 110), D),
        L(seg(50, 40, 70, 14)), L(seg(90, 40, 70, 14)), L(circle(70, 10, 4.5)),
        L(seg(110, 68, 124, 62), D), L(seg(112, 82, 128, 82), D), L(seg(110, 96, 124, 102), D),
    ]

def move():
    bolt = [(82, 12), (42, 76), (66, 76), (56, 128), (100, 58), (76, 58), (94, 12)]
    return [L(poly(bolt)), L(sparkle(36, 32, 12), D), L(sparkle(112, 100, 9), D), L(seg(108, 26, 120, 18), D)]

def basketball():
    cx, cy, r = 76, 70, 46
    return [
        L(circle(cx, cy, r)),
        L(seg(cx, cy - r, cx, cy + r), D), L(seg(cx - r, cy, cx + r, cy), D),
        L(arc(cx - r*1.1, cy, r*0.7, r*0.95, -62, 62), D),
        L(arc(cx + r*1.1, cy, r*0.7, r*0.95, 118, 242), D),
    ] + motion(22, [48, 92], [12, 12])

def hoop():
    els = [L(rrect(22, 10, 96, 60, 6)), L(rrect(50, 32, 40, 26, 3), D),
           L(ellipse(70, 72, 26, 6))]
    for k in range(5):
        x0 = 46 + k*12; x1 = 54 + k*8
        els.append(L(seg(x0, 74, x1, 122), D))
    els += [L(seg(48, 90, 92, 90), D), L(seg(52, 106, 88, 106), D), L(seg(56, 122, 84, 122), D)]
    return els

def baseball():
    t = rot(40, 64, 70)
    bat = P(t).M(66.5, 124).L(66, 80).C(64, 64, 58, 50, 58, 30).C(58, 12, 80, 12, 80, 30).C(80, 50, 74, 64, 72, 80).L(71.5, 124).d()
    return [
        L(bat), L(ellipse(69, 127, 8, 3.5, t)),
        L(seg(66.5, 108, 71.5, 106, t), D), L(seg(66.5, 116, 71.5, 114, t), D),
        L(circle(104, 100, 20)),
        L(arc(104 - 30, 100, 18, 18, -34, 34), D), L(arc(104 + 30, 100, 18, 18, 146, 214), D),
    ]

def golf_club():
    return [
        L(seg(38, 12, 86, 104)),
        L(P().M(86, 104).L(116, 112).C(122, 114, 122, 122, 116, 124).L(86, 124).C(80, 124, 80, 114, 86, 104).Z().d()),
        L(seg(36, 22, 46, 18), D), L(seg(40, 30, 50, 26), D),
        L(circle(40, 102, 10)),
        L(P().M(30, 112).L(50, 112).L(44, 118).L(44, 128).L(36, 128).L(36, 118).Z().d()),
        L(seg(10, 128, 130, 128)),
    ]

def golf_flag():
    return [
        L(seg(64, 14, 64, 104)),
        L(poly([(64, 14), (108, 28), (64, 42)])),
        L(ellipse(64, 108, 14, 5)),
        L(P().M(8, 122).C(40, 104, 100, 104, 132, 122).d()),
        L(circle(104, 100, 6)),
    ]

def bottle():
    return [
        L(P().M(46, 50).L(94, 50).L(94, 70).C(88, 78, 88, 90, 94, 98).L(94 , 124).C(94, 128, 90, 132, 86, 132).L(54, 132)
          .C(50, 132, 46, 128, 46, 124).L(46, 98).C(52, 90, 52, 78, 46, 70).Z().d()),
        L(rrect(50, 32, 40, 18, 4)),
        L(rrect(62, 16, 14, 16, 4)),
        L(arc(88, 32, 10, 10, -90, 90), D),
        L(wave(52, 88, 110, 2.4, 12), D),
        L(P().M(118, 64).C(114, 72, 112, 76, 118, 80).C(124, 76, 122, 72, 118, 64).Z().d(), D),
    ]

def heartbeat():
    heart = P().M(70, 122).C(30, 94, 12, 70, 16, 46).C(20, 22, 54, 16, 70, 40).C(86, 16, 120, 22, 124, 46) \
        .C(128, 70, 110, 94, 70, 122).Z().d()
    return [L(heart), L(poly([(8, 72), (40, 72), (50, 54), (62, 94), (74, 44), (84, 82), (92, 72), (132, 72)], False)),
            L(arc(40, 46, 12, 12, 190, 250), D)]

def trophy():
    return [
        L(P().M(40, 22).L(100, 22).L(100, 46).C(100, 70, 86, 84, 70, 84).C(54, 84, 40, 70, 40, 46).Z().d()),
        L(P().M(40, 30).C(18, 30, 18, 62, 46, 66).d()),
        L(P().M(100, 30).C(122, 30, 122, 62, 94, 66).d()),
        L(seg(70, 84, 70, 102)),
        L(rrect(50, 102, 40, 12, 3)), L(rrect(42, 114, 56, 12, 3)),
        L(star(70, 50, 12, 5.4), D),
    ]

def medal():
    return [
        L(poly([(42, 10), (62, 10), (78, 66), (62, 70)])),
        L(poly([(98, 10), (78, 10), (62, 66), (78, 70)])),
        L(circle(70, 96, 30)), L(circle(70, 96, 21), D),
        L(star(70, 96, 11, 5), D),
    ]

# 순서 = 편집기 종목 탭 순서. (Swift case 이름, 그리는 함수)
# ------------------------------------------------------------------ 새 종목 (발레 · 피클볼 · 걷기 · 홈트 · 클라이밍 · 크로스핏 · 하이록스)

def ballet():
    """토슈즈 한 짝 + 위로 감기는 리본"""
    return [
        L(P().M(38, 70).C(36, 56, 50, 50, 60, 56).L(102, 92).C(114, 102, 110, 118, 96, 118)
          .C(84, 118, 72, 112, 62, 104).L(44, 88).C(38, 82, 37, 76, 38, 70).Z().d()),
        L(P().M(42, 72).C(48, 62, 58, 62, 64, 68).d(), D),
        L(P().M(90, 100).C(97, 98, 103, 102, 104, 108).d(), D),
        L(P().M(50, 60).C(40, 44, 58, 34, 46, 14).d(), D),
        L(P().M(60, 58).C(72, 42, 56, 30, 70, 10).d(), D),
        L(sparkle(112, 36, 10), D),
    ]

def pickleball():
    """구멍 난 피클볼 패들 + 공"""
    t = rot(-28, 58, 64)
    els = [
        L(rrect(30, 14, 56, 64, 20, t)),
        L(rrect(50, 78, 16, 36, 5, t)),
        L(seg(50, 90, 66, 90, t), D), L(seg(50, 100, 66, 100, t), D),
        L(circle(106, 98, 20)),
    ]
    for dx, dy in ((-8, -8), (6, -10), (-10, 6), (4, 4), (12, 12)):
        els.append(L(circle(106 + dx, 98 + dy, 2.6), D))
    return els

def walking():
    """두 발자국 + 점선 길"""
    def sole(cx, cy, deg):
        """운동화 밑창 한 짝 (앞꿈치 넓게 · 허리 잘록 · 뒤꿈치 둥글게) + 홈 두 줄"""
        t = chain(lambda x, y: (cx + x, cy + y), rot(deg, cx, cy))
        outline = P(t).M(0, -30).C(11, -30, 16, -21, 15, -10).C(14, 0, 9, 5, 9, 13).C(9, 19, 12, 23, 11, 29) \
            .C(10, 37, 5, 41, 0, 41).C(-6, 41, -11, 36, -10, 29).C(-9, 23, -7, 19, -7, 13).C(-7, 5, -15, -1, -14, -11) \
            .C(-13, -22, -8, -30, 0, -30).Z().d()
        return [L(outline), L(seg(-9, -12, 10, -14, t), D), L(seg(-6, 26, 8, 26, t), D)]
    return sole(44, 76, -16) + sole(96, 38, 14) + [
        L(P().M(16, 132).Q(60, 120, 76, 96).Q(92, 76, 128, 88).d(), D, [0.1, 9]),
    ]

def home_workout():
    """집 + 안에 덤벨"""
    return [
        L(poly([(12, 66), (70, 16), (128, 66)], False)),
        L(poly([(26, 56), (26, 124), (114, 124), (114, 56)], False)),
        L(poly([(94, 38), (94, 20), (106, 20), (106, 48)], False)),
        L(seg(52, 100, 88, 100)),
        L(rrect(36, 84, 10, 32, 3)), L(rrect(94, 84, 10, 32, 3)),
        L(rrect(46, 90, 7, 20, 2), D), L(rrect(87, 90, 7, 20, 2), D),
    ]

def climbing():
    """카라비너 + 로프 + 홀드"""
    return [
        L(P().M(58, 18).L(84, 18).C(102, 18, 110, 32, 108, 48).L(100, 108).C(98, 122, 86, 128, 74, 126)
          .L(62, 124).C(48, 122, 40, 110, 42, 96).L(46, 38).C(46, 26, 50, 18, 58, 18).Z().d()),
        L(seg(58, 36, 62, 96), D),
        L(circle(58, 32, 3.5), D), L(circle(62, 100, 3.5), D),
        L(P().M(104, 76).C(124, 84, 116, 104, 132, 118).d()),
        L(P().M(12, 44).C(10, 34, 22, 28, 28, 36).C(34, 44, 22, 54, 12, 44).Z().d(), D),
        L(P().M(14, 116).C(12, 104, 28, 100, 32, 110).C(34, 120, 20, 126, 14, 116).Z().d(), D),
    ]

def crossfit():
    """점프 박스 + 점프 궤적"""
    return [
        L(rrect(22, 70, 72, 54, 4)),
        L(poly([(22, 70), (46, 50), (118, 50), (94, 70)])),
        L(poly([(94, 70), (118, 50), (118, 104), (94, 124)], False)),
        L(seg(36, 88, 80, 88), D), L(seg(36, 104, 80, 104), D),
        L(P().M(12, 60).Q(30, 6, 64, 36).d(), D, [0.1, 9]),
        L(sparkle(110, 22, 9), D),
    ]

def hyrox():
    """썰매 밀기: 원판을 얹은 썰매 + 미는 손잡이 + 움직임 선"""
    return [
        L(P().M(34, 112).L(110, 112).C(120, 112, 126, 106, 126, 98).d()),
        L(rrect(40, 92, 64, 20, 4)),
        L(circle(66, 74, 18)), L(circle(66, 74, 6), D),
        L(seg(96, 92, 116, 26)), L(seg(84, 92, 102, 30), D),
        L(seg(108, 24, 124, 28)),
    ] + motion(28, [80, 96, 108], [16, 22, 12])

# ---------------------------------------------------------------- 소품 보강 (헬스 · 피트니스 공통)

def hex_dumbbell():
    """육각 덤벨 한 개 (비스듬히)"""
    t = rot(-24, 70, 70)
    return [
        L(poly([t(x, y) for x, y in [(18, 52), (40, 52), (46, 70), (40, 88), (18, 88), (12, 70)]])),
        L(poly([t(x, y) for x, y in [(100, 52), (122, 52), (128, 70), (122, 88), (100, 88), (94, 70)]])),
        L(poly([t(46, 64), t(94, 64)], False)), L(poly([t(46, 76), t(94, 76)], False)),
        L(poly([t(62, 64), t(62, 76)], False), D), L(poly([t(70, 64), t(70, 76)], False), D), L(poly([t(78, 64), t(78, 76)], False), D),
        L(poly([t(29, 58), t(29, 82)], False), D), L(poly([t(111, 58), t(111, 82)], False), D),
    ]

def protein_tub():
    """프로틴 통: 뚜껑 + 통 + 라벨 띠 + 번개 표시"""
    return [
        L(rrect(32, 22, 76, 20, 6)),
        L(P().M(36, 42).L(36, 118).C(36, 126, 42, 130, 50, 130).L(90, 130).C(98, 130, 104, 126, 104, 118).L(104, 42).d()),
        L(seg(36, 64, 104, 64)), L(seg(36, 104, 104, 104)),
        L(poly([(74, 70), (62, 86), (72, 86), (66, 99), (80, 81), (70, 81), (76, 70)])),
        L(seg(44, 32, 52, 32), D),
    ]

def string_bag():
    """스트링백: 주머니 + 양쪽 끈"""
    return [
        L(P().M(30, 40).L(110, 40).L(106, 118).C(105, 126, 100, 130, 92, 130).L(48, 130).C(40, 130, 35, 126, 34, 118).Z().d()),
        L(P().M(30, 40).Q(70, 50, 110, 40).d(), D),
        L(P().M(42, 44).L(24, 10).Q(70, 2, 116, 10).L(98, 44).d()),
        L(P().M(24, 10).L(18, 126).L(36, 126).d()), L(P().M(116, 10).L(122, 126).L(104, 126).d()),
        L(seg(56, 74, 84, 74), D),
    ]

def tank_top():
    """스포츠 민소매 탑"""
    return [
        L(P().M(46, 14).C(48, 34, 92, 34, 94, 14).L(106, 18).C(102, 38, 104, 52, 116, 62).L(114, 128).L(26, 128)
          .L(24, 62).C(36, 52, 38, 38, 34, 18).Z().d()),
        L(P().M(34, 112).Q(70, 118, 106, 112).d(), D),
    ]

def shorts():
    """운동 쇼츠: 허리 밴드 + 끈 + 트임"""
    return [
        L(P().M(24, 34).L(116, 34).L(126, 116).L(80, 122).L(72, 72).L(68, 72).L(60, 122).L(14, 116).Z().d()),
        L(seg(24, 48, 116, 48), D),
        L(P().M(66, 48).Q(60, 64, 56, 66).d(), D), L(P().M(74, 48).Q(80, 64, 84, 66).d(), D),
        L(P().M(16, 100).Q(24, 96, 28, 104).d(), D), L(P().M(124, 100).Q(116, 96, 112, 104).d(), D),
    ]

def training_glove():
    """손가락이 짧은 트레이닝 장갑 + 손목 스트랩"""
    return [
        L(P().M(42, 66).L(42, 40).C(42, 34, 52, 34, 52, 40).L(52, 60).d()),
        L(P().M(52, 58).L(52, 30).C(52, 24, 63, 24, 63, 30).L(63, 58).d()),
        L(P().M(63, 58).L(63, 32).C(63, 26, 74, 26, 74, 32).L(74, 60).d()),
        L(P().M(74, 60).L(74, 40).C(74, 34, 84, 34, 84, 40).L(84, 76).d()),
        L(P().M(42, 66).L(42, 102).L(86, 102).L(88, 82).L(104, 64).C(108, 58, 100, 52, 94, 56).L(84, 66).d()),
        L(rrect(40, 102, 50, 24, 6)),
        L(seg(52, 102, 52, 126), D),
        L(arc(64, 82, 8, 6, 200, 340), D),
    ]

def smartwatch():
    """스마트워치: 줄 + 둥근 화면 + 심박 선"""
    return [
        L(rrect(38, 38, 64, 64, 16)),
        L(P().M(50, 38).L(54, 8).L(86, 8).L(90, 38).d()), L(P().M(50, 102).L(54, 132).L(86, 132).L(90, 102).d()),
        L(poly([(46, 72), (58, 72), (63, 60), (70, 86), (76, 66), (80, 72), (94, 72)], False)),
        L(seg(102, 60, 108, 60)),
    ]

def headphones():
    """헤드폰: 머리띠 + 귀 덮개"""
    return [
        L(P().M(28, 86).L(28, 70).C(28, 22, 112, 22, 112, 70).L(112, 86).d()),
        L(P().M(38, 80).L(38, 70).C(38, 36, 102, 36, 102, 70).L(102, 80).d(), D),
        L(rrect(18, 78, 26, 44, 10)), L(rrect(96, 78, 26, 44, 10)),
        L(seg(31, 88, 31, 112), D), L(seg(109, 88, 109, 112), D),
    ]

def body_scale():
    """체중계: 둥근 사각 판 + 눈금 창"""
    return [
        L(rrect(18, 24, 104, 104, 22)),
        L(rrect(44, 40, 52, 24, 8)),
        L(seg(70, 60, 78, 46)),
        L(seg(52, 50, 54, 52), D), L(seg(88, 50, 86, 52), D),
        L(rrect(34, 82, 26, 32, 10), D), L(rrect(80, 82, 26, 32, 10), D),
    ]

def tape_measure():
    """줄자: 둥근 몸통 + 당겨 나온 눈금 줄"""
    els = [
        L(circle(48, 70, 34)), L(circle(48, 70, 10)),
        L(P().M(48, 104).L(128, 104).L(128, 90).L(70, 90).d()),
        L(seg(128, 96, 134, 96)),
    ]
    for k, x in enumerate(range(80, 128, 8)):
        els.append(L(seg(x, 104, x, 104 - (8 if k % 2 == 0 else 5)), D))
    return els

def step_box():
    """에어로빅 스텝박스: 윗판 + 받침"""
    return [
        L(poly([(20, 62), (40, 42), (120, 42), (130, 52), (110, 72), (30, 72)])),
        L(poly([(30, 72), (30, 84), (110, 84), (110, 72)], False)),
        L(poly([(110, 84), (130, 64), (130, 52)], False)),
        L(rrect(36, 84, 18, 18, 3)), L(rrect(86, 84, 18, 18, 3)),
        L(seg(50, 56, 108, 56), D),
        L(sparkle(30, 22, 8), D),
    ]

def checklist():
    """운동 체크리스트 클립보드: 판 + 집게 + 세 줄 체크"""
    els = [
        L(rrect(28, 18, 84, 112, 8)),
        L(rrect(52, 10, 36, 16, 5)),
    ]
    for k, y in enumerate((50, 76, 102)):
        els.append(L(rrect(40, y - 8, 14, 14, 3), D))
        if k < 2:
            els.append(L(poly([(43, y - 1), (47, y + 3), (56, y - 9)], False)))
        els.append(L(seg(62, y, 98, y), D))
    return els

# ---------------------------------------------------------------- 소품 보강 (라켓 · 구기)

def golf_tee():
    """골프 티 + 위에 얹힌 딤플 공"""
    els = [
        L(circle(70, 48, 30)),
        L(P().M(48, 82).L(92, 82).L(76, 92).L(74, 130).L(66, 130).L(64, 92).Z().d()),
        L(seg(20, 130, 120, 130)),
    ]
    for dx, dy in ((-12, -10), (2, -16), (14, -6), (-4, 2), (10, 10), (-16, 8)):
        els.append(L(circle(70 + dx, 48 + dy, 2.2), D))
    return els

def basketball_court():
    """농구 코트 (위에서 본 모습)"""
    return [
        L(rrect(10, 26, 120, 88, 6)),
        L(seg(70, 26, 70, 114)), L(circle(70, 70, 14)),
        L(poly([(10, 52), (36, 52), (36, 88), (10, 88)], False)), L(poly([(130, 52), (104, 52), (104, 88), (130, 88)], False)),
        L(arc(36, 70, 10, 10, -90, 90), D), L(arc(104, 70, 10, 10, 90, 270), D),
        L(arc(10, 70, 40, 40, -64, 64), D), L(arc(130, 70, 40, 40, 116, 244), D),
    ]

def volleyball():
    """배구공: 세 방향으로 감기는 패널 선"""
    return [
        L(circle(70, 70, 50)),
        L(P().M(70, 70).C(70, 46, 86, 28, 104, 22).d()),
        L(P().M(70, 70).C(48, 82, 34, 102, 36, 118).d()),
        L(P().M(70, 70).C(92, 82, 114, 82, 120, 72).d()),
        L(P().M(52, 24).C(62, 40, 64, 56, 62, 66).d(), D),
        L(P().M(22, 84).C(36, 74, 52, 72, 60, 76).d(), D),
        L(P().M(110, 102).C(98, 96, 86, 88, 80, 78).d(), D),
    ]

# ---------------------------------------------------------------- 소품 보강 (개별 종목)

def bosu():
    """보수볼: 반구 + 받침판"""
    return [
        L(P().M(14, 98).C(14, 44, 126, 44, 126, 98).d()),
        L(rrect(8, 98, 124, 14, 6)),
        L(P().M(34, 74).Q(70, 64, 106, 74).d(), D),
        L(seg(28, 112, 24, 122), D), L(seg(112, 112, 116, 122), D),
    ]

def chalk_bag():
    """초크백: 원통 주머니 + 졸라맨 입구 + 초크 가루 점"""
    els = [
        L(P().M(40, 46).L(40, 116).C(40, 126, 48, 130, 58, 130).L(82, 130).C(92, 130, 100, 126, 100, 116).L(100, 46).d()),
        L(ellipse(70, 46, 30, 8)),
        L(seg(36, 64, 104, 64), D),
        L(P().M(100, 92).L(112, 92).L(112, 108).L(100, 108).d(), D),
        L(P().M(58, 40).Q(54, 22, 66, 16).d(), D),
    ]
    for x, y in ((80, 22), (90, 30), (96, 16), (74, 10)):
        els.append(L(circle(x, y, 2.4), D))
    return els

def climbing_holds():
    """암벽 홀드 세 개 + 볼트 구멍"""
    return [
        L(P().M(18, 46).C(16, 26, 40, 16, 56, 24).C(70, 30, 66, 52, 50, 58).C(36, 64, 20, 60, 18, 46).Z().d()),
        L(circle(40, 40, 3.5), D),
        L(P().M(76, 70).C(80, 54, 108, 52, 120, 64).C(130, 76, 116, 92, 100, 92).C(84, 92, 72, 84, 76, 70).Z().d()),
        L(circle(100, 74, 3.5), D),
        L(P().M(28, 106).C(34, 92, 56, 94, 60, 108).C(62, 120, 46, 128, 36, 124).C(26, 120, 24, 112, 28, 106).Z().d()),
        L(circle(44, 110, 3.5), D),
    ]

def indoor_bike():
    """실내 사이클: 큰 플라이휠 + 프레임 + 안장 + 핸들 + 받침"""
    return [
        L(circle(98, 86, 26)), L(circle(98, 86, 6), D),
        L(poly([(48, 120), (60, 46)], False)),
        L(poly([(56, 70), (98, 86)], False)),
        L(poly([(98, 86), (90, 40)], False)),
        L(P().M(80, 34).L(98, 34).Q(106, 34, 106, 42).d()),
        L(P().M(48, 44).L(70, 44).d()), L(seg(42, 40, 50, 46)),
        L(seg(24, 122, 72, 122)), L(seg(80, 122, 124, 122)),
        L(seg(64, 92, 72, 98), D),
    ]

def first_ribbon():
    """1등 리본: 꽃 모양 테두리 + 안쪽 원 + 숫자 1 선 + 꼬리 두 개"""
    rosette = P()
    n = 12
    for k in range(n + 1):
        a = 2 * math.pi * k / n
        x, y = 70 + 38 * math.cos(a), 54 + 38 * math.sin(a)
        if k == 0:
            rosette.M(x, y)
        else:
            am = 2 * math.pi * (k - 0.5) / n
            rosette.Q(70 + 46 * math.cos(am), 54 + 46 * math.sin(am), x, y)
    return [
        L(P().M(52, 86).L(38, 132).L(52, 124).L(62, 136).L(70, 92).d()),
        L(P().M(88, 86).L(102, 132).L(88, 124).L(78, 136).L(70, 92).d()),
        L(rosette.d()),
        L(circle(70, 54, 26), D),
        L(poly([(62, 46), (72, 38), (72, 70)], False)), L(seg(64, 70, 80, 70)),
    ]

def megaphone():
    """확성기: 나팔 + 손잡이 + 소리 호"""
    return [
        L(poly([(22, 58), (76, 32), (76, 108), (22, 82)])),
        L(rrect(12, 56, 12, 28, 4)),
        L(P().M(44, 92).L(46, 118).L(58, 118).L(56, 98).d()),
        L(arc(80, 70, 16, 22, -50, 50)), L(arc(80, 70, 30, 38, -45, 45), D), L(arc(80, 70, 44, 52, -40, 40), D),
    ]

def scoreboard():
    """점수판: 판 + 두 점수 칸(2 : 1) + 다리"""
    two = poly([(30, 50), (50, 50), (50, 70), (30, 70), (30, 92), (50, 92)], False)
    one = poly([(92, 56), (100, 50), (100, 92)], False)
    return [
        L(rrect(14, 32, 112, 76, 8)),
        L(rrect(22, 42, 38, 58, 4), D), L(rrect(80, 42, 38, 58, 4), D),
        L(two), L(one),
        L(circle(70, 62, 2.6)), L(circle(70, 80, 2.6)),
        L(seg(36, 108, 30, 132)), L(seg(104, 108, 110, 132)),
        L(seg(44, 22, 44, 32), D), L(seg(96, 22, 96, 32), D),
    ]

def banana():
    """바나나 한 개: 통통한 몸통 + 모서리 결 선 + 꼭지 · 끝"""
    return [
        L(P().M(34, 34).C(22, 74, 40, 116, 86, 122).C(104, 124, 118, 116, 126, 104)
          .C(118, 104, 112, 100, 108, 96).C(96, 104, 76, 104, 64, 94).C(50, 82, 48, 58, 52, 36).Z().d()),
        L(P().M(34, 34).L(34, 18).L(48, 18).L(52, 36).d()),
        L(P().M(42, 50).C(40, 80, 54, 104, 84, 112).d(), D),
        L(sparkle(108, 40, 9), D),
    ]

def apple():
    """사과 + 꼭지 + 잎"""
    return [
        L(P().M(70, 46).C(58, 36, 26, 38, 24, 74).C(22, 106, 46, 130, 62, 126).C(66, 125, 74, 125, 78, 126)
          .C(94, 130, 118, 106, 116, 74).C(114, 38, 82, 36, 70, 46).Z().d()),
        L(P().M(70, 46).Q(68, 30, 76, 20).d()),
        L(P().M(76, 30).C(86, 16, 104, 16, 110, 22).C(100, 34, 86, 36, 76, 30).Z().d()),
        L(P().M(40, 70).Q(42, 58, 52, 52).d(), D),
    ]

# ---------------------------------------------------------------- 100 단위 정리

import re

LINE = 2.0        # 모든 종목 스티커의 선 두께 (100 단위) — 하나로 통일
PAD = 6.0         # 100 x 100 안 여백 (모든 스티커 같게)

_NUM = re.compile(r"-?\d+(?:\.\d+)?")

def _points(d):
    nums = [float(v) for v in _NUM.findall(d)]
    return list(zip(nums[0::2], nums[1::2]))

def f1(v):
    s = f"{v:.1f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def _map_d(d, tf):
    out, nums = [], []
    for tok in re.findall(r"[MLQCZ]|-?\d+(?:\.\d+)?", d):
        if tok.isalpha():
            out.append(tok)
        else:
            nums.append(float(tok))
            if len(nums) == 2:
                x, y = tf(*nums); nums = []
                out.append(f"{f1(x)} {f1(y)}")
    return " ".join(out)

def normalized(elements):
    """140 단위로 그린 소품 → 100 x 100, 가운데 맞춤 · 같은 여백, 선 두께는 LINE 하나로"""
    pts = [p for e in elements for p in _points(e[1])]
    x0 = min(p[0] for p in pts); x1 = max(p[0] for p in pts)
    y0 = min(p[1] for p in pts); y1 = max(p[1] for p in pts)
    span = max(x1 - x0, y1 - y0)
    k = (100 - 2 * PAD - LINE) / span
    ox = 50 - (x0 + x1) / 2 * k; oy = 50 - (y0 + y1) / 2 * k
    tf = lambda x, y: (x * k + ox, y * k + oy)
    out = []
    for e in elements:
        if e[0] == "fill":
            out.append(("fill", _map_d(e[1], tf)))
        else:
            _, d, w, dash = e
            out.append(("line", _map_d(d, tf), LINE, [v * k for v in dash] if dash else None))
    return out

def item(fn):
    return lambda: normalized(fn())

# 이름 = Models/SportDoodle.swift 의 case 이름. 사람 · 인물 그림 없이 운동 소품 · 장비 두들만.
_RAW = [
    ("tennis", tennis), ("tennisRacket", tennis_racket), ("tennisBall", tennis_ball_only), ("tennisCourt", tennis_court),
    ("badminton", badminton), ("badmintonShuttlecock", badminton_shuttle),
    ("tableTennis", table_tennis), ("tableTennisCrossed", table_tennis_crossed),
    ("running", running), ("runningStopwatch", stopwatch), ("runningCap", run_cap), ("runningFinish", finish_flag),
    ("gym", barbell), ("gymDumbbells", dumbbells), ("gymHexDumbbell", hex_dumbbell), ("gymKettlebell", kettlebell),
    ("gymProtein", protein_tub), ("gymShaker", shaker), ("gymBag", duffel), ("gymStringBag", string_bag),
    ("gymJumpRope", jump_rope), ("gymGloves", training_glove),
    ("pilates", pilates_ring), ("pilatesMat", yoga_mat), ("pilatesBall", gym_ball), ("pilatesBosu", bosu),
    ("yoga", lotus), ("yogaBreath", breath),
    ("swimming", goggles), ("swimmingSnorkel", snorkel), ("swimmingWaves", waves),
    ("hiking", hiking), ("cycling", road_bike), ("cyclingHelmet", helmet), ("cyclingIndoor", indoor_bike),
    ("soccer", soccer), ("soccerWhistle", whistle),
    ("boxing", boxing), ("boxingBag", heavy_bag),
    ("basketball", basketball), ("basketballHoop", hoop), ("basketballCourt", basketball_court),
    ("baseball", baseball), ("volleyball", volleyball),
    ("golf", golf_club), ("golfFlag", golf_flag), ("golfTee", golf_tee),
    ("fitBottle", bottle), ("fitHeartbeat", heartbeat), ("fitTrophy", trophy), ("fitMedal", medal),
    ("fitRibbon", first_ribbon), ("fitMegaphone", megaphone), ("fitScoreboard", scoreboard),
    ("fitTank", tank_top), ("fitShorts", shorts), ("fitWatch", smartwatch), ("fitHeadphones", headphones),
    ("fitScale", body_scale), ("fitTape", tape_measure), ("fitStep", step_box), ("fitChecklist", checklist),
    ("fitBanana", banana), ("fitApple", apple),
    ("ballet", ballet), ("pickleball", pickleball), ("walking", walking), ("homeWorkout", home_workout),
    ("climbing", climbing), ("climbingChalk", chalk_bag), ("climbingHolds", climbing_holds),
    ("crossfit", crossfit), ("hyrox", hyrox),
    ("other", move),
]
DESIGNS = [(name, item(fn)) for name, fn in _RAW]
