"""DAYCUT sport sticker designs: one source for the SVG preview and the generated Swift.
Coordinates: 140 x 140 units, y down. Every element = (path d, fill, stroke, width, dash)."""
import math

K = 0.5523
INK = "2B2D35"; OFF = "FAF9F6"; CREAM = "F1ECE3"; STONE = "C9C3B8"

def f(v): 
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

class P:
    """path builder with an optional rotation applied to every point"""
    def __init__(self, rot=None):
        self.cmds = []; self.rot = rot
    def t(self, x, y):
        if not self.rot: return (x, y)
        deg, cx, cy = self.rot; a = math.radians(deg)
        dx, dy = x - cx, y - cy
        return (cx + dx*math.cos(a) - dy*math.sin(a), cy + dx*math.sin(a) + dy*math.cos(a))
    def M(self, x, y): self.cmds.append(("M", [self.t(x, y)])); return self
    def L(self, x, y): self.cmds.append(("L", [self.t(x, y)])); return self
    def Q(self, cx, cy, x, y): self.cmds.append(("Q", [self.t(cx, cy), self.t(x, y)])); return self
    def C(self, c1x, c1y, c2x, c2y, x, y): self.cmds.append(("C", [self.t(c1x, c1y), self.t(c2x, c2y), self.t(x, y)])); return self
    def Z(self): self.cmds.append(("Z", [])); return self
    def d(self):
        return " ".join(c + (" " + " ".join(f"{f(x)} {f(y)}" for x, y in pts) if pts else "") for c, pts in self.cmds)

def ellipse(cx, cy, rx, ry, rot=None):
    p = P(rot); kx, ky = rx*K, ry*K
    p.M(cx+rx, cy).C(cx+rx, cy+ky, cx+kx, cy+ry, cx, cy+ry).C(cx-kx, cy+ry, cx-rx, cy+ky, cx-rx, cy)
    p.C(cx-rx, cy-ky, cx-kx, cy-ry, cx, cy-ry).C(cx+kx, cy-ry, cx+rx, cy-ky, cx+rx, cy).Z()
    return p.d()

def circle(cx, cy, r, rot=None): return ellipse(cx, cy, r, r, rot)

def rrect(x, y, w, h, r, rot=None):
    p = P(rot); k = r*K
    p.M(x+r, y).L(x+w-r, y).C(x+w-r+k, y, x+w, y+r-k, x+w, y+r).L(x+w, y+h-r).C(x+w, y+h-r+k, x+w-r+k, y+h, x+w-r, y+h)
    p.L(x+r, y+h).C(x+r-k, y+h, x, y+h-r+k, x, y+h-r).L(x, y+r).C(x, y+r-k, x+r-k, y, x+r, y).Z()
    return p.d()

def poly(pts, closed=True, rot=None):
    p = P(rot); p.M(*pts[0])
    for q in pts[1:]: p.L(*q)
    if closed: p.Z()
    return p.d()

def wave(x0, x1, y, amp, period):
    p = P(); p.M(x0, y); half = period/2; n = int(round((x1-x0)/half))
    for i in range(n):
        sign = -1 if i % 2 == 0 else 1
        p.Q(x0 + half*(i+0.5), y + sign*2*amp, x0 + half*(i+1), y)
    return p.d()

def leaf(base, tip, width):
    (bx, by), (tx, ty) = base, tip
    mx, my = (bx+tx)/2, (by+ty)/2; L = math.hypot(tx-bx, ty-by); nx, ny = -(ty-by)/L, (tx-bx)/L
    return P().M(bx, by).Q(mx+nx*width, my+ny*width, tx, ty).Q(mx-nx*width, my-ny*width, bx, by).Z().d()

def regular(cx, cy, r, sides, rot):
    return poly([(cx + r*math.cos(rot + i*2*math.pi/sides), cy + r*math.sin(rot + i*2*math.pi/sides)) for i in range(sides)])

def burst(cx, cy, outer, inner, n, rot=-math.pi/2):
    return poly([(cx + (outer if i % 2 == 0 else inner)*math.cos(rot + i*math.pi/n), cy + (outer if i % 2 == 0 else inner)*math.sin(rot + i*math.pi/n)) for i in range(2*n)])

def sparkle(cx, cy, r):
    c = r*0.18
    return P().M(cx, cy-r).Q(cx+c, cy-c, cx+r, cy).Q(cx+c, cy+c, cx, cy+r).Q(cx-c, cy+c, cx-r, cy).Q(cx-c, cy-c, cx, cy-r).Z().d()

def fill(d, color): return (d, color, None, 0, None)
def line(d, color, w, dash=None): return (d, None, color, w, dash)
def shape(d, fillc, strokec, w): return (d, fillc, strokec, w, None)

