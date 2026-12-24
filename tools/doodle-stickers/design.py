"""DAYCUT 스티커 탭 두들 라이브러리 (기분 · 효과 · 데코 60종 + 블롭 표정 23종). 오리지널 좌표 벡터 (외부 이미지 복제 · 트레이싱 없음).
그림은 140 x 140 단위로 그리고(위가 y = 0), 맨 아래 `normalized` 가 100 x 100 · 같은 여백 · 같은 선 두께로 맞춘다.
요소
  ("line", d, dash)      스탬프 색(잉크) 선
  ("fill", d)            스탬프 색(잉크) 채움 (눈 · 점처럼 작은 곳만)
  ("accent", d, "#RRGGBB")  고정 포인트 색 채움. 기분 · 효과 · 데코 모두 채움 + 테두리 선 구조
                            (`FL` = 한 물체의 채움 → 테두리 순서. 앞 물체가 뒤 물체의 선을 가린다).
  ("detail", d, dash) · ("dfill", d)  채움 위 안쪽 디테일(눈 · 입 · 주름)의 고정 진한 선 · 점 (DETAIL)
  스탬프 색을 바꾸면 테두리 선 · 채움 밖 선만 바뀌고 포인트 채움 · 안쪽 디테일 색은 그대로다.
  !!! · ??? (bangs · questions) 는 효과 묶음과 겹쳐 편집기 목록에서 숨긴다 (예전 컷 호환용으로 그림만 남김, 선만).
"""
import math, os, re, sys
import importlib.util
# 선 · 도형 도우미는 종목 스티커 도구(tools/sport-stickers/design.py)를 그대로 쓴다
_spec = importlib.util.spec_from_file_location(
    "sport_design", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sport-stickers", "design.py"))
_sport = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_sport)
P, ellipse, circle, rrect, poly, seg, arc, star, rot, scale, chain = (
    _sport.P, _sport.ellipse, _sport.circle, _sport.rrect, _sport.poly, _sport.seg, _sport.arc, _sport.star,
    _sport.rot, _sport.scale, _sport.chain)

LINE = 2.4      # 기분 · 데코 두들 선 두께 (100 단위)
LINE_FX = 2.9   # 효과(만화 마크) 테두리 선 두께
LINE_BLOB = 3.0 # 블롭 표정 손그림 선 두께 (굵게)
PAD = 6.0

BLUE, YELLOW, RED, PINK, GREEN, PURPLE = "#6EC6FF", "#FFD43B", "#FF5A5F", "#FF8FB3", "#5BD27A", "#B58CFF"
GRAY, WHITE, LIGHTPINK, ORANGE = "#E4E4EA", "#FFFFFF", "#FFC6DA", "#FFA94D"
# 기분 · 데코 채움 색
CREAM, PEACH, SKY, LAVENDER, LEAF = "#FFF1D2", "#FFCFA8", "#BFE4FF", "#CDB8FF", "#8BD48A"
PALE, BULB, COFFEE, CAKE, MOUTH, LID = "#EAF4FF", "#FFF0A8", "#C98B5A", "#FFE3A8", "#FF7A7A", "#E6DED3"
# 채움 위 안쪽 디테일 선 · 점 (스탬프 색과 상관없이 고정)
DETAIL = "#3B2926"

def L(d, dash=None): return ("line", d, dash)
def F(d): return ("fill", d)
def A(d, color): return ("accent", d, color)
def D(d, dash=None): return ("detail", d, dash)
def DF(d): return ("dfill", d)
def inner(els):
    """채움 위 안쪽 디테일(눈 · 입 · 손가락 주름 등) → 고정 진한 선/점. 흰 잉크여도 밝은 채움 위에서 보인다."""
    out = []
    for e in els:
        if e[0] == "line": out.append(D(e[1], e[2]))
        elif e[0] == "fill": out.append(DF(e[1]))
        else: out.append(e)
    return out
def FL(d, color):
    """포인트 색 채움 + 그 위 테두리 선 (한 물체씩 그리는 순서대로 → 앞 물체가 뒤 물체 선을 가린다)"""
    return [A(d, color), L(d)]

# ------------------------------------------------------------------ 기본 모양

def heart(cx, cy, s, tf=None):
    """가운데 (cx, cy), 크기 s (폭 ≈ 2.1s). 둥근 두 봉우리 + 아래 뾰족"""
    return P(tf).M(cx, cy + 0.9*s).C(cx - 0.25*s, cy + 0.62*s, cx - 1.05*s, cy + 0.18*s, cx - 1.02*s, cy - 0.32*s) \
        .C(cx - 1.0*s, cy - 0.82*s, cx - 0.32*s, cy - 1.0*s, cx, cy - 0.5*s) \
        .C(cx + 0.32*s, cy - 1.0*s, cx + 1.0*s, cy - 0.82*s, cx + 1.02*s, cy - 0.32*s) \
        .C(cx + 1.05*s, cy + 0.18*s, cx + 0.25*s, cy + 0.62*s, cx, cy + 0.9*s).Z().d()
def drop(cx, cy, s, tf=None):
    """물방울 (뾰족한 끝이 위). 세로 2s"""
    return P(tf).M(cx, cy - s).C(cx + 0.15*s, cy - 0.5*s, cx + 0.68*s, cy + 0.02*s, cx + 0.68*s, cy + 0.36*s) \
        .C(cx + 0.68*s, cy + 0.76*s, cx + 0.36*s, cy + s, cx, cy + s) \
        .C(cx - 0.36*s, cy + s, cx - 0.68*s, cy + 0.76*s, cx - 0.68*s, cy + 0.36*s) \
        .C(cx - 0.68*s, cy + 0.02*s, cx - 0.15*s, cy - 0.5*s, cx, cy - s).Z().d()

def tall_drop(cx, cy, s, tf=None):
    """길쭉한 물방울 (세로 2.6s)"""
    return P(tf).M(cx, cy - 1.3*s).C(cx + 0.1*s, cy - 0.6*s, cx + 0.55*s, cy + 0.1*s, cx + 0.55*s, cy + 0.6*s) \
        .C(cx + 0.55*s, cy + 1.05*s, cx + 0.3*s, cy + 1.3*s, cx, cy + 1.3*s) \
        .C(cx - 0.3*s, cy + 1.3*s, cx - 0.55*s, cy + 1.05*s, cx - 0.55*s, cy + 0.6*s) \
        .C(cx - 0.55*s, cy + 0.1*s, cx - 0.1*s, cy - 0.6*s, cx, cy - 1.3*s).Z().d()

def dot(cx, cy, r=2.6): return F(circle(cx, cy, r))

def cloud(x0, x1, y, bumps, h, tf=None):
    """바닥이 평평한 뭉게구름 (x0~x1, 바닥 y, 높이 h)"""
    p = P(tf).M(x0, y)
    n = len(bumps)
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    for i, k in enumerate(bumps):
        a, b = xs[i], xs[i + 1]
        top = y - h * k
        p.C(a - (b - a) * 0.15, top, b + (b - a) * 0.15, top, b, y if i == n - 1 else y - h * 0.35)
    return p.Z().d()

def puff(cx, cy, r, n=7, tf=None):
    """동글동글 둘레의 구름 덩어리 (생각 구름 · 연기)"""
    p = P(tf)
    for i in range(n + 1):
        a = 2 * math.pi * i / n - math.pi / 2
        x, y = cx + r * math.cos(a), cy + r * 0.78 * math.sin(a)
        if i == 0:
            p.M(x, y)
        else:
            am = 2 * math.pi * (i - 0.5) / n - math.pi / 2
            p.Q(cx + r * 1.32 * math.cos(am), cy + r * 1.03 * math.sin(am), x, y)
    return p.Z().d()

def bubble(x, y, w, h, tail, tf=None):
    """둥근 말풍선 + 꼬리 (tail = 꼬리 끝 (tx, ty), 아래 왼쪽)"""
    r = h / 2
    tx, ty = tail
    return P(tf).M(x + r, y).L(x + w - r, y).C(x + w - r + r*0.55, y, x + w, y + r - r*0.55, x + w, y + r) \
        .C(x + w, y + r + r*0.55, x + w - r + r*0.55, y + h, x + w - r, y + h) \
        .L(x + r + 18, y + h).L(tx, ty).L(x + r + 4, y + h) \
        .C(x + r*0.45, y + h, x, y + r + r*0.55, x, y + r) \
        .C(x, y + r - r*0.55, x + r*0.45, y, x + r, y).Z().d()

