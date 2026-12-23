"""DAYCUT 종목 대표 스티커: 동작이 살아 있는 파인라인 인물 (figure.py 엔진, 100 x 100 단위).
얼굴 없음 · 작은 머리 · 긴 팔다리 · 한 가지 굵기 선. 머리카락 같은 아주 작은 면만 fill.
각 함수는 design.py 요소 목록(100 단위, 가운데 맞춤)을 돌려준다."""
from figure import *


# ---------------------------------------------------------------- 공통 소품

def blob(c, rx, ry, deg=0):
    a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    pts = []
    for k in range(48):
        t = 2 * math.pi * k / 48
        x, y = rx * math.cos(t), ry * math.sin(t)
        pts.append((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca))
    return pts


def closed(pts):
    return pts + [pts[0]]


def ponytail(sc, body, back=180, fall=40, length=8.5, width=1.9):
    """머리 뒤쪽(back 방향)에 붙어 fall 만큼 아래로 흘러내리는 포니테일 (면)"""
    c = body.head_c
    root = polar(c, back - 35 if 90 < back % 360 < 270 else back + 35, HEAD_R * 0.92)
    d = back + (fall if 90 < back % 360 < 270 else -fall)
    mid = polar(polar(root, back, length * 0.5), d, length * 0.2)
    tip = polar(root, d, length)
    sc.fill(taper([root, mid, tip], width, 0.25), occlude=False)


def bun(sc, body, deg=-90, r=1.9):
    sc.fill(blob(polar(body.head_c, deg, HEAD_R + r * 0.5), r, r), occlude=False)


def shoulders(body, spread=4.2):
    """정면 · 비스듬한 자세의 두 어깨 (왼쪽, 오른쪽)"""
    top = polar(body.top, body.spine + 180, 2.2)
    return polar(top, body.spine - 90, spread), polar(top, body.spine + 90, spread)


def hips(body, spread=2.8):
    return polar(body.pelvis, body.spine - 90, spread), polar(body.pelvis, body.spine + 90, spread)


def ball(sc, c, r, seams=()):
    """공 윤곽 + 무늬 선 (뒤 선은 덮는다)"""
    pts = circle_pts(c, r)
    sc.part(pts, [pts])
    for s in seams:
        sc.line(s)


def racket(sc, grip, deg, length=17, head=(6.2, 4.6), strings=2):
    """손잡이 끝(grip)에서 deg 방향으로 뻗은 라켓 (테 + 줄 몇 가닥)"""
    neck = polar(grip, deg, length - head[0] * 2)
    c = polar(grip, deg, length - head[0])
    oval = blob(c, head[0], head[1], deg)
    sc.part(oval, [closed(oval)])
    sc.line([grip, neck], smooth=False)
    for k in range(strings):
        off = (k - (strings - 1) / 2) * head[1] * 0.75
        a = polar(c, deg + 90, off)
        half = head[0] * math.sqrt(max(0.05, 1 - (off / head[1]) ** 2)) * 0.8
        sc.line([polar(a, deg, -half), polar(a, deg, half)], smooth=False)
    return c


def paddle(sc, grip, deg, r=4.2, handle=4.6):
    c = polar(grip, deg, handle + r)
    pts = circle_pts(c, r)
    sc.part(pts, [pts])
    sc.line([grip, polar(grip, deg, handle + 0.4)], smooth=False)
    return c


def ground(sc, x0, x1, y):
    sc.line([(x0, y), (x1, y)], smooth=False)


# ---------------------------------------------------------------- 발레