# ---------------------------------------------------------------- designs

def tennis():
    G = "1F513F"; rot = (-35, 54, 50)
    els = [
        fill(poly([(44, 82), (64, 82), (58, 100), (50, 100)], rot=rot), G),
        fill(rrect(48, 96, 12, 40, 5, rot), G),
        fill(rrect(47, 110, 14, 24, 5, rot), "EDE6D6"),
        line(poly([(47, 116), (61, 112)], False, rot), G, 1.6),
        line(poly([(47, 124), (61, 120)], False, rot), G, 1.6),
        fill(ellipse(54, 50, 30, 38, rot), "F4F1E8"),
    ]
    for k in range(-3, 4):
        x = 54 + k*7.5; h = 34*math.sqrt(max(0, 1 - ((x-54)/26)**2))
        els.append(line(poly([(x, 50-h), (x, 50+h)], False, rot), "A9B9AD", 1.6))
        y = 50 + k*9; w = 26*math.sqrt(max(0, 1 - ((y-50)/34)**2))
        els.append(line(poly([(54-w, y), (54+w, y)], False, rot), "A9B9AD", 1.6))
    els += [
        line(ellipse(54, 50, 30, 38, rot), G, 8),
        fill(circle(108, 44, 19), "D4EC47"),
        line(P().M(96, 30).Q(106, 44, 96, 58).d(), OFF, 2.8),
        line(P().M(120, 30).Q(110, 44, 120, 58).d(), OFF, 2.8),
    ]
    return els

def running():
    T = "E86A4A"
    upper = P().M(36, 96).L(36, 62).C(36, 52, 44, 46, 52, 48).L(64, 52).C(68, 60, 76, 64, 86, 66).L(106, 70) \
        .C(120, 73, 128, 80, 128, 90).L(128, 96).Z().d()
    return [
        line(poly([(6, 60), (24, 60)], False), T, 5),
        line(poly([(12, 74), (28, 74)], False), T, 5),
        line(poly([(4, 88), (24, 88)], False), T, 5),
        shape(upper, OFF, INK, 2.2),
        fill(P().M(52, 48).C(54, 40, 62, 38, 66, 43).L(64, 52).Z().d(), STONE),
        fill(rrect(32, 60, 7, 20, 3.5), T),
        line(P().M(56, 86).C(74, 84, 92, 78, 110, 76).d(), T, 5),
        line(poly([(66, 58), (72, 54)], False), INK, 2.4),
        line(poly([(72, 62), (78, 58)], False), INK, 2.4),
        line(poly([(78, 65), (84, 61)], False), INK, 2.4),
        fill(rrect(32, 94, 100, 10, 5), STONE),
        fill(rrect(34, 102, 96, 6, 3), INK),
    ]

def gym():
    L = "C8F135"; C = "2B2D35"
    flame = P().M(70, 70).C(79, 80, 86, 88, 84, 100).C(82, 110, 75, 114, 70, 114).C(62, 114, 56, 108, 56, 100) \
        .C(56, 92, 62, 88, 64, 80).C(66, 86, 68, 88, 70, 88).C(70, 82, 68, 77, 70, 70).Z().d()
    inner = P().M(70, 92).C(75, 98, 78, 103, 76, 108).C(74, 112, 66, 112, 64, 107).C(63, 102, 67, 98, 70, 92).Z().d()
    return [
        line(P().M(46, 68).C(40, 28, 100, 28, 94, 68).d(), C, 12),
        fill(circle(70, 88, 38), C),
        fill(ellipse(54, 76, 8, 13), "3E414C"),
        fill(rrect(44, 118, 52, 9, 4), "22242B"),
        fill(flame, L),
        fill(inner, "E9FF9A"),
        fill(sparkle(112, 32, 10), L),
        fill(circle(122, 52, 3.2), L),
    ]

def pilates():
    S = "7FB3A8"; R = "E6A4B4"
    return [
        fill(circle(52, 58, 26), "F7E9EC"),
        line(circle(52, 58, 30), R, 9),
        fill(rrect(15, 48, 12, 20, 5), "D38CA0"),
        fill(rrect(77, 48, 12, 20, 5), "D38CA0"),
        fill(rrect(8, 98, 104, 16, 4), S),
        fill(rrect(8, 98, 104, 5, 2.5), "9CC7BD"),
        fill(circle(112, 92, 22), S),
        line(circle(112, 92, 14), "5E9488", 3),
        line(circle(112, 92, 6), "5E9488", 3),
    ]