def sparkle4(cx, cy, r, tf=None):
    c = r * 0.18
    return P(tf).M(cx, cy - r).Q(cx + c, cy - c, cx + r, cy).Q(cx + c, cy + c, cx, cy + r) \
        .Q(cx - c, cy + c, cx - r, cy).Q(cx - c, cy - c, cx, cy - r).Z().d()

def spiral(cx, cy, r, turns=2.2, tf=None):
    p = P(tf); n = int(turns * 16)
    for i in range(n + 1):
        t = i / n; a = t * turns * 2 * math.pi; rr = r * (0.12 + 0.88 * t)
        x, y = cx + rr * math.cos(a), cy + rr * math.sin(a)
        p.M(x, y) if i == 0 else p.L(x, y)
    return p.d()

def scribble(cx, cy, rx, ry, loops=5, tf=None):
    """꼬인 실타래 (겹친 고리)"""
    p = P(tf); n = loops * 20
    for i in range(n + 1):
        t = i / n * loops * 2 * math.pi
        x = cx + rx * math.sin(t * 1.0) * (0.55 + 0.45 * math.cos(t * 0.37))
        y = cy + ry * math.cos(t * 1.13) * (0.6 + 0.4 * math.sin(t * 0.29))
        p.M(x, y) if i == 0 else p.L(x, y)
    return p.d()

# ------------------------------------------------------------------ 손글씨 (한 줄 펜선)

def glyph(ch, ox, base, k=1.0):
    """글자 하나 → (선 목록, 폭). 대문자 높이 24 · 소문자 15 (k 배)"""
    t = lambda x, y: (ox + x * k, base + y * k)
    def Pt(): return P(t)
    G = {
        "T": ([Pt().M(0, -24).L(15, -24).d(), Pt().M(7.5, -24).L(7.5, 0).d()], 15),
        "h": ([Pt().M(0, -24).L(0, 0).d(), Pt().M(0, -9).C(0, -14, 3, -15, 6, -15).C(9, -15, 11, -13, 11, -9).L(11, 0).d()], 11),
        "a": ([ellipse(5.5, -7.5, 5.5, 7.5, t), Pt().M(11, -15).L(11, 0).d()], 11),
        "n": ([Pt().M(0, -15).L(0, 0).d(), Pt().M(0, -9).C(0, -14, 3, -15, 6, -15).C(9, -15, 11, -13, 11, -9).L(11, 0).d()], 11),
        "k": ([Pt().M(0, -24).L(0, 0).d(), Pt().M(10, -15).L(0, -6).d(), Pt().M(3.5, -8.5).L(11, 0).d()], 11),
        "y": ([Pt().M(0, -15).L(6, -2).d(), Pt().M(12, -15).L(4, 6).Q(2, 10, -2, 9).d()], 12),
        "o": ([ellipse(6, -7.5, 6, 7.5, t)], 12),
        "u": ([Pt().M(0, -15).L(0, -6).C(0, -2, 3, 0, 6, 0).C(9, 0, 11, -2, 11, -6).d(), Pt().M(11, -15).L(11, 0).d()], 11),
        "O": ([ellipse(10, -12, 10, 12, t)], 20),
        "K": ([Pt().M(0, -24).L(0, 0).d(), Pt().M(15, -24).L(0, -10).d(), Pt().M(5, -14).L(16, 0).d()], 16),
        "Z": ([Pt().M(0, -24).L(16, -24).L(0, 0).L(16, 0).d()], 16),
        "z": ([Pt().M(0, -15).L(11, -15).L(0, 0).L(11, 0).d()], 11),
    }
    return G[ch]

def word(text, x, base, k=1.0, gap=5):
    els = []
    for ch in text:
        if ch == " ":
            x += 9 * k; continue
        lines, w = glyph(ch, x, base, k)
        els += [L(d) for d in lines]
        x += (w + gap) * k
    return els, x

def bang(cx, top, h, tf=None):
    """느낌표 한 개: 위가 굵은 막대 + 점"""
    return [L(P(tf).M(cx, top).L(cx, top + h * 0.68).d()), F(circle(cx, top + h * 0.92, 3.2, tf))]

def ask(cx, top, h, tf=None):
    """물음표 한 개"""
    r = h * 0.24
    return [L(P(tf).M(cx - r, top + r * 0.9).C(cx - r, top - r * 0.2, cx + r * 1.1, top - r * 0.2, cx + r, top + r * 1.1)
              .C(cx + r * 0.9, top + r * 1.9, cx, top + r * 1.8, cx, top + h * 0.66).d()),
            F(circle(cx, top + h * 0.92, 3.2, tf))]

# ------------------------------------------------------------------ 얼굴 부품

def face_ring(cx=70, cy=70, r=52, color=None):
    """얼굴 동그라미 (기본: 따뜻한 노랑 채움)"""
    return FL(circle(cx, cy, r), color or YELLOW)

def eye_dot(x, y, r=4.2): return F(circle(x, y, r))
def eye_arc(x, y, w=9, up=True):
    """웃는 눈 ^ (up) · 감은 눈 ∪"""
    return L(P().M(x - w, y + (3 if up else -3)).Q(x, y + (-9 if up else 7), x + w, y + (3 if up else -3)).d())
def smile(cx, cy, w, depth): return L(P().M(cx - w, cy).Q(cx, cy + depth, cx + w, cy).d())
def cheek(x, y): return L(P().M(x - 6, y).L(x - 2, y - 3).d()), L(P().M(x, y + 1).L(x + 4, y - 2).d())

# ================================================================== 1. 표정 · 기분

def smile_face():
    return face_ring() + inner([eye_dot(52, 60), eye_dot(88, 60), smile(70, 80, 22, 22)])

def heart_eyes():
    return face_ring() + inner(FL(heart(50, 60, 9), RED) + FL(heart(90, 60, 9), RED) +
        FL(P().M(48, 82).Q(70, 106, 92, 82).Q(70, 90, 48, 82).Z().d(), WHITE))

def wink():
    return face_ring() + inner([eye_dot(52, 60), L(P().M(80, 60).L(96, 56).d()), L(P().M(80, 60).L(95, 66).d()),
                                smile(70, 82, 20, 18), *cheek(46, 84)])

def tongue_wink():
    return face_ring() + inner([eye_dot(52, 58), L(P().M(80, 58).Q(88, 50, 96, 58).d()),
                                L(P().M(48, 80).Q(70, 96, 92, 80).d())]) + \
        inner(FL(P().M(64, 87).L(64, 98).C(64, 108, 80, 108, 80, 98).L(80, 86).d(), PINK) + [L(seg(72, 92, 72, 99))])

def big_grin():
    return face_ring() + inner([eye_arc(52, 60), eye_arc(88, 60)] +
        FL(P().M(44, 76).L(96, 76).C(94, 96, 82, 106, 70, 106).C(58, 106, 46, 96, 44, 76).Z().d(), MOUTH) +
        [L(P().M(56, 98).Q(70, 90, 84, 98).d())])

def teary():
    return face_ring() + inner([L(P().M(40, 58).L(58, 50).d()), L(P().M(100, 58).L(82, 50).d()),
                                eye_dot(52, 66, 3.6), eye_dot(88, 66, 3.6),
                                L(P().M(54, 98).Q(70, 84, 86, 98).d())] +
        FL(drop(46, 86, 7), BLUE) + FL(drop(96, 92, 5.5), BLUE))

def mini_smiles():
    els = []
    for cx, cy, r, kind, color in ((38, 46, 26, 0, YELLOW), (98, 40, 22, 1, LIGHTPINK), (70, 102, 28, 2, SKY)):
        els += FL(circle(cx, cy, r), color)
        if kind == 0:
            els += inner([eye_dot(cx - 9, cy - 5, 3), eye_dot(cx + 9, cy - 5, 3), smile(cx, cy + 7, 10, 10)])
        elif kind == 1:
            els += inner([eye_arc(cx - 8, cy - 4, 5), eye_arc(cx + 8, cy - 4, 5), smile(cx, cy + 6, 8, 8)])
        else:
            els += inner([eye_dot(cx - 10, cy - 5, 3), L(P().M(cx + 5, cy - 5).L(cx + 15, cy - 5).d())])
            els += inner(FL(P().M(cx - 11, cy + 8).Q(cx, cy + 19, cx + 11, cy + 8).Z().d(), MOUTH))
    return els