def ballet():
    """한 팔을 위로 둥글게 든 채 포인트로 선 발레리나 + 옆으로 뻗은 다리 + 튜튜 곡선"""
    sc = Scene()
    b = Body((50, 52), spine=-92, spine_bend=-1.0, neck=-95)
    sl, sr = shoulders(b)
    hl, hr = polar(b.pelvis, 180, 2.4), polar(b.pelvis, 0, 2.4)
    stand = b.leg(94, 90, 88, hip=hl, foot=7.5)
    tendu = b.leg(28, 22, 20, hip=hr, foot=7.0)
    raised = b.arm(-62, -128, -150, shoulder=sr, upper=13.5, fore=12.5)
    open_arm = b.arm(176, 158, 150, shoulder=sl, upper=13.5, fore=12.5)

    def tutu(sc):
        c = (b.pelvis[0], b.pelvis[1] + 1.0)
        sc.line([(c[0] - 14, c[1] + 2.8), (c[0], c[1] + 0.6), (c[0] + 14, c[1] + 2.8)])

    draw_body(sc, b, arms_far=[open_arm], legs_far=[stand], legs_near=[tendu], arms_near=[raised], extras_mid=tutu)
    sc.cut(polar(b.top, 0, 4.5), 2.6)
    return sc.elements()


# ---------------------------------------------------------------- 러닝