def swimming():
    N = "1E4E79"; A = "78C6E7"
    return [
        line(poly([(26, 52), (8, 58)], False), N, 6),
        line(poly([(114, 52), (132, 58)], False), N, 6),
        shape(ellipse(46, 52, 20, 15), A, N, 5),
        shape(ellipse(94, 52, 20, 15), A, N, 5),
        fill(ellipse(39, 46, 6, 3.6), "E4F4FB"),
        fill(ellipse(87, 46, 6, 3.6), "E4F4FB"),
        line(P().M(64, 52).C(68, 45, 72, 45, 76, 52).d(), N, 5),
        line(wave(12, 128, 88, 5, 29), N, 8),
        line(wave(12, 128, 108, 5, 29), "2F6A9C", 8),
    ]

def yoga():
    M = "9E8FB2"
    torso = P().M(58, 58).L(82, 58).C(86, 72, 84, 84, 80, 92).L(60, 92).C(56, 84, 54, 72, 58, 58).Z().d()
    return [
        fill(circle(104, 30, 11), "EFC2A0"),
        fill(sparkle(30, 34, 9), "EFC2A0"),
        fill(leaf((70, 120), (20, 102), 13), "DCC3AE"),
        fill(leaf((70, 120), (120, 102), 13), "DCC3AE"),
        fill(leaf((70, 120), (38, 90), 15), "E8D5C4"),
        fill(leaf((70, 120), (102, 90), 15), "E8D5C4"),
        fill(leaf((70, 120), (70, 84), 16), "F1E6DA"),
        fill(ellipse(70, 98, 34, 10), "8A7BA0"),
        fill(torso, M),
        line(poly([(60, 62), (44, 82), (54, 94)], False), M, 8),
        line(poly([(80, 62), (96, 82), (86, 94)], False), M, 8),
        fill(rrect(66, 50, 8, 10, 3), M),
        fill(circle(70, 40, 11), M),
    ]

def hiking():
    F = "2E5A44"; B = "89B0C4"
    return [
        fill(poly([(4, 120), (40, 62), (58, 84), (82, 52), (136, 120)]), B),
        fill(poly([(14, 120), (62, 40), (86, 78), (100, 62), (128, 120)]), F),
        fill(poly([(62, 40), (86, 78), (100, 62), (128, 120), (70, 120)]), "244A37"),
        fill(poly([(62, 40), (53, 55), (59, 52), (63, 58), (68, 52), (72, 56)]), OFF),
        line(poly([(62, 40), (62, 14)], False), INK, 3),
        fill(poly([(62, 14), (82, 20), (62, 27)]), "E86A4A"),
    ]

def cycling():
    A = "E09F3E"; C = "2B2D35"
    return [
        fill(circle(32, 94, 27), OFF), fill(circle(108, 94, 27), OFF),
        fill(poly([(32, 94), (66, 94), (56, 58)]), OFF),
        fill(poly([(56, 58), (96, 58), (66, 94)]), OFF),
        line(circle(32, 94, 24), C, 7), line(circle(108, 94, 24), C, 7),
        line(poly([(32, 94), (66, 94), (56, 58), (32, 94)], False), A, 6),
        line(poly([(56, 58), (96, 58), (66, 94)], False), A, 6),
        line(poly([(96, 58), (108, 94)], False), A, 6),
        line(poly([(56, 58), (52, 46)], False), C, 5),
        line(poly([(43, 44), (60, 44)], False), C, 6),
        line(P().M(96, 58).L(98, 48).L(110, 48).C(119, 48, 119, 60, 110, 60).d(), C, 5),
        fill(circle(66, 94, 8), C), fill(circle(66, 94, 3), A),
        fill(circle(32, 94, 3.5), C), fill(circle(108, 94, 3.5), C),
    ]

def soccer():
    MINT = "5FC9A0"; cx, cy = 86, 70
    els = [
        line(poly([(8, 50), (30, 50)], False), MINT, 6),
        line(poly([(4, 70), (34, 70)], False), MINT, 6),
        line(poly([(8, 90), (30, 90)], False), MINT, 6),
        shape(circle(cx, cy, 46), OFF, INK, 3),
    ]
    for i in range(5):
        a = -math.pi/2 + i*2*math.pi/5
        els.append(line(poly([(cx + 14*math.cos(a), cy + 14*math.sin(a)), (cx + 30*math.cos(a), cy + 30*math.sin(a))], False), INK, 2.6))
        b = a + math.pi/5
        els.append(fill(regular(cx + 36*math.cos(b), cy + 36*math.sin(b), 9, 5, b), INK))
        els.append(line(poly([(cx + 30*math.cos(a), cy + 30*math.sin(a)), (cx + 28*math.cos(b) , cy + 28*math.sin(b))], False), INK, 2.2))
        els.append(line(poly([(cx + 30*math.cos(a), cy + 30*math.sin(a)), (cx + 28*math.cos(a - math.pi/5), cy + 28*math.sin(a - math.pi/5))], False), INK, 2.2))
    els.append(fill(regular(cx, cy, 14, 5, -math.pi/2), INK))
    return els