def smile_ok():
    els = FL(circle(46, 54, 36), YELLOW) + inner([eye_dot(34, 46, 3.4), eye_dot(58, 46, 3.4), smile(46, 62, 14, 14)])
    ok, _ = word("OK", 70, 128, 1.6, 4)
    return els + ok

def sunny_smile():
    els = FL(circle(70, 70, 30), YELLOW) + inner([eye_arc(60, 66, 6), eye_arc(80, 66, 6), smile(70, 78, 10, 10)])
    for i in range(10):
        a = math.radians(i * 36 - 90)
        els.append(L(seg(70 + 40 * math.cos(a), 70 + 40 * math.sin(a), 70 + 54 * math.cos(a), 70 + 54 * math.sin(a))))
    return els

def happy_phone():
    return FL(rrect(38, 14, 64, 112, 14), SKY) + inner([L(seg(60, 24, 80, 24))] + FL(circle(70, 114, 4), WHITE) +
        [eye_dot(58, 60, 3.6), eye_dot(82, 60, 3.6), smile(70, 72, 14, 14)]) + \
        FL(sparkle4(114, 30, 9), YELLOW) + [L(seg(20, 50, 28, 56)), L(seg(16, 66, 26, 68))]

def _cat(eyes_open):
    head = P().M(30, 62).L(34, 24).L(54, 42).Q(70, 38, 86, 42).L(106, 24).L(110, 62) \
        .C(112, 96, 92, 114, 70, 114).C(48, 114, 28, 96, 30, 62).Z().d()
    els = FL(head, CREAM) + [A(ellipse(42, 88, 7, 4.5), LIGHTPINK), A(ellipse(98, 88, 7, 4.5), LIGHTPINK)]
    # 리본 (왼쪽 귀 옆) · 코 · 입 · 수염
    els += FL(P().M(40, 36).L(26, 26).L(26, 46).Z().d(), PINK) + FL(P().M(40, 36).L(54, 26).L(52, 46).Z().d(), PINK)
    els += [F(circle(40, 36, 3.6))]
    els += inner(FL(P().M(66, 82).L(74, 82).L(70, 87).Z().d(), PINK) +
                 [L(P().M(70, 87).Q(66, 94, 60, 92).d()), L(P().M(70, 87).Q(74, 94, 80, 92).d())])
    # 수염은 얼굴 밖으로 뻗으므로 스탬프 색
    els += [L(seg(16, 78, 40, 82)), L(seg(18, 92, 40, 90)), L(seg(124, 78, 100, 82)), L(seg(122, 92, 100, 90))]
    if eyes_open:
        els += inner([F(ellipse(54, 70, 5, 6.5)), F(ellipse(86, 70, 5, 6.5))]) + [A(circle(55.6, 67.6, 1.8), WHITE), A(circle(87.6, 67.6, 1.8), WHITE)]
    else:
        els += inner([L(P().M(46, 70).Q(54, 77, 62, 70).d()), L(P().M(78, 70).Q(86, 77, 94, 70).d())])
    return els

def cat_awake(): return _cat(True)
def cat_sleepy(): return _cat(False)

def hand_thumb():
    """엄지척 (주먹 + 위로 선 엄지) + 반짝"""
    fist = P().M(44, 66).L(58, 66).L(64, 44).Q(66, 26, 78, 28).Q(86, 30, 84, 46).L(80, 62).L(104, 62) \
        .Q(114, 63, 112, 74).Q(118, 80, 112, 88).Q(116, 96, 108, 102).Q(110, 112, 100, 114).L(58, 114).L(44, 114).Z().d()
    return FL(fist, PEACH) + FL(rrect(26, 62, 18, 56, 5), SKY) + \
        inner([L(seg(82, 80, 110, 80)), L(seg(82, 94, 110, 94))]) + FL(sparkle4(112, 30, 9), YELLOW) + [L(seg(26, 36, 36, 44))]

def hand_v():
    """브이 손 (손등이 보이는 V). 채움은 선 좌표를 그대로 따라 닫은 실루엣"""
    silhouette = P().M(48, 72).L(36, 26).Q(34, 14, 44, 14).Q(52, 14, 54, 24).L(64, 62).L(76, 62) \
        .L(90, 22).Q(94, 12, 102, 16).Q(110, 20, 106, 32).L(94, 72).Q(104, 70, 104, 80).L(102, 96) \
        .Q(98, 122, 74, 122).Q(46, 120, 42, 90).Q(40, 76, 48, 72).Z().d()
    return [A(silhouette, PEACH),
        L(P().M(48, 72).L(36, 26).Q(34, 14, 44, 14).Q(52, 14, 54, 24).L(64, 62).d()),
        L(P().M(76, 62).L(90, 22).Q(94, 12, 102, 16).Q(110, 20, 106, 32).L(92, 74).d()),
        L(P().M(48, 72).Q(40, 76, 42, 90).Q(46, 120, 74, 122).Q(98, 122, 102, 96).L(104, 80).Q(104, 70, 94, 72).d()),
        # 접은 약지 · 소지와 엄지 (안쪽 디테일)
        D(P().M(94, 72).L(64, 70).Q(56, 70, 56, 78).Q(56, 88, 66, 88).L(84, 88).d()),
        D(seg(62, 100, 84, 100))] + FL(sparkle4(120, 54, 8), YELLOW)

def hand_ok():
    """OK 손: 손바닥에서 이어진 엄지 · 검지 고리(가운데 작은 구멍) + 부채꼴로 편 중지 · 약지 · 소지 + 손목.
    실루엣 한 경로 안에 구멍을 반대 방향으로 그려, 채움(0 아닌 감김 규칙)에 구멍이 뚫린다."""
    outline = (P().M(52, 132)
               .C(50, 118, 44, 108, 38, 99)          # 손목 왼쪽 → 엄지 바깥
               .C(27, 92, 21, 80, 23, 68)            # 엄지 바깥 → 고리 왼쪽
               .C(25, 51, 42, 42, 56, 45)            # 검지가 고리 위를 감싼다
               .C(62, 46, 66, 49, 68, 53)            # 검지 뿌리
               .L(69, 24).C(69, 13, 85, 12, 85, 23)  # 중지
               .L(85, 53)
               .L(91, 30).C(94, 20, 109, 22, 107, 33)  # 약지
               .L(100, 61)
               .L(112, 45).C(116, 37, 128, 42, 125, 52)  # 소지
               .L(111, 84)
               .C(108, 104, 99, 117, 94, 132)        # 손바닥 오른쪽 → 손목
               .Z())
    # 고리 안 구멍 (실루엣과 반대 방향으로 그려 채움에서 빠진다)
    hx, hy, hr = 45, 69, 10.5
    k = hr * 0.5523
    hole = P().M(hx + hr, hy).C(hx + hr, hy - k, hx + k, hy - hr, hx, hy - hr).C(hx - k, hy - hr, hx - hr, hy - k, hx - hr, hy) \
        .C(hx - hr, hy + k, hx - k, hy + hr, hx, hy + hr).C(hx + k, hy + hr, hx + hr, hy + k, hx + hr, hy).Z()
    d = outline.d() + " " + hole.d()
    return [A(d, PEACH), L(d),
            # 검지 안쪽 선 (고리 위 → 손바닥) · 엄지 안쪽 선 (고리 아래 → 손바닥)
            D(P().M(54, 63).Q(62, 58, 70, 60).d()),
            D(P().M(50, 79).Q(56, 90, 66, 94).d())]

# ================================================================== 2. 하트 · 반짝이 · 자연 · 데코

def stars_trio():
    return FL(star(52, 66, 34, 15), YELLOW) + FL(star(104, 34, 18, 8), YELLOW) + FL(star(102, 102, 14, 6), YELLOW)

def stars_twinkle():
    return FL(sparkle4(56, 62, 34), YELLOW) + FL(sparkle4(106, 30, 16), YELLOW) + FL(sparkle4(106, 98, 12), YELLOW) + \
        [L(circle(26, 110, 3.6)), L(circle(118, 66, 2.8))]