def running():
    """바람을 가르는 옆모습 러너: 앞으로 기운 몸 · 크게 벌린 보폭 · 팔 치기 · 날리는 포니테일"""
    sc = Scene()
    b = Body((48, 50), spine=-72, spine_bend=1.0, neck=-66)
    back_leg = b.leg(128, 172, 208, foot=6.5)
    front_leg = b.leg(26, 100, 12, foot=6.8)
    back_arm = b.arm(48, -36, -44, upper=13, fore=12)
    front_arm = b.arm(130, 212, 216, upper=13, fore=11.5)
    draw_body(sc, b, arms_far=[back_arm], legs_far=[back_leg], legs_near=[front_leg], arms_near=[front_arm])
    for y, x0, l in [(30, 12, 9), (39, 8, 11), (48, 13, 7)]:
        sc.line([(x0, y), (x0 + l, y)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 걷기

def walking():
    """양팔을 앞뒤로 크게 흔들며 성큼성큼 걷는 옆모습"""
    sc = Scene()
    b = Body((50, 50), spine=-84, neck=-82)
    back_leg = b.leg(118, 98, 28, foot=6.6)
    front_leg = b.leg(66, 92, -6, foot=6.8)
    back_arm = b.arm(132, 112, 108, upper=13.5, fore=12.5)
    front_arm = b.arm(52, 8, 0, upper=13.5, fore=12.0)
    draw_body(sc, b, arms_far=[back_arm], legs_far=[back_leg], legs_near=[front_leg], arms_near=[front_arm])
    return sc.elements()


# ---------------------------------------------------------------- 테니스

def tennis():
    """토스한 공을 향해 한 팔을 올리고 라켓 팔은 등 뒤로 활짝 뻗은 서브 자세 — 라켓은 몸 바깥에"""
    sc = Scene()
    b = Body((50, 58), spine=-96, neck=-100)
    toss = b.arm(-66, -76, -80, upper=14, fore=13)
    hit = b.arm(-172, -128, -112, upper=13.5, fore=12.5)
    front_leg = b.leg(76, 106, 4, foot=6.8)
    back_leg = b.leg(114, 90, 36, foot=6.5)
    draw_body(sc, b, arms_far=[toss], legs_far=[back_leg], legs_near=[front_leg], arms_near=[hit])
    racket(sc, hit[3], -112, length=20, head=(6.6, 4.8), strings=3)
    ball(sc, polar(toss[3], -76, 8), 2.4)
    return sc.elements()


# ---------------------------------------------------------------- 배드민턴

def badminton():
    """공중에서 몸을 젖혀 내리치는 점프 스매시 + 셔틀콕"""
    sc = Scene()
    b = Body((50, 54), spine=-104, spine_bend=-1.5, neck=-100)
    hit = b.arm(-128, -82, -88, upper=13.5, fore=12.5)
    reach = b.arm(-20, -40, -44, upper=13.5, fore=12)
    knee_up = b.leg(52, 128, 30, foot=6.3)
    trail = b.leg(116, 150, 120, foot=6.3)
    draw_body(sc, b, arms_far=[reach], legs_far=[trail], legs_near=[knee_up])
    racket(sc, hit[3], -100, length=19, head=(5.8, 4.2), strings=2)
    sc.capsule(hit, ARM_W, start="round")
    # 셔틀콕: 코르크(작은 원) + 깃 (부채꼴 세 줄)
    cork = polar(reach[3], -60, 11)
    ball(sc, cork, 1.6)
    for d in (-28, 0, 28):
        sc.line([polar(cork, -150 + d * 0.4, 1.6), polar(cork, -150 + d, 7.5)], smooth=False)
    sc.line(arc_pts(cork, 7.5, -178, -122), smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 탁구

def table_tennis():
    """무릎을 굽혀 낮게 자세를 잡고 라켓을 앞으로 든 스탠스 + 공"""
    sc = Scene()
    b = Body((48, 58), spine=-58, spine_bend=1.2, neck=-48)
    near_leg = b.leg(48, 112, 8, thigh=20, shin=20, foot=6.3)
    far_leg = b.leg(128, 80, 172, thigh=20, shin=20, foot=6.3)
    free = b.arm(112, 38, 30, upper=12.5, fore=11.5)
    hit = b.arm(62, -16, -24, upper=12.5, fore=11.5)
    draw_body(sc, b, arms_far=[free], legs_far=[far_leg], legs_near=[near_leg])
    paddle(sc, hit[2], -42, r=4.4, handle=3.8)
    sc.capsule(hit, ARM_W, start="round")
    ball(sc, polar(hit[2], -20, 17), 1.9)
    return sc.elements()


# ---------------------------------------------------------------- 헬스

def gym():
    """무릎을 살짝 굽히고 두 팔을 곧게 뻗어 케틀벨을 가슴 높이까지 휘두른 스윙 (옆모습)"""
    sc = Scene()
    b = Body((44, 54), spine=-80, neck=-76)
    legs = [b.leg(84, 104, 2, foot=6.6, hip=polar(b.hip, -90, 0.3)), b.leg(82, 102, 0, foot=6.6)]
    shoulder = polar(b.top, b.spine + 180, 3.4)
    hands = polar(shoulder, 2, 25)
    arms = [arm_to(shoulder, polar(hands, 180, 0.8), bend=1, hand_deg=2, upper=13.5, fore=12.5),
            arm_to(shoulder, hands, bend=1, hand_deg=2, upper=13.5, fore=12.5)]
    draw_body(sc, b, arms_far=[arms[0]], legs_far=[legs[0]], legs_near=[legs[1]], arms_near=[arms[1]])
    # 케틀벨: 손에 걸린 손잡이 고리 + 앞쪽 둥근 몸통
    grip = arms[1][3]
    bell_c = polar(grip, 2, 11.5)
    bell = circle_pts(bell_c, 6.0)
    sc.part(bell, [arc_pts(bell_c, 6.0, -150, 150)])
    sc.line([polar(bell_c, -150, 6.0), (grip[0] + 0.5, grip[1] - 4.2), (grip[0] - 1.6, grip[1]), (grip[0] + 0.5, grip[1] + 4.2), polar(bell_c, 150, 6.0)])
    return sc.elements()


# ---------------------------------------------------------------- 필라테스

def pilates():
    """매트 위 티저: 앉은 뼈로 균형을 잡고 다리와 팔을 나란히 사선으로 뻗은 V 자세"""
    sc = Scene()
    b = Body((50, 64), spine=-128, spine_bend=-1.0, neck=-120)
    legs = [b.leg(-38, -38, -40, foot=6.0, hip=polar(b.hip, 90, 0.2)), b.leg(-35, -36, -38, foot=6.0)]
    arms = [b.arm(-32, -36, -36, upper=13.5, fore=12.5), b.arm(-28, -33, -33, upper=13.5, fore=12.5)]
    draw_body(sc, b, arms_far=[arms[0]], legs_far=[legs[0]], legs_near=[legs[1]], arms_near=[arms[1]])
    y = b.pelvis[1] + 5.2
    sc.line([(b.pelvis[0] - 26, y), (b.pelvis[0] + 22, y)], smooth=False)
    roll = circle_pts((b.pelvis[0] + 25, y - 2.4), 2.4)
    sc.line(roll, smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 요가

def yoga():
    """한 발로 서서 뒤로 든 발을 잡고 다른 팔을 앞으로 뻗은 댄서 자세 + 매트"""
    sc = Scene()
    b = Body((50, 50), spine=-50, spine_bend=1.4, neck=-40)
    stand = b.leg(92, 90, 0, foot=6.8)
    lifted = b.leg(196, -64, -40, thigh=21, shin=20, foot=5.8)
    ankle = lifted[2]
    hold = arm_to(polar(b.top, b.spine + 180, 3.4), polar(ankle, 20, 1.2), bend=-1, hand_deg=-30, upper=13.5, fore=13)
    reach = b.arm(-18, -22, -24, upper=13.5, fore=12.5)
    draw_body(sc, b, arms_far=[hold], legs_far=[lifted], legs_near=[stand], arms_near=[reach])
    y = stand[3][1] + 1.6
    sc.line([(stand[3][0] - 22, y), (stand[3][0] + 14, y)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 수영

def swimming():
    """물결 위로 한 팔을 앞으로 뻗고 다른 팔을 높이 돌리는 자유형 (몸 아래쪽은 물에 잠긴다)"""
    sc = Scene()
    b = Body((36, 58), spine=-6, neck=-14)
    reach = b.arm(-2, 2, 4, upper=14, fore=13)
    recover = b.arm(-104, -40, -10, upper=13.5, fore=12.5)
    legs = [b.leg(178, 186, 186, foot=5.5), b.leg(172, 174, 176, foot=5.5, hip=polar(b.hip, -90, 0.3))]
    draw_body(sc, b, arms_far=[reach], legs_far=[legs[0]], legs_near=[legs[1]], arms_near=[recover])
    y = b.pelvis[1] - 0.6
    x0, x1 = legs[1][3][0] - 2, reach[3][0] + 4
    w1 = wave_pts(x0, x1, y, 1.2, 10)
    sc.occlude(w1 + [(x1, 120), (x0, 120)], margin=S * 0.9)
    sc.line(w1, smooth=False)
    sc.line(wave_pts(x0 + 8, x1 - 8, y + 6.5, 1.1, 10, 1.4), smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 등산

def hiking():
    """배낭을 메고 스틱을 짚으며 비탈을 오르는 옆모습"""
    sc = Scene()
    b = Body((48, 54), spine=-66, spine_bend=1.0, neck=-58)
    up_leg = b.leg(30, 104, -18, thigh=20, shin=20, foot=6.4)
    back_leg = b.leg(108, 122, 0, thigh=20, shin=20, foot=6.4)
    pole_arm = b.arm(70, 16, 20, upper=13, fore=11.5)
    back_arm = b.arm(118, 92, 92, upper=13, fore=11.5)

    def pack(sc):
        c = polar(polar(b.top, b.spine + 180, 11), b.spine - 90, 5.6)
        pts = blob(c, 9.5, 5.2, b.spine)
        sc.part(pts, [closed(pts)])
        sc.line([polar(c, b.spine, -3), polar(c, b.spine, 4)], smooth=False)

    draw_body(sc, b, arms_far=[back_arm], legs_far=[back_leg], legs_near=[up_leg], extras_back=pack)
    sc.capsule(pole_arm, ARM_W, start="round")
    sc.line([polar(pole_arm[2], -80, 3.0), polar(pole_arm[2], 96, 30)], smooth=False)
    # 비탈
    sc.line([(back_leg[3][0] - 14, back_leg[3][1] + 4.0), (up_leg[3][0] + 14, up_leg[3][1] - 6.0)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 사이클

def cycling():
    """앞으로 숙인 에어로 자세 + 단순한 두 바퀴"""
    sc = Scene()
    rear, front, bb = (22, 74), (80, 74), (46, 75)
    seat, head = (39, 52), (71, 51)
    crank = 6.2
    p_near, p_far = polar(bb, 35, crank), polar(bb, 215, crank)
    hip = (seat[0] + 1.0, seat[1] - 2.0)
    b = Body(hip, spine=-14, spine_bend=-0.8, neck=-8)
    far_leg = leg_to(b.hip, polar(p_far, -150, 2.0), bend=-1, foot_deg=20, thigh=22, shin=21)
    near_leg = leg_to(b.hip, polar(p_near, -150, 2.0), bend=-1, foot_deg=10, thigh=22, shin=21)
    bar = (head[0] + 3.5, head[1] + 2.0)
    arm = arm_to(polar(b.top, b.spine + 180, 3.4), bar, bend=1, hand_deg=60, upper=12.5, fore=11.5)

    for c in (rear, front):
        sc.part(None, [circle_pts(c, 15)])
    frame = [[rear, bb], [bb, seat], [seat, rear], [bb, head], [seat, head], [head, front]]
    for f in frame:
        sc.line(f, smooth=False)
    sc.line([(seat[0] - 4, seat[1] - 0.6), (seat[0] + 3.5, seat[1] - 0.6)], smooth=False)
    sc.line(catmull([head, (head[0] + 3.5, head[1] - 0.6), (head[0] + 5.0, head[1] + 3.0), (head[0] + 2.6, head[1] + 4.8)]), smooth=False)
    sc.capsule(far_leg, LEG_W, start="open")
    sc.capsule(b.torso_joints, TORSO_W, start="open", end="round")
    sc.capsule(near_leg, LEG_W, start="open")
    sc.capsule([b.top, b.neck_top], NECK_W, start="open", end="open", occlude=False)
    sc.head(b.head_c, HEAD_R)
    sc.capsule(arm, ARM_W, start="round")
    sc.line([p_near, p_far], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 축구

def soccer():
    """디딤발을 딛고 차는 발을 앞으로 휘두른 킥 + 공"""
    sc = Scene()
    b = Body((50, 50), spine=-100, spine_bend=-1.0, neck=-92)
    plant = b.leg(98, 84, 6, foot=6.6)
    kick = b.leg(40, 20, 8, foot=6.6)
    arms = [b.arm(-150, -170, -175, upper=13, fore=12), b.arm(30, 60, 64, upper=13, fore=12)]
    draw_body(sc, b, arms_far=[arms[1]], legs_far=[plant], legs_near=[kick], arms_near=[arms[0]])
    c = polar(kick[3], 0, 7.5)
    r = 5.6
    ball(sc, c, r, seams=[[polar(c, -90, r), polar(c, -30, 1.6), polar(c, 40, r)],
                          [polar(c, -30, 1.6), polar(c, 150, r * 0.45), polar(c, 200, r)]])
    for k, (dy, l) in enumerate([(-4, 6), (0, 8), (4, 6)]):
        sc.line([(c[0] + r + 2.2, c[1] + dy), (c[0] + r + 2.2 + l, c[1] + dy)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 복싱

def glove(sc, wrist, deg, r=3.4):
    c = polar(wrist, deg, r * 1.05)
    pts = blob(c, r * 1.25, r, deg)
    sc.part(pts, [closed(pts)])
    sc.line([polar(wrist, deg + 90, r * 0.85), polar(wrist, deg - 90, r * 0.85)], smooth=False)


def boxing():
    """앞손을 곧게 뻗은 잽 + 턱을 지키는 뒷손 · 무릎을 굽힌 스탠스"""
    sc = Scene()
    b = Body((48, 56), spine=-78, spine_bend=0.6, neck=-72)
    guard = b.arm(110, -66, -66, upper=12.5, fore=11)
    jab = b.arm(-6, -4, -4, upper=13.5, fore=12.5)
    front_leg = b.leg(66, 104, 4, foot=6.5)
    back_leg = b.leg(120, 98, 24, foot=6.3)
    draw_body(sc, b, arms_far=[], legs_far=[back_leg], legs_near=[front_leg])
    sc.capsule(guard[:3], ARM_W[:-1] + [(1, 1.0)], start="round")
    glove(sc, guard[2], -66, 3.2)
    sc.capsule(jab[:3], ARM_W[:-1] + [(1, 1.0)], start="round")
    glove(sc, jab[2], -4, 3.4)
    return sc.elements()


# ---------------------------------------------------------------- 농구

def basketball_player():
    """한 손으로 공을 높이 든 레이업 (한쪽 무릎을 끌어올린 점프) — 공 든 팔은 머리 옆으로"""
    sc = Scene()
    b = Body((50, 56), spine=-84, neck=-86)
    sl, sr = shoulders(b, 4.2)
    shoot = b.arm(-58, -72, -76, shoulder=sr, upper=14, fore=13)
    other = b.arm(140, 104, 100, shoulder=sl, upper=13, fore=12)
    knee = b.leg(-4, 96, 46, thigh=21, shin=20, foot=6.2)
    trail = b.leg(100, 106, 66, foot=6.2)
    draw_body(sc, b, arms_far=[other], legs_far=[trail], legs_near=[knee], legs_front=True)
    sc.capsule(shoot, ARM_W, start="round")
    r = 5.4
    c = polar(shoot[3], -76, r)
    ball(sc, c, r, seams=[[polar(c, -90, r), polar(c, 90, r)], [polar(c, 180, r), polar(c, 0, r)],
                          arc_pts(polar(c, 180, r * 1.25), r * 0.85, -62, 62), arc_pts(polar(c, 0, r * 1.25), r * 0.85, 118, 242)])
    return sc.elements()


# ---------------------------------------------------------------- 골프

def golfer():
    """스윙을 끝내고 클럽을 어깨 뒤로 넘긴 피니시 (정면): 손은 왼쪽 머리 위, 샤프트는 목 뒤로 비스듬히,
    뒷발은 발끝으로 서고 무릎이 목표 쪽을 향한다"""
    sc = Scene()
    b = Body((50, 54), spine=-94, neck=-98)
    sl, sr = shoulders(b, 4.2)
    hl, hr = hips(b, 2.8)
    hands = (b.head_c[0] - 8.5, b.head_c[1] + 3.5)
    # 클럽 (몸 뒤): 손에서 오른쪽 아래로, 끝에 헤드
    tip = polar(hands, 24, 40)
    sc.line([hands, tip], smooth=False)
    sc.line([polar(tip, -150, 0.5), polar(tip, 30, 2.6), polar(tip, 80, 4.6)])
    lead = b.leg(96, 88, 176, hip=hl, foot=6.5)
    trail = leg_to(hr, (b.pelvis[0] - 3.0, b.pelvis[1] + 38), bend=-1, foot_deg=62, thigh=21, shin=20, foot=6.0)
    arm_far = arm_to(sr, polar(hands, 0, 1.6), bend=1, hand_deg=-150, upper=14, fore=13)
    arm_near = arm_to(sl, hands, bend=-1, hand_deg=-150, upper=14, fore=13)
    draw_body(sc, b, arms_far=[arm_far], legs_far=[trail], legs_near=[lead], arms_near=[arm_near])
    return sc.elements()


# ---------------------------------------------------------------- 피클볼

def pickleball():
    """무릎을 낮추고 패들을 앞으로 내민 딩크 자세 + 구멍 난 공"""
    sc = Scene()
    b = Body((48, 58), spine=-70, spine_bend=1.0, neck=-62)
    near_leg = b.leg(44, 108, 4, thigh=20, shin=20, foot=6.4)
    far_leg = b.leg(122, 84, 170, thigh=20, shin=20, foot=6.2)
    free = b.arm(130, 70, 70, upper=12.5, fore=11.5)
    hit = b.arm(70, 16, 0, upper=12.5, fore=11.5)
    draw_body(sc, b, arms_far=[free], legs_far=[far_leg], legs_near=[near_leg])
    pc = polar(hit[2], -16, 3.5 + 5.2)
    pts = blob(pc, 5.2, 4.4, -16)
    sc.part(pts, [closed(pts)])
    sc.line([hit[2], polar(hit[2], -16, 3.6)], smooth=False)
    sc.capsule(hit, ARM_W, start="round")
    c = polar(pc, -40, 13)
    ball(sc, c, 2.6)
    for d in (0, 120, 240):
        sc.fill(circle_pts(polar(c, d - 30, 1.1), 0.45), occlude=False)
    return sc.elements()


# ---------------------------------------------------------------- 홈트

def home_workout():
    """매트 위 팔굽혀펴기 (몸을 곧게 편 플랭크)"""
    sc = Scene()
    b = Body((44, 54), spine=-14, spine_bend=-0.6, neck=-10)
    legs = [b.leg(166, 168, 128, thigh=21, shin=21, foot=5.6, hip=polar(b.hip, -90, 0.3)), b.leg(167, 169, 130, thigh=21, shin=21, foot=5.6)]
    floor = legs[1][3][1] + 1.6
    hand = (b.top[0] + 2.0, floor - 0.6)
    arms = [arm_to(polar(b.top, b.spine + 180, 3.4), polar(hand, 0, 2.5), bend=1, hand_deg=0, upper=13, fore=12.5),
            arm_to(polar(b.top, b.spine + 180, 3.4), hand, bend=1, hand_deg=0, upper=13, fore=12.5)]
    draw_body(sc, b, arms_far=[arms[0]], legs_far=[legs[0]], legs_near=[legs[1]], arms_near=[arms[1]])
    sc.line([(legs[1][3][0] - 6, floor), (hand[0] + 12, floor)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 클라이밍

def climbing():
    """등을 보이며 벽을 오르는 클라이머: 두 팔을 Y 로 뻗어 홀드를 잡고 한쪽 무릎을 접어 올린 자세 + 로프 한 줄"""
    sc = Scene()
    b = Body((50, 58), spine=-84, neck=-86)
    sl, sr = shoulders(b, 4.2)
    hl, hr = hips(b, 2.8)
    hold_l, hold_r = (b.top[0] - 15, b.top[1] - 20), (b.top[0] + 11, b.top[1] - 26)
    foot_hold_r = (b.pelvis[0] + 15, b.pelvis[1] + 9)
    foot_hold_l = (b.pelvis[0] - 9, b.pelvis[1] + 36)
    for h in (hold_l, hold_r, foot_hold_r, foot_hold_l, (b.pelvis[0] - 20, b.pelvis[1] + 4)):
        pts = blob(polar(h, -90, 2.2), 2.8, 2.0, -15)
        sc.part(pts, [closed(pts)])
    sc.line([polar(b.pelvis, 90, 3.0), (b.pelvis[0] + 2, b.pelvis[1] + 20), (b.pelvis[0] + 5, b.pelvis[1] + 42)])
    arm_l = arm_to(sl, hold_l, bend=-1, hand_deg=-120, upper=14, fore=13)
    arm_r = arm_to(sr, hold_r, bend=1, hand_deg=-70, upper=14, fore=13)
    leg_r = leg_to(hr, foot_hold_r, bend=-1, foot_deg=10, thigh=21, shin=20, foot=5.5)
    leg_l = leg_to(hl, foot_hold_l, bend=1, foot_deg=170, thigh=21, shin=20, foot=5.5)
    draw_body(sc, b, arms_far=[], legs_far=[leg_l], legs_near=[leg_r], arms_near=[arm_l, arm_r])
    return sc.elements()


# ---------------------------------------------------------------- 크로스핏

def crossfit():
    """바벨을 머리 위로 든 오버헤드 스쿼트 (정면) — 원판 선은 살짝 끊는다"""
    sc = Scene()
    b = Body((50, 62), spine=-90, spine_bend=0, neck=-90)
    sl, sr = shoulders(b, 4.2)
    hl, hr = hips(b, 3.0)
    gl, gr = polar(b.top, -90, 21), polar(b.top, -90, 21)
    gl, gr = (b.top[0] - 15, b.top[1] - 19), (b.top[0] + 15, b.top[1] - 19)
    arm_l = arm_to(sl, gl, bend=1, hand_deg=-100, upper=13, fore=12)
    arm_r = arm_to(sr, gr, bend=-1, hand_deg=-80, upper=13, fore=12)
    leg_l = leg_to(hl, (b.pelvis[0] - 13, b.pelvis[1] + 20), bend=1, foot_deg=200, thigh=19, shin=19, foot=5.2)
    leg_r = leg_to(hr, (b.pelvis[0] + 13, b.pelvis[1] + 20), bend=-1, foot_deg=-20, thigh=19, shin=19, foot=5.2)
    bar_y = gl[1]
    draw_body(sc, b, arms_far=[arm_l, arm_r], legs_far=[leg_l], legs_near=[leg_r])
    sc.line([(b.top[0] - 36, bar_y), (b.top[0] + 36, bar_y)], smooth=False)
    for side in (-1, 1):
        for k, (dx, h) in enumerate([(25, 11), (29.5, 8)]):
            x = b.top[0] + side * dx
            pts = [(x - 1.8, bar_y - h), (x + 1.8, bar_y - h), (x + 1.8, bar_y + h), (x - 1.8, bar_y + h)]
            sc.part(pts, [closed(pts)])
        sc.cut((b.top[0] + side * 25 + side * 1.8, bar_y + 6), 2.6)
    return sc.elements()


# ---------------------------------------------------------------- 하이록스

def hyrox():
    """몸을 깊게 숙이고 원판 실은 썰매를 미는 슬레드 푸시"""
    sc = Scene()
    b = Body((40, 52), spine=-28, spine_bend=1.4, neck=-20)
    drive = b.leg(118, 160, 168, thigh=21, shin=21, foot=6.0)
    step = b.leg(64, 114, 0, thigh=21, shin=20, foot=6.4)
    floor = max(drive[3][1], step[3][1]) + 1.6
    pole_top = (b.top[0] + 22, b.top[1] - 2)
    arms = [arm_to(polar(b.top, b.spine + 180, 3.4), polar(pole_top, 90, 2.5), bend=1, hand_deg=-20, upper=13, fore=12.5),
            arm_to(polar(b.top, b.spine + 180, 3.4), pole_top, bend=1, hand_deg=-20, upper=13, fore=12.5)]
    # 썰매
    sx = pole_top[0] + 1.5
    sc.line([(sx - 1, pole_top[1] - 1), (sx + 5, floor - 6)], smooth=False)
    base = [(sx + 2, floor - 6.5), (sx + 26, floor - 6.5), (sx + 27, floor - 1.5), (sx + 1, floor - 1.5)]
    sc.part(base, [closed(base)])
    plate = circle_pts((sx + 15, floor - 13), 6.4)
    sc.part(plate, [plate])
    sc.line(circle_pts((sx + 15, floor - 13), 1.6), smooth=False)
    draw_body(sc, b, arms_far=[arms[0]], legs_far=[drive], legs_near=[step], arms_near=[arms[1]])
    sc.line([(drive[3][0] - 8, floor), (sx + 32, floor)], smooth=False)
    for y, l in ((b.top[1] + 2, 8), (b.top[1] + 8, 11)):
        sc.line([(drive[3][0] - 10 - l, y), (drive[3][0] - 10, y)], smooth=False)
    return sc.elements()


# ---------------------------------------------------------------- 기타 (움직임)

def move():
    """팔다리를 활짝 벌리고 뛰어오른 점프 + 작은 반짝 선"""
    sc = Scene()
    b = Body((50, 54), spine=-90, spine_bend=0, neck=-92)
    sl, sr = shoulders(b, 4.2)
    hl, hr = hips(b, 2.8)
    arm_l = b.arm(-140, -118, -110, shoulder=sl, upper=13.5, fore=12.5)
    arm_r = b.arm(-40, -62, -70, shoulder=sr, upper=13.5, fore=12.5)
    leg_l = b.leg(118, 98, 150, hip=hl, foot=6.0)
    leg_r = b.leg(62, 82, 30, hip=hr, foot=6.0)
    draw_body(sc, b, arms_far=[arm_l, arm_r], legs_far=[leg_l], legs_near=[leg_r])
    for hand, d in ((arm_l[3], -130), (arm_r[3], -50)):
        for k in (-22, 0, 22):
            sc.line([polar(hand, d + k, 4.0), polar(hand, d + k, 7.5)], smooth=False)
    return sc.elements()


ITEMS = [
    ("tennis", tennis), ("badminton", badminton), ("tableTennis", table_tennis), ("running", running),
    ("gym", gym), ("pilates", pilates), ("yoga", yoga), ("swimming", swimming),
    ("hiking", hiking), ("cycling", cycling), ("soccer", soccer), ("boxing", boxing),
    ("basketballPlayer", basketball_player), ("golfer", golfer), ("ballet", ballet), ("pickleball", pickleball),
    ("walking", walking), ("homeWorkout", home_workout), ("climbing", climbing), ("crossfit", crossfit),
    ("hyrox", hyrox), ("other", move),
]