def badminton():
    NV = "2A3563"; LI = "B7A6E8"; rot = (30, 90, 46)
    els = [
        line(poly([(90, 76), (90, 108)], False, rot), NV, 4.5),
        fill(rrect(85, 104, 10, 30, 5, rot), LI),
        fill(ellipse(90, 46, 22, 30, rot), "ECE7F7"),
    ]
    for k in range(-2, 3):
        x = 90 + k*7.5; h = 27*math.sqrt(max(0, 1 - ((x-90)/19)**2))
        els.append(line(poly([(x, 46-h), (x, 46+h)], False, rot), "C9BFE6", 1.5))
    for k in range(-3, 4):
        y = 46 + k*8; w = 19*math.sqrt(max(0, 1 - ((y-46)/27)**2))
        els.append(line(poly([(90-w, y), (90+w, y)], False, rot), "C9BFE6", 1.5))
    els.append(line(ellipse(90, 46, 22, 30, rot), NV, 6))
    srot = (-28, 36, 60)
    els += [
        shape(poly([(26, 74), (46, 74), (56, 28), (16, 28)], rot=srot), OFF, NV, 2.2),
        line(poly([(31, 74), (24, 30)], False, srot), "9AA0BD", 1.6),
        line(poly([(36, 74), (36, 28)], False, srot), "9AA0BD", 1.6),
        line(poly([(41, 74), (48, 30)], False, srot), "9AA0BD", 1.6),
        fill(rrect(24, 70, 24, 7, 3, srot), "E8806A"),
        shape(P(srot).M(24, 77).L(48, 77).C(48, 92, 24, 92, 24, 77).Z().d(), CREAM, NV, 2.2),
    ]
    return els

def table_tennis():
    T = "D95D4C"; rot = (-35, 58, 64)
    return [
        shape(rrect(51, 90, 14, 40, 6, rot), "D8B48A", "B58F66", 1.6),
        fill(circle(58, 62, 34), T),
        line(circle(58, 62, 31), "B84A3B", 3),
        fill(ellipse(46, 50, 12, 7, (-35, 46, 50)), "E57E6F"),
        line(P().M(97, 37).Q(90, 24, 80, 20).d(), "B9B4AC", 3, [0.1, 7]),
        shape(circle(110, 40, 12), "F3EDE2", INK, 2),
        fill(ellipse(106, 36, 4, 3), "FFFFFF"),
    ]

def boxing():
    R = "B83B3B"
    fist = P().M(40, 70).C(34, 40, 52, 22, 80, 22).C(108, 22, 120, 42, 118, 66).C(116, 86, 104, 98, 92, 100) \
        .L(56, 100).C(46, 100, 42, 88, 40, 70).Z().d()
    thumb = P().M(42, 66).C(30, 68, 26, 82, 32, 92).C(38, 102, 54, 102, 60, 94).C(64, 86, 60, 76, 52, 71).C(49, 69, 45, 66, 42, 66).Z().d()
    return [
        fill(burst(116, 28, 23, 11, 8), "E6C27A"),
        fill(burst(116, 28, 11, 6, 8), "FAF3E0"),
        line(poly([(126, 54), (134, 60)], False), "E6C27A", 4),
        fill(fist, R),
        line(P().M(70, 30).C(66, 44, 68, 58, 76, 68).d(), "9E3030", 2.6),
        line(P().M(92, 28).C(88, 42, 90, 56, 98, 64).d(), "9E3030", 2.6),
        fill(ellipse(84, 34, 16, 6, (-8, 84, 34)), "CC5656"),
        fill(thumb, "A83636"),
        line(P().M(52, 74).C(60, 80, 62, 90, 58, 96).d(), "8E2B2B", 2.4),
        fill(rrect(50, 96, 50, 30, 7), "F1ECE3"),
        fill(rrect(50, 106, 50, 7, 2), R),
    ]

def move():
    L = "C8F135"
    bolt = [(82, 10), (40, 78), (66, 78), (54, 130), (102, 56), (76, 56), (94, 10)]
    return [
        fill(poly([(x+6, y+5) for x, y in bolt]), INK),
        fill(poly(bolt), L),
        fill(sparkle(44, 34, 13), INK),
        fill(sparkle(114, 98, 9), L),
    ]

DESIGNS = [("tennis", tennis), ("running", running), ("gym", gym), ("pilates", pilates), ("swimming", swimming),
           ("yoga", yoga), ("hiking", hiking), ("cycling", cycling), ("soccer", soccer), ("badminton", badminton),
           ("tableTennis", table_tennis), ("boxing", boxing), ("other", move)]