def hearts_row():
    return FL(heart(28, 70, 14), PINK) + FL(heart(70, 70, 18), RED) + FL(heart(112, 70, 14), PINK)

def hearts_scatter():
    return FL(heart(46, 92, 22, rot(-14, 46, 92)), RED) + FL(heart(98, 52, 15, rot(16, 98, 52)), PINK) + \
        FL(heart(44, 36, 10, rot(-8, 44, 36)), LIGHTPINK) + [L(seg(106, 98, 114, 92)), L(seg(110, 108, 120, 106))]

def hearts_colorful():
    hs = [(48, 52, 18, -12, PINK), (92, 46, 15, 12, YELLOW), (60, 96, 15, 8, BLUE), (100, 94, 13, -10, GREEN)]
    els = [A(heart(x, y, s, rot(a, x, y)), c) for x, y, s, a, c in hs]
    return els + [L(heart(x, y, s, rot(a, x, y))) for x, y, s, a, _ in hs]

def heart_shaky():
    return FL(heart(70, 74, 38), RED) + [
            L(arc(70, 74, 62, 62, 200, 230)), L(arc(70, 74, 62, 62, 310, 340)),
            L(seg(10, 88, 18, 84)), L(seg(122, 84, 130, 88)), L(seg(14, 104, 22, 100)), L(seg(118, 100, 126, 104)),
            L(P().M(56, 58).Q(60, 52, 66, 54).d())]

def _flower(cx, cy, r, petals=5, tf=None, fill=None):
    els = []
    pts = []
    for i in range(petals):
        a = 2 * math.pi * i / petals - math.pi / 2
        pts.append((cx + r * 0.62 * math.cos(a), cy + r * 0.62 * math.sin(a)))
    for (px, py) in pts:
        d = circle(px, py, r * 0.44, tf)
        if fill: els.append(A(d, fill))
        els.append(L(d))
    els.append(A(circle(cx, cy, r * 0.3, tf), YELLOW) if fill else F(circle(cx, cy, r * 0.12, tf)))
    els.append(L(circle(cx, cy, r * 0.3, tf)))
    return els

def flowers_trio():
    els = []
    for x0, y0, x1, y1 in ((40, 70, 52, 128), (72, 46, 70, 128), (102, 76, 88, 128)):
        els.append(L(P().M(x0, y0).Q((x0 + x1) / 2 + 4, (y0 + y1) / 2, x1, y1).d()))
    els += FL(P().M(70, 104).Q(82, 92, 92, 98).Q(82, 108, 70, 104).Z().d(), GREEN)
    els += _flower(40, 64, 20, 5, None, PINK) + _flower(72, 38, 24, 5, None, LAVENDER) + _flower(102, 70, 18, 5, None, LIGHTPINK)
    return els

def leaf_branch():
    els = [L(P().M(24, 122).C(50, 96, 76, 64, 118, 18).d())]
    for t, side in ((0.18, 1), (0.32, -1), (0.46, 1), (0.6, -1), (0.74, 1), (0.88, -1)):
        x = 24 + (118 - 24) * t; y = 122 + (18 - 122) * t + 6 * math.sin(t * 3)
        ang = -50 + (40 if side > 0 else -40) * -1
        tf = rot(ang if side > 0 else ang - 100, x, y)
        els += FL(P(tf).M(x, y).Q(x + 12, y - 12, x + 28, y).Q(x + 12, y + 10, x, y).Z().d(), LEAF)
    return els

def rainbow_cloud():
    """무지개 (빨강 · 노랑 · 파랑 띠 + 4줄) 양쪽 발 아래 흰 뭉게구름"""
    def band(r_out, r_in, color):
        n = 24
        outer = [(70 + r_out * math.cos(math.pi + math.pi * i / n), 92 + r_out * math.sin(math.pi + math.pi * i / n)) for i in range(n + 1)]
        inner = [(70 + r_in * math.cos(math.pi + math.pi * i / n), 92 + r_in * math.sin(math.pi + math.pi * i / n)) for i in range(n, -1, -1)]
        return A(poly(outer + inner), color)
    els = [band(54, 44, RED), band(44, 34, YELLOW), band(34, 24, BLUE)]
    els += [L(arc(70, 92, 54 - i * 10, 54 - i * 10, 180, 360)) for i in range(4)]
    def cloud_at(cx):
        return P().M(cx - 28, 124).C(cx - 36, 112, cx - 26, 100, cx - 16, 104).C(cx - 14, 90, cx + 6, 88, cx + 10, 100) \
            .C(cx + 22, 96, cx + 34, 108, cx + 26, 124).Z().d()
    return els + FL(cloud_at(30), WHITE) + FL(cloud_at(110), WHITE)

def moon_hearts():
    moon = P().M(70, 16).C(36, 20, 22, 54, 30, 84).C(38, 114, 72, 128, 100, 116).C(68, 110, 50, 82, 54, 56).C(58, 32, 70, 22, 70, 16).Z().d()
    return FL(moon, YELLOW) + FL(heart(100, 36, 9), PINK) + FL(heart(118, 64, 7), PINK) + FL(heart(96, 82, 11), PINK) + \
        FL(sparkle4(110, 106, 6), YELLOW)

def _bow(cx, cy, s, tf=None, color=None):
    t = chain(scale(s, 0, 0, cx, cy), tf)
    color = color or PINK
    return FL(P(t).M(0, 0).C(-10, -14, -30, -16, -30, -2).C(-30, 10, -12, 8, 0, 0).Z().d(), color) + \
        FL(P(t).M(0, 0).C(10, -14, 30, -16, 30, -2).C(30, 10, 12, 8, 0, 0).Z().d(), color) + \
        [L(P(t).M(-2, 2).Q(-8, 14, -16, 24).d()), L(P(t).M(2, 2).Q(8, 16, 18, 24).d())] + FL(circle(0, 0, 4, t), color)

def ribbons():
    return _bow(48, 56, 1.2, rot(-10, 48, 56), PINK) + _bow(100, 94, 0.9, rot(12, 100, 94), LAVENDER)

def heart_bulb():
    glass = P().M(52, 92).C(52, 78, 30, 70, 30, 48).C(30, 24, 50, 12, 70, 12).C(90, 12, 110, 24, 110, 48).C(110, 70, 88, 78, 88, 92).Z().d()
    return FL(glass, BULB) + FL(rrect(52, 92, 36, 22, 6), LID) + [L(seg(62, 120, 78, 120))] + \
        inner([L(seg(52, 103, 88, 103)), L(P().M(58, 92).L(62, 62).d()), L(P().M(82, 92).L(78, 62).d())] + FL(heart(70, 56, 9), RED)) + \
        [L(seg(14, 46, 22, 46)), L(seg(118, 46, 126, 46)), L(seg(24, 16, 30, 22)), L(seg(116, 16, 110, 22))]

def clef_heart():
    clef = P().M(56, 120).Q(66, 124, 68, 110).L(60, 22).Q(58, 6, 70, 12).Q(82, 20, 70, 40).L(46, 66).Q(32, 84, 46, 98) \
        .Q(62, 110, 76, 96).Q(84, 84, 72, 76).Q(58, 70, 52, 84).d()
    return [L(clef), F(circle(52, 118, 5))] + FL(heart(104, 54, 18), PINK) + FL(sparkle4(110, 100, 8), YELLOW) + [L(circle(26, 40, 3))]

def thank_you():
    l1, _ = word("Thank", 16, 60, 1.25)
    l2, end = word("you", 34, 112, 1.25)
    return l1 + l2 + FL(heart(end + 12, 100, 10), RED) + [L(P().M(14, 70).Q(70, 76, 124, 66).d())]

def thought_heart():
    return FL(puff(74, 58, 44, 8), WHITE) + FL(heart(74, 56, 15), PINK) + FL(circle(30, 108, 7), WHITE) + FL(circle(16, 126, 4), WHITE)

def thought_tangle():
    return FL(puff(74, 58, 44, 8), PALE) + inner([L(scribble(74, 56, 34, 22, 5))]) + FL(circle(30, 108, 7), PALE) + FL(circle(16, 126, 4), PALE)

def bubble_heart():
    return FL(bubble(14, 22, 112, 76, (34, 122)), WHITE) + FL(heart(70, 58, 18), RED)

def bubble_zzz():
    z1, _ = word("Z", 40, 82, 1.5)
    z2, _ = word("z", 76, 72, 1.2)
    z3, _ = word("z", 98, 52, 0.9)
    return FL(bubble(14, 22, 112, 76, (34, 122)), PALE) + inner(z1 + z2 + z3)

def love_letter():
    return FL(rrect(14, 38, 112, 76, 8), CREAM) + inner([L(poly([(14, 44), (70, 86), (126, 44)], False)),
            L(seg(14, 110, 54, 76)), L(seg(126, 110, 86, 76))]) + FL(heart(70, 30, 13), RED) + \
        [L(seg(52, 16, 56, 22)), L(seg(88, 16, 84, 22))]

def drops_side():
    """옆으로 흩어진 물방울 세 개 (살짝씩 기울임)"""
    return FL(drop(28, 82, 17, rot(-18, 28, 82)), BLUE) + FL(drop(70, 60, 22, rot(-8, 70, 60)), BLUE) + \
        FL(drop(112, 78, 15, rot(14, 112, 78)), BLUE)

def drops_tall():
    return FL(tall_drop(34, 74, 18), BLUE) + FL(tall_drop(72, 58, 24), BLUE) + FL(tall_drop(110, 80, 16), BLUE)

def bangs():
    return bang(34, 20, 96) + bang(70, 14, 110) + bang(106, 26, 88)

def questions():
    return ask(34, 32, 84) + ask(72, 18, 104) + ask(110, 38, 76)

def coffee_heart():
    return FL(P().M(36, 44).L(104, 44).L(96, 128).L(44, 128).Z().d(), WHITE) + \
        [A(poly([(39, 70), (101, 70), (98.6, 98), (41.4, 98)]), COFFEE)] + inner([L(P().M(39, 70).L(101, 70).d()), L(P().M(41, 98).L(99, 98).d())]) + \
        FL(P().M(42, 32).L(46, 20).L(94, 20).L(98, 32).Z().d(), LID) + FL(rrect(30, 32, 80, 14, 5), LID) + \
        inner(FL(heart(70, 84, 9), RED)) + [L(P().M(58, 12).Q(54, 4, 60, 0).d()), L(P().M(80, 12).Q(76, 4, 82, 0).d())]

def strawberry_cake():
    return FL(poly([(14, 88), (106, 56), (126, 72), (126, 112), (14, 124)]), CAKE) + \
        [A(poly([(14, 88), (106, 56), (126, 72)]), LIGHTPINK), L(poly([(14, 88), (106, 56), (126, 72)]))] + \
        inner([L(seg(14, 106, 126, 94), [0.1, 7]),
               L(P().M(14, 88).Q(24, 98, 34, 86).Q(44, 96, 54, 82).Q(64, 92, 74, 80).Q(84, 90, 94, 78).Q(104, 86, 114, 74).d())]) + \
        FL(P().M(86, 34).C(86, 22, 120, 22, 120, 34).C(120, 48, 108, 60, 103, 62).C(98, 60, 86, 48, 86, 34).Z().d(), RED) + \
        inner([L(P().M(90, 28).L(96, 22).L(103, 27).L(110, 22).L(116, 28).d()),
               dot(96, 38, 1.8), dot(110, 38, 1.8), dot(103, 48, 1.8), dot(97, 48, 1.5), dot(109, 48, 1.5)]) + [L(seg(103, 24, 103, 14))]

# ================================================================== 3. 만화 효과 · 감정 마크 (선명한 테두리 + 포인트 단색)

def fx(fills, color):
    """같은 경로를 포인트 색으로 칠하고 테두리 선을 얹는다"""
    return [A(d, color) for d in fills] + [L(d) for d in fills]

def fx_sweat():
    ds = [drop(36, 54, 18, rot(-25, 36, 54)), drop(80, 40, 24, rot(-15, 80, 40)), drop(108, 92, 16, rot(-30, 108, 92))]
    return fx(ds, BLUE)

def fx_exclaim():
    body = P().M(54, 14).L(86, 14).L(78, 92).L(62, 92).Z().d()
    return fx([body, circle(70, 114, 11)], YELLOW)

def fx_question():
    body = P().M(40, 46).C(40, 14, 100, 8, 102, 44).C(104, 66, 80, 70, 80, 90).L(60, 90).C(58, 64, 82, 60, 80, 46) \
        .C(78, 32, 60, 32, 60, 48).Z().d()
    return fx([body, circle(70, 114, 11)], RED)

def fx_sparkle_yellow():
    return fx([sparkle4(54, 66, 40), sparkle4(108, 32, 18), sparkle4(110, 104, 14)], YELLOW)

def fx_sparkle_red():
    return fx([sparkle4(86, 70, 40), sparkle4(30, 34, 16), sparkle4(32, 106, 18)], RED)

def fx_hearts():
    return fx([heart(48, 74, 26, rot(-12, 48, 74)), heart(104, 46, 16, rot(14, 104, 46)), heart(104, 108, 12, rot(8, 104, 108))], PINK)

def fx_sigh():
    return fx([puff(46, 86, 28, 6), puff(98, 50, 22, 6)], GRAY) + [L(P().M(70, 112).Q(90, 120, 116, 108).d()), L(P().M(118, 82).Q(128, 76, 132, 62).d())]

def fx_anger():
    """빡침 마크: 볼록한 쪽이 가운데를 향한 네 조각"""
    arms = []
    for i in range(4):
        tf = rot(i * 90, 70, 70)
        arms.append(P(tf).M(30, 64).Q(62, 62, 64, 30).L(50, 30).Q(48, 50, 30, 50).Z().d())
    return fx(arms, GREEN)
def fx_shooting_stars():
    els = []
    for x, y, r, tail in ((88, 44, 22, 54), (46, 98, 15, 40)):
        els += [L(seg(x - 26, y + 18, x - 26 - tail, y + 18 + tail * 0.55)), L(seg(x - 14, y + 26, x - 14 - tail * 0.75, y + 26 + tail * 0.42)),
                L(seg(x - 30, y + 4, x - 30 - tail * 0.6, y + 4 + tail * 0.34))]
    stars = [star(88, 44, 22, 10), star(46, 98, 15, 7)]
    return [A(d, YELLOW) for d in stars] + [L(d) for d in stars] + els

def fx_splash():
    ds = [drop(70, 74, 22), drop(30, 54, 11, rot(-60, 30, 54)), drop(110, 54, 11, rot(60, 110, 54)),
          drop(40, 104, 8, rot(-120, 40, 104)), drop(102, 106, 8, rot(120, 102, 106))]
    return fx(ds, BLUE) + [L(P().M(20, 126).Q(70, 116, 120, 126).d())]

def fx_notes():
    one = P().M(42, 96).L(42, 34).L(64, 28).L(64, 40).L(48, 44).d()
    heads = [ellipse(34, 98, 10, 8, rot(-20, 34, 98)), ellipse(104, 84, 10, 8, rot(-20, 104, 84)), ellipse(122, 84, 10, 8, rot(-20, 122, 84)) ]
    beam = P().M(112, 84).L(112, 30).L(130, 24).L(130, 82).d()
    return [A(h, PURPLE) for h in heads] + [L(h) for h in heads] + [L(one), L(beam), L(seg(112, 40, 130, 34))] + \
        fx([ellipse(70, 118, 9, 7, rot(-20, 70, 118))], PURPLE) + [L(P().M(78, 116).L(78, 64).Q(86, 72, 94, 70).d())]

def fx_flowers():
    return _flower(46, 52, 34, 5, None, LIGHTPINK) + _flower(102, 92, 28, 5, None, WHITE) + _flower(42, 108, 20, 5, None, PINK)

def fx_boom():
    pts = []
    for i in range(20):
        a = 2 * math.pi * i / 20 - math.pi / 2
        r = 58 if i % 2 == 0 else 34 + (6 if i % 4 == 1 else 0)
        pts.append((70 + r * math.cos(a), 70 + r * 0.9 * math.sin(a)))
    inner = []
    for i in range(16):
        a = 2 * math.pi * i / 16 - math.pi / 2
        r = 30 if i % 2 == 0 else 18
        inner.append((70 + r * math.cos(a), 70 + r * 0.9 * math.sin(a)))
    return fx([poly(pts)], RED) + fx([poly(inner)], YELLOW)

def fx_bolts():
    def bolt(x, y, s):
        return P(chain(scale(s, 0, 0, x, y))).M(4, -30).L(-14, 4).L(0, 4).L(-6, 30).L(16, -6).L(2, -6).L(10, -30).Z().d()
    return fx([bolt(46, 60, 1.5), bolt(98, 44, 1.0), bolt(96, 104, 0.85)], YELLOW)

def fx_swirls():
    ring = lambda cx, cy, r: [A(circle(cx, cy, r), PURPLE), L(circle(cx, cy, r)), L(spiral(cx, cy, r * 0.78, 2.0))]
    return ring(46, 54, 30) + ring(104, 46, 20) + ring(96, 104, 22)

def fx_tangle():
    b = bubble(10, 16, 120, 84, (30, 126))
    return [A(b, BLUE), L(b), L(scribble(70, 56, 40, 24, 6))]

def fx_emphasis():
    def stroke(x, y, a, length, w):
        tf = rot(a, x, y)
        return P(tf).M(x, y - w).L(x + length, y - w * 0.3).Q(x + length + 4, y, x + length, y + w * 0.3).L(x, y + w).Q(x - 4, y, x, y - w).Z().d()
    return fx([stroke(30, 36, -12, 70, 7), stroke(24, 72, 0, 90, 8), stroke(30, 108, 12, 70, 7)], BLUE)

def _battery(level, color):
    els = [L(rrect(14, 38, 104, 64, 12)), L(rrect(118, 56, 12, 28, 4))]
    if level > 0:
        cell = rrect(24, 48, 84 * level, 44, 6)
        els = [A(cell, color), L(cell)] + els
    return els

def fx_battery_low():
    return _battery(0.16, RED) + [L(seg(56, 58, 78, 82)), L(seg(78, 58, 56, 82)), L(seg(36, 20, 40, 28)), L(seg(52, 16, 52, 26))]

def fx_battery_full():
    bolt = P().M(74, 50).L(58, 72).L(70, 72).L(64, 92).L(82, 66).L(70, 66).L(76, 50).Z().d()
    return _battery(1.0, GREEN) + [A(bolt, WHITE), L(bolt), L(sparkle4(124, 22, 8)), L(sparkle4(12, 118, 6))]

def fx_fireworks():
    def burst(cx, cy, r):
        pts = []
        for i in range(16):
            a = 2 * math.pi * i / 16 - math.pi / 2
            rr = r if i % 2 == 0 else r * 0.42
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        return poly(pts)
    return fx([burst(48, 58, 38), burst(104, 40, 22), burst(100, 104, 24)], YELLOW) + [L(circle(24, 112, 3)), L(circle(128, 76, 2.6))]

# ------------------------------------------------------------------ 100 단위 정리

_NUM = re.compile(r"-?\d+(?:\.\d+)?")

def f1(v):
    s = f"{v:.1f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

def _points(d):
    nums = [float(v) for v in _NUM.findall(d)]
    return list(zip(nums[0::2], nums[1::2]))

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

# ================================================================== 4. 블롭 표정 (말랑한 덩어리 + 손그림 표정)
# 외곽선 없는 플랫 단색 덩어리 + 진한 차콜(DETAIL) 굵은 손그림 표정. 스탬프 색과 상관없이 색 · 표정 고정.

B_LPINK, B_HPINK, B_YELLOW, B_LAVENDER, B_ORANGE = "#F2A7C7", "#EA5B93", "#F7E93F", "#B69ED4", "#EE8C2F"
B_SKY, B_LIME, B_APRICOT, B_RED = "#4EC3DC", "#C2DC83", "#F3A896", "#E04E22"
B_WHITE, B_TEAR, B_GOLD = "#FFFFFF", "#7FD3F0", "#FFD84D"

def _smooth_closed(pts):
    """점들을 지나는 부드러운 닫힌 곡선 (Catmull-Rom → 3차 베지어)"""
    n = len(pts)
    p = P().M(*pts[0])
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        p.C(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
            p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])
    return p.Z().d()

# 블롭 실루엣 6종: (가로 반지름, 세로 반지름, 기울기, 8방향 반지름 배율(오른쪽부터 시계 방향))
_SHAPES = [
    (54, 50, 0, [1.00, 1.03, 0.97, 1.02, 1.01, 0.96, 1.02, 0.99]),    # 0 몽글한 동그라미
    (58, 45, -6, [1.00, 0.97, 1.04, 0.96, 1.03, 1.00, 0.94, 1.03]),   # 1 납작한 조약돌
    (48, 54, 4, [1.00, 1.05, 1.06, 1.04, 0.98, 0.93, 0.95, 0.96]),    # 2 아래가 통통한 달걀
    (56, 48, 3, [1.05, 0.95, 1.00, 1.07, 0.95, 1.03, 0.97, 1.00]),    # 3 울퉁불퉁 덩어리
    (55, 47, -3, [0.96, 1.06, 1.00, 0.93, 1.04, 1.06, 0.96, 1.00]),   # 4 콩 모양
    (52, 52, 8, [1.03, 0.97, 1.05, 0.98, 0.99, 1.04, 0.95, 1.02]),    # 5 살짝 기운 둥근 덩어리
]

def body(shape, color, cx=70, cy=74):
    rx, ry, tilt, ms = _SHAPES[shape]
    t = math.radians(tilt)
    pts = []
    for i, m in enumerate(ms):
        a = math.radians(i * 45)
        x, y = rx * m * math.cos(a), ry * m * math.sin(a)
        pts.append((cx + x * math.cos(t) - y * math.sin(t), cy + x * math.sin(t) + y * math.cos(t)))
    return [A(_smooth_closed(pts), color)]

# 표정 조각 (모두 DETAIL 색 손그림 선 · 점)
def bd(x, y, r=4.6): return DF(ellipse(x, y, r * 0.92, r * 1.08))
def bline(*pts):
    """살짝 휜 손그림 선 (점 사이를 2차 곡선으로, 가운데가 조금 처진다)"""
    p = P().M(*pts[0])
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        p.Q((x0 + x1) / 2 + 0.8, (y0 + y1) / 2 + 1.2, x1, y1)
    return D(p.d())
def bcurve(x0, y0, cx, cy, x1, y1): return D(P().M(x0, y0).Q(cx, cy, x1, y1).d())
def blush(x, y, color=B_HPINK): return A(ellipse(x, y, 7, 4.2), color)
def hl(x, y, r=1.6): return A(circle(x, y, r), B_WHITE)

# ---- 기쁨 · 해피
def blob_smile():
    """활짝 스마일"""
    mouth = P().M(50, 82).Q(70, 80, 91, 81).Q(89, 104, 70, 105).Q(51, 104, 50, 82).Z().d()
    return body(0, B_LPINK) + [bd(54, 64), bd(87, 63), DF(mouth), A(ellipse(70, 97, 9, 5), B_HPINK),
                               blush(42, 80, B_HPINK), blush(99, 79, B_HPINK)]

def blob_smirk():
    """씩 웃는 곁눈"""
    return body(1, B_APRICOT) + [
        D(ellipse(54, 66, 8, 6)), D(ellipse(84, 65, 8, 6)), bd(59, 66, 3.6), bd(89, 65, 3.6),
        bcurve(60, 88, 76, 94, 90, 82), bcurve(88, 79, 92, 82, 94, 86)]

def blob_dazed():
    """멍한 윙크 · 미소"""
    return body(5, B_SKY) + [bd(55, 66, 4.2), bline((80, 66), (93, 65)), bcurve(62, 90, 70, 95, 78, 89)]

def blob_calm():
    """순한 반달눈 미소"""
    return body(0, B_YELLOW) + [bcurve(45, 68, 54, 58, 63, 68), bcurve(77, 67, 86, 57, 95, 67),
                                bcurve(60, 85, 70, 95, 81, 84), blush(43, 80, B_APRICOT), blush(98, 79, B_APRICOT)]

def blob_beam():
    """동그란 눈 방긋"""
    mouth = P().M(60, 84).Q(70, 83, 81, 84).Q(79, 97, 70, 97).Q(61, 97, 60, 84).Z().d()
    return body(2, B_ORANGE) + [bd(55, 66, 6.4), bd(86, 66, 6.4), hl(57.5, 63), hl(88.5, 63), DF(mouth)]

def blob_flower():
    """꽃화관 스마일"""
    els = body(4, B_RED)
    for i, (x, y, petal) in enumerate(((34, 38, B_WHITE), (52, 27, B_YELLOW), (71, 23, B_WHITE), (90, 26, B_LPINK), (107, 36, B_WHITE))):
        for k in range(5):
            a = math.radians(k * 72 - 90 + i * 12)
            els.append(A(circle(x + 6.4 * math.cos(a), y + 6.4 * math.sin(a), 5.2), petal))
        els.append(A(circle(x, y, 3.8), B_ORANGE if petal != B_YELLOW else B_WHITE))
    els += [A(P().M(44, 33).Q(50, 25, 58, 29).Q(52, 33, 44, 33).Z().d(), B_LIME),
            A(P().M(81, 24).Q(88, 17, 95, 22).Q(88, 27, 81, 24).Z().d(), B_LIME)]
    return els + [bd(55, 70), bd(86, 70), bcurve(58, 88, 71, 100, 84, 87)]

# ---- 시크 · 무표정
def blob_blank():
    """일자입 무표정"""
    return body(3, B_YELLOW) + [bd(54, 67), bd(87, 66), bline((59, 89), (83, 88))]

def blob_chic():
    """시크한 코 + 눈썹"""
    return body(1, B_LAVENDER) + [
        bline((42, 56), (60, 54)), bline((80, 53), (98, 55)),
        bline((45, 66), (59, 66)), bline((82, 65), (96, 65)),
        D(P().M(71, 66).Q(68, 78, 66, 82).Q(71, 84, 75, 82).d()), bline((64, 93), (78, 92))]

def blob_sly():
    """음흉하게 반쯤 감긴 눈"""
    lid_l = P().M(44, 66).Q(54, 64, 64, 66).Q(62, 73, 54, 73).Q(46, 73, 44, 66).Z().d()
    lid_r = P().M(78, 65).Q(88, 63, 98, 65).Q(96, 72, 88, 72).Q(80, 72, 78, 65).Z().d()
    return body(0, B_SKY) + [DF(lid_l), DF(lid_r), bline((43, 63), (65, 64)), bline((77, 62), (99, 63)),
                             bcurve(56, 86, 76, 96, 92, 84)]

def blob_peace():
    """평온한 감은 눈"""
    return body(2, B_APRICOT) + [bcurve(45, 66, 54, 74, 63, 66), bcurve(78, 66, 87, 74, 96, 66),
                                 bcurve(64, 88, 70, 92, 77, 88), blush(44, 80, B_LPINK), blush(97, 80, B_LPINK)]

# ---- 당황 · 긴장 · 놀람
def blob_sweat():
    """물결 입 식은땀"""
    wave = P().M(54, 90).Q(58, 85, 62, 90).Q(66, 95, 70, 90).Q(74, 85, 78, 90).Q(82, 95, 86, 90).d()
    return body(4, B_SKY) + [bd(55, 68), bd(86, 68), D(wave), bline((44, 57), (58, 60)), bline((83, 60), (97, 57)),
                             A(drop(106, 52, 9), B_WHITE)]

def blob_gasp():
    """크게 벌린 입 O"""
    return body(5, B_LPINK) + [bd(54, 62), bd(87, 62), DF(ellipse(70, 89, 11, 14)), A(ellipse(70, 94, 6.5, 6), B_HPINK)]

def blob_shock():
    """깜짝 놀란 입"""
    return body(0, B_ORANGE) + [
        A(circle(54, 66, 9), B_WHITE), A(circle(87, 66, 9), B_WHITE), D(circle(54, 66, 9)), D(circle(87, 66, 9)),
        bd(54, 67, 3.2), bd(87, 67, 3.2), bcurve(44, 51, 52, 45, 62, 49), bcurve(79, 49, 88, 45, 96, 51),
        DF(ellipse(71, 92, 5.5, 7))]

def blob_starry():
    """별눈 **"""
    def asterisk(x, y, r=7.5):
        return [bline((x - r, y), (x + r, y)), bline((x - r * 0.55, y - r * 0.85), (x + r * 0.55, y + r * 0.85)),
                bline((x + r * 0.55, y - r * 0.85), (x - r * 0.55, y + r * 0.85))]
    mouth = P().M(56, 84).Q(70, 82, 85, 84).Q(82, 100, 70, 100).Q(58, 100, 56, 84).Z().d()
    return body(3, B_RED) + asterisk(54, 66) + asterisk(87, 65) + [DF(mouth), A(ellipse(70, 95, 7, 3.6), B_LPINK)]

# ---- 화남 · 삐짐 · 슬픔
def blob_angry():
    """삐딱 눈썹 화남"""
    return body(1, B_LPINK) + [bline((42, 54), (62, 62)), bline((99, 54), (79, 62)), bd(55, 69), bd(86, 69),
                               bcurve(58, 94, 70, 84, 83, 94),
                               # 화남 표시 (네 개의 휜 조각)
                               D(P().M(83, 38).Q(87, 42, 83, 46).d()), D(P().M(97, 38).Q(93, 42, 97, 46).d()),
                               D(P().M(86, 35).Q(90, 39, 94, 35).d()), D(P().M(86, 49).Q(90, 45, 94, 49).d())]

def blob_cry():
    """엉엉 눈물 ㅠ"""
    def eye(x):
        return [bline((x - 10, 62), (x + 10, 62)), bline((x - 5, 63), (x - 5, 72)), bline((x + 5, 63), (x + 5, 72))]
    mouth = P().M(60, 96).Q(70, 82, 81, 96).Q(70, 99, 60, 96).Z().d()
    return body(0, B_HPINK) + [A(tall_drop(50, 86, 5), B_TEAR), A(tall_drop(91, 86, 5), B_TEAR)] + eye(54) + eye(87) + [DF(mouth)]

def blob_pout():
    """입 삐죽 시무룩"""
    return body(4, B_LAVENDER) + [bline((45, 66), (60, 69)), bline((81, 69), (96, 66)),
                                  D(P().M(64, 92).Q(68, 86, 72, 91).Q(76, 86, 80, 92).d()),
                                  bcurve(44, 56, 52, 51, 60, 55)]

def blob_sad():
    """울상 ∩"""
    return body(2, B_RED) + [bd(55, 68), bd(86, 68), bcurve(44, 58, 52, 52, 61, 56), bcurve(80, 56, 89, 52, 97, 58),
                             bcurve(58, 96, 70, 82, 83, 96)]

def blob_sob():
    """삐죽 눈물 · 오열"""
    return body(3, B_SKY) + [
        bline((45, 60), (58, 66), (45, 71)), bline((96, 60), (83, 66), (96, 71)),
        A(drop(46, 84, 6), B_WHITE), A(drop(96, 86, 7), B_WHITE), A(drop(40, 98, 4), B_WHITE),
        D(P().M(57, 94).Q(61, 88, 65, 93).Q(69, 87, 73, 93).Q(77, 88, 81, 94).d())]

# ---- 캐릭터 · 장난
def blob_money():
    """돈눈 $$"""
    def dollar(x, y):
        return [D(P().M(x + 5, y - 6).Q(x, y - 10, x - 5, y - 6).Q(x - 7, y - 1, x, y).Q(x + 7, y + 1, x + 5, y + 6)
                  .Q(x, y + 10, x - 6, y + 6).d()), bline((x, y - 12), (x, y + 12))]
    mouth = P().M(55, 85).Q(70, 83, 86, 85).Q(82, 99, 70, 99).Q(58, 99, 55, 85).Z().d()
    return body(5, B_LAVENDER) + dollar(54, 65) + dollar(87, 64) + [DF(mouth), A(rrect(64, 85, 12, 5, 1.5), B_WHITE)]

def blob_angel():
    """천사 링"""
    # 링: 바깥 타원 + 반대 방향 안쪽 타원 → 가운데가 뚫린 고리
    cx, cy, rx, ry, k = 70, 10, 25, 7.5, 0.5523
    inner = P().M(cx + 16, cy).C(cx + 16, cy - 3.6 * k, cx + 16 * k, cy - 3.6, cx, cy - 3.6) \
        .C(cx - 16 * k, cy - 3.6, cx - 16, cy - 3.6 * k, cx - 16, cy) \
        .C(cx - 16, cy + 3.6 * k, cx - 16 * k, cy + 3.6, cx, cy + 3.6) \
        .C(cx + 16 * k, cy + 3.6, cx + 16, cy + 3.6 * k, cx + 16, cy).Z().d()
    ring = ellipse(cx, cy, rx, ry) + " " + inner
    return body(0, B_LIME) + [A(ring, B_GOLD), bcurve(45, 70, 54, 62, 63, 70), bcurve(78, 70, 87, 62, 96, 70),
                              bcurve(60, 86, 70, 96, 81, 86), blush(43, 82, B_LPINK), blush(98, 82, B_LPINK)]

def blob_devil():
    """악마 뿔"""
    horn_l = P().M(34, 50).Q(26, 28, 34, 14).Q(42, 32, 52, 34).Q(42, 40, 34, 50).Z().d()
    horn_r = P().M(106, 50).Q(114, 28, 106, 14).Q(98, 32, 88, 34).Q(98, 40, 106, 50).Z().d()
    mouth = P().M(54, 84).Q(70, 90, 88, 82).Q(84, 98, 70, 99).Q(57, 98, 54, 84).Z().d()
    return [A(horn_l, B_RED), A(horn_r, B_RED)] + body(1, B_RED) + [
        bline((44, 58), (61, 64)), bline((97, 58), (80, 64)), bd(55, 70, 4.2), bd(86, 70, 4.2), DF(mouth),
        A(poly([(62, 86), (68, 86), (65, 92)]), B_WHITE), A(poly([(75, 87), (81, 86), (78, 92)]), B_WHITE)]

def blob_shades():
    """삐뚤 선글라스"""
    tf = rot(-7, 70, 66)
    lens_l = P(tf).M(38, 58).L(64, 58).Q(64, 76, 51, 76).Q(38, 76, 38, 58).Z().d()
    lens_r = P(tf).M(77, 58).L(103, 58).Q(103, 76, 90, 76).Q(77, 76, 77, 58).Z().d()
    return body(5, B_HPINK) + [DF(lens_l), DF(lens_r), D(P(tf).M(62, 60).Q(70, 56, 79, 60).d()),
                               D(P(tf).M(36, 59).L(30, 56).d()), D(P(tf).M(105, 59).L(111, 56).d()),
                               A(P(tf).M(43, 61).L(49, 61).L(44, 68).Z().d(), B_WHITE),
                               A(P(tf).M(82, 61).L(88, 61).L(83, 68).Z().d(), B_WHITE),
                               bcurve(60, 92, 74, 97, 87, 88)]

def normalized(elements, width):
    pts = [p for e in elements for p in _points(e[1])]
    x0 = min(p[0] for p in pts); x1 = max(p[0] for p in pts)
    y0 = min(p[1] for p in pts); y1 = max(p[1] for p in pts)
    span = max(x1 - x0, y1 - y0)
    k = (100 - 2 * PAD - width) / span
    ox = 50 - (x0 + x1) / 2 * k; oy = 50 - (y0 + y1) / 2 * k
    tf = lambda x, y: (x * k + ox, y * k + oy)
    out = []
    for e in elements:
        if e[0] in ("fill", "dfill"):
            out.append((e[0], _map_d(e[1], tf)))
        elif e[0] == "accent":
            out.append(("accent", _map_d(e[1], tf), e[2]))
        else:
            out.append((e[0], _map_d(e[1], tf), width, [v * k for v in e[2]] if e[2] else None))
    return out

# 이름 = Models/DoodleSticker.swift 의 case 이름 (rawValue 와 같다). 묶음: mood 기분 · effect 효과 · deco 데코
_RAW = [
    ("mood", "smile", smile_face), ("mood", "heartEyes", heart_eyes), ("mood", "wink", wink),
    ("mood", "tongueWink", tongue_wink), ("mood", "bigGrin", big_grin), ("mood", "teary", teary),
    ("mood", "miniSmiles", mini_smiles), ("mood", "smileOK", smile_ok), ("mood", "sunnySmile", sunny_smile),
    ("mood", "happyPhone", happy_phone), ("mood", "catAwake", cat_awake), ("mood", "catSleepy", cat_sleepy),
    ("mood", "handThumb", hand_thumb), ("mood", "handV", hand_v), ("mood", "handOK", hand_ok),
    ("effect", "fxSweat", fx_sweat), ("effect", "fxExclaim", fx_exclaim), ("effect", "fxQuestion", fx_question),
    ("effect", "fxSparkleYellow", fx_sparkle_yellow), ("effect", "fxSparkleRed", fx_sparkle_red), ("effect", "fxHearts", fx_hearts),
    ("effect", "fxSigh", fx_sigh), ("effect", "fxAnger", fx_anger), ("effect", "fxShootingStars", fx_shooting_stars),
    ("effect", "fxSplash", fx_splash), ("effect", "fxNotes", fx_notes), ("effect", "fxFlowers", fx_flowers),
    ("effect", "fxBoom", fx_boom), ("effect", "fxBolts", fx_bolts), ("effect", "fxSwirls", fx_swirls),
    ("effect", "fxTangle", fx_tangle), ("effect", "fxEmphasis", fx_emphasis), ("effect", "fxBatteryLow", fx_battery_low),
    ("effect", "fxBatteryFull", fx_battery_full), ("effect", "fxFireworks", fx_fireworks),
    ("deco", "starsTrio", stars_trio), ("deco", "starsTwinkle", stars_twinkle), ("deco", "heartsRow", hearts_row),
    ("deco", "heartsScatter", hearts_scatter), ("deco", "heartsColorful", hearts_colorful), ("deco", "heartShaky", heart_shaky),
    ("deco", "flowersTrio", flowers_trio), ("deco", "leafBranch", leaf_branch), ("deco", "rainbowCloud", rainbow_cloud),
    ("deco", "moonHearts", moon_hearts), ("deco", "ribbons", ribbons), ("deco", "heartBulb", heart_bulb),
    ("deco", "clefHeart", clef_heart), ("deco", "thankYou", thank_you), ("deco", "thoughtHeart", thought_heart),
    ("deco", "thoughtTangle", thought_tangle), ("deco", "bubbleHeart", bubble_heart), ("deco", "bubbleZzz", bubble_zzz),
    ("deco", "loveLetter", love_letter), ("deco", "dropsSide", drops_side), ("deco", "dropsTall", drops_tall),
    ("deco", "bangs", bangs), ("deco", "questions", questions), ("deco", "coffeeHeart", coffee_heart),
    ("deco", "strawberryCake", strawberry_cake),
    # 블롭 표정 23종 (기쁨 · 시크 · 당황 · 슬픔 · 장난)
    ("blob", "blobSmile", blob_smile), ("blob", "blobSmirk", blob_smirk), ("blob", "blobDazed", blob_dazed),
    ("blob", "blobCalm", blob_calm), ("blob", "blobBeam", blob_beam), ("blob", "blobFlower", blob_flower),
    ("blob", "blobBlank", blob_blank), ("blob", "blobChic", blob_chic), ("blob", "blobSly", blob_sly),
    ("blob", "blobPeace", blob_peace),
    ("blob", "blobSweat", blob_sweat), ("blob", "blobGasp", blob_gasp), ("blob", "blobShock", blob_shock),
    ("blob", "blobStarry", blob_starry),
    ("blob", "blobAngry", blob_angry), ("blob", "blobCry", blob_cry), ("blob", "blobPout", blob_pout),
    ("blob", "blobSad", blob_sad), ("blob", "blobSob", blob_sob),
    ("blob", "blobMoney", blob_money), ("blob", "blobAngel", blob_angel), ("blob", "blobDevil", blob_devil),
    ("blob", "blobShades", blob_shades),
]
_WIDTH = {"effect": LINE_FX, "blob": LINE_BLOB}
DESIGNS = [(name, shelf, (lambda fn=fn, shelf=shelf: normalized(fn(), _WIDTH.get(shelf, LINE)))) for shelf, name, fn in _RAW]
