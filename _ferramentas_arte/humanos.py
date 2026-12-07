"""Monstros e NPCs HUMANOIDES detalhados (zumbi, esqueleto, criatura sombria, chefes das masmorras
e mercadores). Um pequeno "esqueleto de animação": cada quadro é uma pose (pernas, braços, tronco,
cabeça) desenhada em partes com contorno próprio, sombreamento e detalhes de roupa/osso.
Vistas: baixo (frente), cima (costas), direita (perfil); esquerda = espelho da direita."""
import math, os
import numpy as np
from PIL import Image
from orb import Tela, salvar_tira, CONTORNO, ROOT

DIRS = ('baixo', 'cima', 'direita', 'esquerda')


def c4(c, a=255):
    return (int(c[0]), int(c[1]), int(c[2]), a)


def escurecer(c, k):
    return (int(c[0] * k), int(c[1] * k), int(c[2] * k))


# ---------------------------------------------------------------- primitivas
def capsula(t, p0, p1, r, cor):
    n = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1])) * 2) + 1
    for i in range(n + 1):
        u = i / n
        x = p0[0] + (p1[0] - p0[0]) * u
        y = p0[1] + (p1[1] - p0[1]) * u
        for yy in range(int(y - r - 1), int(y + r + 2)):
            for xx in range(int(x - r - 1), int(x + r + 2)):
                if (xx + 0.5 - x) ** 2 + (yy + 0.5 - y) ** 2 <= r * r:
                    t.set(xx, yy, cor)


def poligono(t, pts, cor):
    ys = [p[1] for p in pts]
    for y in range(int(min(ys)), int(max(ys)) + 1):
        xs = []
        n = len(pts)
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
            if (y0 <= y + 0.5 < y1) or (y1 <= y + 0.5 < y0):
                xs.append(x0 + (y + 0.5 - y0) * (x1 - x0) / (y1 - y0))
        xs.sort()
        for k in range(0, len(xs) - 1, 2):
            for x in range(int(round(xs[k])), int(round(xs[k + 1]))):
                t.set(x, y, cor)


def sombrear(t, lado=1, forca=0.72, larg=2):
    """Escurece a borda direita (lado=1) de cada linha de pixels da camada: volume simples."""
    m = t.mask()
    h, w = m.shape
    for y in range(h):
        xs = np.nonzero(m[y])[0]
        if len(xs) < 3:
            continue
        borda = xs.max() if lado > 0 else xs.min()
        for k in range(larg):
            x = borda - k * lado
            if 0 <= x < w and m[y, x]:
                p = t.px[y, x]
                t.px[y, x] = (int(p[0] * forca), int(p[1] * forca), int(p[2] * forca), p[3])
    return t


def luz_topo(t, cor_k=1.25):
    m = t.mask()
    h, w = m.shape
    for x in range(w):
        ys = np.nonzero(m[:, x])[0]
        if len(ys):
            y = ys.min()
            p = t.px[y, x]
            t.px[y, x] = (min(255, int(p[0] * cor_k)), min(255, int(p[1] * cor_k)), min(255, int(p[2] * cor_k)), p[3])
    return t


def parte(S, desenho, contorno=CONTORNO, sombra=True, luz=True):
    p = Tela(S, S)
    desenho(p)
    if sombra:
        sombrear(p)
    if luz:
        luz_topo(p)
    if contorno:
        p.contornar(contorno)
    return p


def sombra_pes(t, x, y, larg, a=110):
    s = Tela(t.w, t.h)
    s.elipse(x, y, larg, max(1.5, larg * 0.25), (8, 6, 8, a))
    t.colar(s)


def brilho(t, x, y, r, cor, forca=80):
    for k in range(4, 0, -1):
        g = Tela(t.w, t.h)
        g.circulo(x, y, r * k / 2.2, (cor[0], cor[1], cor[2], int(forca / k)))
        t.colar(g)


# ---------------------------------------------------------------- pose
class Pose:
    def __init__(self, **kw):
        self.bob = 0.0          # sobe/desce o corpo
        self.incl = 0.0         # inclinação do tronco para frente (px nos ombros)
        self.pe = [(0, 0), (0, 0)]   # (dx, levanta) de cada pé [perto, longe]
        self.mao = [None, None]      # posição da mão relativa ao ombro (None = solta ao lado)
        self.cab = (0, 0)       # desloca a cabeça
        self.boca = 0.0
        self.arma_ang = None
        self.rastro = 0.0
        self.extra = {}
        for k, v in kw.items():
            setattr(self, k, v)


def ciclo_andar(i, n=8, passo=6.0, lev=3.0, manca=1.0):
    f = i / n * math.tau
    p = Pose()
    p.bob = abs(math.sin(f)) * 1.2
    p.pe = [(math.sin(f) * passo, max(0.0, math.cos(f)) * lev),
            (-math.sin(f) * passo * manca, max(0.0, -math.cos(f)) * lev * manca)]
    p.balanco = math.sin(f)
    return p


# ---------------------------------------------------------------- figura genérica
class Corpo:
    """Proporções e paletas; o desenho específico vem dos ganchos (cabeca, tronco, mao_direita...)."""
    def __init__(self, S=64, altura=46, ombros=7, quadril=4, perna=17, braco=14, r_membro=2.2, r_cab=6.0,
                 pele=(150, 130, 110), roupa=(90, 80, 70), calca=(70, 60, 50), bota=(50, 40, 34)):
        self.S, self.H = S, altura
        self.ombros, self.quadril = ombros, quadril
        self.perna, self.braco = perna, braco
        self.rm, self.rc = r_membro, r_cab
        self.pele, self.roupa, self.calca, self.bota = pele, roupa, calca, bota

    # ganchos (sobrescritos por cada monstro)
    def cabeca(self, t, x, y, d, pose):
        t.circulo(x, y, self.rc, c4(self.pele))

    def rosto(self, t, x, y, d, pose):
        pass

    def tronco(self, t, ox, oy, sx, sy, hx, hy, d, pose):
        poligono(t, [(sx - self.ombros, sy), (sx + self.ombros, sy), (hx + self.quadril + 1, hy), (hx - self.quadril - 1, hy)], c4(self.roupa))

    def detalhes_tronco(self, t, sx, sy, hx, hy, d, pose):
        pass

    def perna_cor(self, longe):
        return c4(escurecer(self.calca, 0.7 if longe else 1.0))

    def braco_cor(self, longe):
        return c4(escurecer(self.pele, 0.7 if longe else 1.0))

    def item_mao(self, t, hx, hy, d, pose, longe):
        pass

    def atras(self, t, sx, sy, hx, hy, d, pose):
        pass

    # montagem do quadro
    def quadro(self, d, pose, flash=None, alpha=1.0):
        espelho = d == 'esquerda'
        if espelho:
            d = 'direita'
        S = self.S
        t = Tela(S, S)
        chao = S - 7
        cx = S / 2
        sombra_pes(t, cx, chao + 0.5, 9 * S / 64)
        hy = chao - self.perna + pose.bob * -1 + (0 if True else 0)
        hy = chao - self.perna - pose.bob
        hx = cx
        sy = hy - (self.H - self.perna - self.rc * 2 - 2)
        sx = cx + pose.incl
        lado = d == 'direita'
        # posições das pernas
        pes = []
        for k in range(2):
            dx, lev = pose.pe[k]
            if lado:
                base_x = hx + (1 if k == 0 else -1)
                fx, fy = base_x + dx, chao - lev
            else:
                base_x = hx + (self.quadril if k == 0 else -self.quadril)
                fx, fy = base_x, chao - lev + (dx * 0.12 if d == 'baixo' else -dx * 0.12)
            pes.append(((base_x, hy), (fx, fy)))
        # mãos
        maos = []
        for k in range(2):
            if lado:
                ombro = (sx + (1 if k == 0 else -1), sy + 2)
            else:
                ombro = (sx + (self.ombros if k == 0 else -self.ombros), sy + 2)
            if pose.mao[k] is not None:
                mx, my = pose.mao[k]
                mao = (ombro[0] + mx, ombro[1] + my)
            else:
                bal = getattr(pose, 'balanco', 0.0) * (1 if k == 0 else -1)
                if lado:
                    mao = (ombro[0] - bal * 4, ombro[1] + self.braco - 1)
                else:
                    mao = (ombro[0] + (1.5 if k == 0 else -1.5), ombro[1] + self.braco - 1 + bal * 1.2)
            maos.append((ombro, mao))
        camadas = []

        def membro(p0, p1, comp, r, cor, curva=1):
            # junta (joelho/cotovelo) no meio, empurrada para fora
            mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
            dist = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
            sobra = max(0.0, comp - dist) * 0.5
            nx, ny = -(p1[1] - p0[1]), (p1[0] - p0[0])
            nn = math.hypot(nx, ny) or 1
            jx, jy = mx + nx / nn * sobra * curva, my + ny / nn * sobra * curva

            def des(tt):
                capsula(tt, p0, (jx, jy), r, cor)
                capsula(tt, (jx, jy), p1, r * 0.9, cor)
            return des, (jx, jy)

        # ordem de desenho
        longe_perna = 1
        longe_braco = 1
        if d == 'cima':
            pass
        # 0) coisas atrás (capa)
        cap = Tela(S, S)
        self.atras(cap, sx, sy, hx, hy, d, pose)
        t.colar(cap)
        # 1) membros de longe
        if lado:
            des, _ = membro(pes[1][0], pes[1][1], self.perna, self.rm, self.perna_cor(True), curva=-1)
            t.colar(parte(S, lambda tt: (des(tt), self.pe_draw(tt, pes[1][1], True, d))))
            desb, _ = membro(maos[1][0], maos[1][1], self.braco, self.rm * 0.9, self.braco_cor(True))
            t.colar(parte(S, lambda tt: (desb(tt), self.item_mao(tt, maos[1][1][0], maos[1][1][1], d, pose, True))))
        else:
            for k in (0, 1):
                des, _ = membro(pes[k][0], pes[k][1], self.perna, self.rm, self.perna_cor(False), curva=1 if k == 0 else -1)
                t.colar(parte(S, lambda tt, des=des, k=k: (des(tt), self.pe_draw(tt, pes[k][1], False, d))))
            if d == 'cima':
                for k in (0, 1):
                    desb, _ = membro(maos[k][0], maos[k][1], self.braco, self.rm * 0.9, self.braco_cor(False), curva=1 if k == 0 else -1)
                    t.colar(parte(S, lambda tt, desb=desb, k=k: (desb(tt), self.item_mao(tt, maos[k][1][0], maos[k][1][1], d, pose, k == 1))))
        # 2) tronco
        tr = Tela(S, S)
        self.tronco(tr, cx, chao, sx, sy, hx, hy, d, pose)
        sombrear(tr, 1, 0.7, 3)
        luz_topo(tr)
        self.detalhes_tronco(tr, sx, sy, hx, hy, d, pose)
        tr.contornar(CONTORNO)
        t.colar(tr)
        # 3) perna da frente no perfil
        if lado:
            des, _ = membro(pes[0][0], pes[0][1], self.perna, self.rm, self.perna_cor(False), curva=-1)
            t.colar(parte(S, lambda tt: (des(tt), self.pe_draw(tt, pes[0][1], False, d))))
        # 4) cabeça
        cab = Tela(S, S)
        cxh, cyh = sx + pose.cab[0] + (1 if lado else 0), sy - self.rc + 1 + pose.cab[1]
        self.cabeca(cab, cxh, cyh, d, pose)
        sombrear(cab, 1, 0.72, 2)
        luz_topo(cab)
        cab.contornar(CONTORNO)
        self.rosto(cab, cxh, cyh, d, pose)
        t.colar(cab)
        # 5) braços da frente
        if lado:
            desb, _ = membro(maos[0][0], maos[0][1], self.braco, self.rm * 0.95, self.braco_cor(False))
            t.colar(parte(S, lambda tt: (desb(tt), self.item_mao(tt, maos[0][1][0], maos[0][1][1], d, pose, False))))
        elif d == 'baixo':
            for k in (0, 1):
                desb, _ = membro(maos[k][0], maos[k][1], self.braco, self.rm * 0.95, self.braco_cor(False), curva=1 if k == 0 else -1)
                t.colar(parte(S, lambda tt, desb=desb, k=k: (desb(tt), self.item_mao(tt, maos[k][1][0], maos[k][1][1], d, pose, k == 1))))
        self.por_cima(t, sx, sy, hx, hy, d, pose, maos)
        if flash:
            m = t.mask() & (t.px[:, :, 3] > 200)
            t.px[m, :3] = flash[:3]
        if alpha < 1:
            t.alpha(alpha)
        if espelho:
            t = t.flip_h()
        return t

    def pe_draw(self, t, p, longe, d):
        c = c4(escurecer(self.bota, 0.7 if longe else 1.0))
        if d == 'direita':
            t.elipse(p[0] + 1.5, p[1] - 0.5, self.rm + 1.2, self.rm * 0.8, c)
        else:
            t.elipse(p[0], p[1] - 0.5, self.rm + 0.5, self.rm * 0.8, c)

    def por_cima(self, t, sx, sy, hx, hy, d, pose, maos):
        pass


# ============================================================== ZUMBI
class Zumbi(Corpo):
    def __init__(self, S=64):
        super().__init__(S, altura=44, ombros=6.5, quadril=3.5, perna=16, braco=13, r_membro=2.3, r_cab=5.6,
                         pele=(128, 148, 106), roupa=(84, 94, 108), calca=(88, 66, 48), bota=(44, 36, 32))

    def braco_cor(self, longe):
        return c4(escurecer(self.pele, 0.68 if longe else 1.0))

    def cabeca(self, t, x, y, d, pose):
        t.elipse(x, y, self.rc, self.rc * 1.05, c4(self.pele))
        # cabelo ralo e sujo
        for i in range(-4, 5, 2):
            t.set(x + i, y - self.rc + 1, c4((52, 44, 38)))
            t.set(x + i + 1, y - self.rc + (1 if i % 4 else 2), c4((52, 44, 38)))
        if d == 'cima':
            t.elipse(x, y - 1, self.rc - 1, self.rc - 1.5, c4((60, 50, 42)))

    def rosto(self, t, x, y, d, pose):
        if d == 'cima':
            return
        ox = 2 if d == 'direita' else 0
        # olho leitoso + órbita afundada com brasa
        olhos = [(x - 2 + ox, y - 0.5)] if d == 'direita' else [(x - 2.5, y - 0.5), (x + 2.5, y - 0.5)]
        for i, (ex, ey) in enumerate(olhos):
            t.set(ex, ey - 1, c4((70, 84, 60)))
            if i == 0:
                t.set(ex, ey, c4((236, 236, 200)))
                t.set(ex + 1, ey, c4((200, 190, 120)))
            else:
                t.set(ex, ey, c4((20, 8, 10)))
                t.set(ex + 1, ey, c4((255, 90, 40)))
        # boca rasgada
        bx = x + ox
        ab = 1 + int(pose.boca * 2)
        for k in range(-2, 3):
            for j in range(ab):
                t.set(bx + k, y + 3 + j, c4((40, 10, 14)))
        for k in (-2, 0, 2):
            t.set(bx + k, y + 3, c4((220, 210, 180)))
        # costura e mancha de sangue
        t.set(x - 3, y + 1, c4((60, 30, 30)))
        t.set(x - 4, y + 2, c4((120, 20, 24)))

    def tronco(self, t, ox, oy, sx, sy, hx, hy, d, pose):
        lado = d == 'direita'
        w = 4.5 if lado else self.ombros
        poligono(t, [(sx - w, sy), (sx + w, sy), (hx + (3 if lado else self.quadril + 1), hy + 1), (hx - (3 if lado else self.quadril + 1), hy + 1)], c4(self.roupa))
        # camisa rasgada mostrando pele e costelas
        if d == 'baixo':
            poligono(t, [(sx + 1, sy + 4), (sx + 5, sy + 3), (sx + 4, sy + 9), (sx + 1, sy + 8)], c4(self.pele))

    def detalhes_tronco(self, t, sx, sy, hx, hy, d, pose):
        if d == 'baixo':
            for k in range(3):
                t.set(sx + 2, sy + 5 + k * 1.3, c4((200, 196, 170)))
                t.set(sx + 3, sy + 5 + k * 1.3, c4((200, 196, 170)))
            for (x, y) in [(sx - 4, sy + 6), (sx - 3, sy + 7), (sx - 2, sy + 9), (sx - 5, sy + 10)]:
                t.set(x, y, c4((120, 22, 26)))  # sangue seco
        # barra rasgada da camisa
        for k in range(-5, 6):
            if k % 3 != 0:
                t.set(hx + k, hy + 1, c4(escurecer(self.roupa, 0.6)))
        # cinto de corda
        for k in range(-4, 5):
            t.set(hx + k, hy - 1, c4((110, 90, 56)))

    def item_mao(self, t, hx, hy, d, pose, longe):
        c = c4(escurecer(self.pele, 0.68 if longe else 0.9))
        t.circulo(hx, hy, 1.9, c)
        for k in (-1, 0, 1):  # dedos
            t.set(hx + k, hy + 2, c)


def zumbi_pose(i, d, ataque=None, n=8):
    p = ciclo_andar(i, n, passo=4.5, lev=2.0, manca=0.4)
    p.incl = 2.0
    p.cab = (1.5, 1.0 + math.sin(i / n * math.tau) * 0.6)
    alc = 1.0
    if ataque is not None:
        alc = ataque
        p.boca = max(0.0, ataque - 0.6)
        p.incl = 2.0 + ataque * 2.5
    if d in ('direita', 'esquerda'):
        p.mao = [(9 + alc * 4, 2 - alc), (7 + alc * 4, 3 - alc)]
    elif d == 'baixo':
        p.mao = [(-3, 9 + alc * 2), (3, 9 + alc * 2)]
    else:
        p.mao = [(-2, 7), (2, 7)]
    return p


# ============================================================== ESQUELETO
OSSO = (226, 216, 194)


class Esqueleto(Corpo):
    def __init__(self, S=64, altura=46, rei=False):
        k = S / 64
        super().__init__(S, altura=altura, ombros=6.5 * k, quadril=3.5 * k, perna=17 * k, braco=14 * k,
                         r_membro=1.3 * k, r_cab=5.6 * k, pele=OSSO, roupa=OSSO, calca=OSSO, bota=(170, 158, 136))
        self.k = k
        self.rei = rei

    def perna_cor(self, longe):
        return c4(escurecer(OSSO, 0.72 if longe else 1.0))

    def braco_cor(self, longe):
        return c4(escurecer(OSSO, 0.72 if longe else 1.0))

    def atras(self, t, sx, sy, hx, hy, d, pose):
        if not self.rei:
            return
        # capa real esfarrapada
        k = self.k
        bal = getattr(pose, 'balanco', 0.0)
        cor = c4((110, 18, 34)) if d != 'cima' else c4((130, 24, 40))
        pts = [(sx - 8 * k, sy), (sx + 8 * k, sy), (hx + 9 * k + bal * 2, hy + 14 * k), (hx - 9 * k + bal * 2, hy + 14 * k)]
        poligono(t, pts, cor)
        for x in range(int(hx - 9 * k), int(hx + 9 * k)):
            if (x * 7) % 5 < 2:
                for y in range(3):
                    t.set(x + bal * 2, hy + 14 * k - y, (0, 0, 0, 0))
        sombrear(t, 1, 0.6, 4)
        t.contornar(CONTORNO)

    def tronco(self, t, ox, oy, sx, sy, hx, hy, d, pose):
        k = self.k
        lado = d == 'direita'
        # coluna
        capsula(t, (sx, sy), (hx, hy), 1.0 * k, c4(escurecer(OSSO, 0.85)))
        # costelas (caixa torácica)
        n = 4
        for i in range(n):
            y = sy + 2 * k + i * 2.2 * k
            larg = (6 - i * 0.6) * k if not lado else (3.2 - i * 0.3) * k
            for x in range(int(-larg), int(larg) + 1):
                if lado and x < -1:
                    continue
                t.set(sx + x + (1 if lado else 0), y + abs(x) * 0.15, c4(OSSO))
        # clavículas
        capsula(t, (sx - 6 * k, sy + 0.5), (sx + 6 * k, sy + 0.5), 0.8 * k, c4(OSSO))
        # bacia
        t.elipse(hx, hy + 0.5, (4 if not lado else 2.6) * k, 2.2 * k, c4(OSSO))
        t.set(hx - 1, hy + 0.5, c4((40, 26, 26)))
        t.set(hx + 1, hy + 0.5, c4((40, 26, 26)))
        if self.rei:
            # peitoral de ferro negro com filete dourado
            poligono(t, [(sx - 6.5 * k, sy + 1), (sx + 6.5 * k, sy + 1), (sx + 4.5 * k, sy + 10 * k), (sx - 4.5 * k, sy + 10 * k)],
                     c4((58, 54, 66)))
            for x in range(int(-6 * k), int(6 * k) + 1):
                t.set(sx + x, sy + 1, c4((210, 170, 70)))
            capsula(t, (sx, sy + 2), (sx, sy + 9 * k), 0.6, c4((210, 170, 70)))
        elif d != 'cima':
            # ombreira enferrujada
            px = sx + (6 * k if not lado else 1)
            t.elipse(px, sy + 1, 3 * k, 2.2 * k, c4((112, 96, 86)))
            t.set(px - 1, sy, c4((160, 96, 56)))
            t.set(px + 1, sy + 1, c4((150, 84, 50)))

    def detalhes_tronco(self, t, sx, sy, hx, hy, d, pose):
        # trapos pendurados
        for x in range(int(hx - 3 * self.k), int(hx + 3 * self.k)):
            if x % 2 == 0:
                for y in range(int(2 * self.k)):
                    t.set(x, hy + 2 + y, c4((84, 50, 44)))

    def cabeca(self, t, x, y, d, pose):
        k = self.k
        t.elipse(x, y, self.rc, self.rc * 1.05, c4(OSSO))
        # mandíbula
        jx = x + (1 if d == 'direita' else 0)
        poligono(t, [(jx - 3.5 * k, y + 3 * k), (jx + 3.5 * k, y + 3 * k), (jx + 2.5 * k, y + 6.5 * k), (jx - 2.5 * k, y + 6.5 * k)], c4(OSSO))
        if not self.rei and d != 'cima':
            # elmo amassado
            for xx in range(int(-self.rc), int(self.rc) + 1):
                for yy in range(int(3 * k)):
                    t.set(x + xx, y - self.rc + yy + abs(xx) * 0.25, c4((96, 92, 98)))
        if self.rei:
            # coroa de ferro com pontas
            topo = y - self.rc
            for xx in range(int(-6 * k), int(6 * k) + 1):
                for yy in range(int(2.5 * k)):
                    t.set(x + xx, topo + yy, c4((150, 118, 44)))
            for pp in (-5, -2, 2, 5):
                for yy in range(int(5 * k)):
                    t.set(x + pp * k, topo - yy, c4((176, 140, 54)))
                    t.set(x + pp * k + 1, topo - yy, c4((120, 92, 34)))

    def rosto(self, t, x, y, d, pose):
        if d == 'cima':
            return
        k = self.k
        olho = (190, 110, 255) if self.rei else (255, 64, 40)
        ox = 1.5 * k if d == 'direita' else 0
        pos = [(x - 2.4 * k + ox + 1, y)] if d == 'direita' else [(x - 2.4 * k, y), (x + 2.4 * k, y)]
        for (ex, ey) in pos:
            t.elipse(ex, ey, 1.8 * k, 2.0 * k, c4((14, 6, 10)))
            t.set(ex, ey, c4(olho))
            brilho(t, ex, ey, 1.6 * k, olho, 90)
        t.set(x + ox, y + 2.5 * k, c4((40, 24, 24)))  # nariz
        for i in range(-2, 3):  # dentes
            t.set(x + ox + i * 1.2 * k, y + 4.5 * k, c4((60, 40, 36)) if i % 2 else c4((250, 246, 230)))
        if self.rei:
            t.set(x, y - self.rc + 1, c4((150, 40, 220)))  # gema da coroa

    def item_mao(self, t, hx, hy, d, pose, longe):
        k = self.k
        t.circulo(hx, hy, 1.4 * k, c4(escurecer(OSSO, 0.8 if longe else 0.95)))
        mao_espada = (not longe) if d != 'cima' else longe
        if d == 'direita':
            mao_espada = not longe
        if mao_espada:
            ang = pose.arma_ang if pose.arma_ang is not None else -70
            comp = (26 if self.rei else 15) * k
            a = math.radians(ang)
            dx, dy = math.cos(a), math.sin(a)
            for s in np.arange(1.5, comp, 0.5):
                larg = (1.4 if self.rei else 1.0) * k
                for w in np.arange(-larg, larg + 0.1, 0.5):
                    c = (178, 178, 190) if w < 0 else (120, 118, 128)
                    if not self.rei and int(s * 3) % 7 == 0 and w > 0:
                        c = (150, 86, 52)
                    t.set(hx + dx * s - dy * w, hy + dy * s + dx * w, c4(c))
            for w in np.arange(-3 * k, 3 * k, 0.5):  # guarda
                t.set(hx + dx * 1.5 - dy * w, hy + dy * 1.5 + dx * w, c4((96, 70, 44) if not self.rei else (200, 160, 60)))
            if pose.rastro > 0:
                for aa in range(-100, 50, 4):
                    rr = comp * 0.9
                    t.set(hx + math.cos(math.radians(aa)) * rr, hy + math.sin(math.radians(aa)) * rr,
                          (255, 240, 220, int(180 * pose.rastro)))
        elif not self.rei:
            # escudo redondo de madeira com aro de ferro
            t.circulo(hx, hy, 4.2 * k, c4((40, 30, 24)))
            t.circulo(hx, hy, 3.4 * k, c4((116, 78, 46)))
            t.anel(hx, hy, 3.6 * k, 0.9, c4((150, 150, 160)))
            t.set(hx, hy, c4((200, 200, 210)))


def esqueleto_pose(i, d, golpe=None, n=8, rei=False):
    p = ciclo_andar(i, n, passo=5.0, lev=2.6)
    if golpe is not None:
        ang, rast = golpe
        p.arma_ang = ang
        p.rastro = rast
        p.incl = 1.5 if rast > 0 else -1.0
        if d in ('direita', 'esquerda'):
            p.mao = [(math.cos(math.radians(ang)) * 9, math.sin(math.radians(ang)) * 7 + 4), (5, 7)]
        elif d == 'baixo':
            p.mao = [(4 + math.cos(math.radians(ang)) * 4, 6 + math.sin(math.radians(ang)) * 6), (-2, 9)]
    else:
        if d in ('direita', 'esquerda'):
            p.mao = [(3, 10), (4, 7)]
        elif d == 'baixo':
            p.mao = [(2, 11), (-2, 9)]
    return p


# ============================================================== CRIATURA SOMBRIA
class Sombra(Corpo):
    def __init__(self, S=64, altura=50, gigante=False):
        k = S / 64
        super().__init__(S, altura=altura, ombros=6 * k, quadril=3 * k, perna=18 * k, braco=19 * k,
                         r_membro=1.6 * k, r_cab=4.6 * k, pele=(30, 20, 42), roupa=(26, 18, 38), calca=(24, 16, 34),
                         bota=(14, 8, 20))
        self.k = k
        self.gigante = gigante

    def perna_cor(self, longe):
        return c4(escurecer(self.calca, 0.6 if longe else 1.0))

    def braco_cor(self, longe):
        return c4(escurecer(self.pele, 0.6 if longe else 1.0))

    def pe_draw(self, t, p, longe, d):
        # sem pés: a perna vira fumaça
        for i in range(4):
            t.set(p[0] + (i - 1.5) * 1.2, p[1] + (i % 2), c4((40, 28, 58), 160))

    def tronco(self, t, ox, oy, sx, sy, hx, hy, d, pose):
        k = self.k
        lado = d == 'direita'
        w = (4.5 if lado else self.ombros + 1) * (1.5 if self.gigante else 1)
        poligono(t, [(sx - w, sy - 1), (sx + w, sy - 1), (hx + 2.5 * k, hy + 2), (hx - 2.5 * k, hy + 2)], c4(self.roupa))
        # bordas esfumaçadas
        f = getattr(pose, 'fase', 0)
        for y in range(int(sy), int(hy + 2)):
            for lado_x in (-1, 1):
                if (y * 3 + f) % 5 == 0:
                    t.set(sx + lado_x * (w + 1) + (hx - sx) * (y - sy) / max(1, hy - sy), y, c4((50, 34, 72), 180))
        if self.gigante and d != 'cima':
            # bocarra no peito, cheia de dentes
            ab = 2 + pose.boca * 4
            t.elipse(sx, sy + 8 * k, 5.5 * k, ab * k, c4((6, 0, 10)))
            for i in range(-5, 6, 2):
                t.set(sx + i * k, sy + 8 * k - ab * k + 1, c4((240, 230, 250)))
                t.set(sx + i * k, sy + 8 * k + ab * k - 1, c4((240, 230, 250)))
            brilho(t, sx, sy + 8 * k, 3 * k, (170, 70, 255), 90)

    def cabeca(self, t, x, y, d, pose):
        k = self.k
        t.elipse(x, y, self.rc, self.rc * 1.15, c4(self.pele))
        for i in range(3):  # chifres/espinhos de fumaça
            a = math.radians(-130 + i * 40)
            for s in range(int(4 * k)):
                t.set(x + math.cos(a) * (self.rc + s), y + math.sin(a) * (self.rc + s), c4((40, 28, 56)))

    def rosto(self, t, x, y, d, pose):
        if d == 'cima':
            return
        k = self.k
        if self.gigante:
            return  # sem rosto
        ox = 1.5 * k if d == 'direita' else 0
        pos = [(x + ox + 1, y)] if d == 'direita' else [(x - 2 * k, y), (x + 2 * k, y), (x, y - 2.5 * k)]
        for (ex, ey) in pos:
            brilho(t, ex, ey, 2.2 * k, (190, 120, 255), 130)
            t.set(ex, ey, c4((255, 255, 255)))
            t.set(ex + 1, ey, c4((200, 150, 255)))

    def item_mao(self, t, hx, hy, d, pose, longe):
        k = self.k
        g = getattr(pose, 'garras', 0.0)
        cor = c4((210, 190, 255) if not longe else (130, 110, 170))
        for j in range(3):
            a = math.radians(70 + (j - 1) * 18 - g * 60 * (1 if not longe else -1))
            comp = (5 + g * 3) * k * (1.4 if self.gigante else 1)
            for s in np.arange(0, comp, 0.5):
                t.set(hx + math.cos(a) * s, hy + math.sin(a) * s, cor)


def sombra_pose(i, d, garras=None, n=8, boca=0.0):
    p = ciclo_andar(i, n, passo=3.0, lev=1.0)
    p.fase = i
    p.incl = 3.0
    p.bob = 1.5 + math.sin(i / n * math.tau) * 1.5  # flutua
    p.cab = (2, 2)
    p.boca = boca
    p.garras = garras or 0.0
    if garras is not None:
        p.incl = 3 + garras * 3
        if d in ('direita', 'esquerda'):
            p.mao = [(8 + garras * 8, 4 - garras * 8), (6 + garras * 6, 8 - garras * 4)]
        elif d == 'baixo':
            p.mao = [(4 + garras * 4, 12 - garras * 10), (-4 - garras * 4, 12 - garras * 10)]
    return p


# ============================================================== MERCADORES / NPCs
class Mercador(Corpo):
    def __init__(self, tipo):
        self.tipo = tipo
        pal = {
            'ysolde': ((196, 160, 132), (110, 52, 48), (70, 50, 44), (50, 36, 30)),
            'gaspar': ((206, 150, 114), (90, 76, 60), (64, 54, 46), (40, 30, 26)),
            'andarilho': ((190, 150, 120), (60, 76, 56), (60, 50, 40), (40, 32, 26)),
            'penitente': ((180, 150, 130), (52, 44, 50), (40, 34, 40), (30, 24, 28)),
            'ferreiro': ((200, 140, 104), (80, 56, 40), (60, 50, 44), (36, 28, 24)),
        }[tipo]
        super().__init__(64, altura=44, ombros=6, quadril=3.5, perna=15, braco=13, r_membro=2.3, r_cab=5.2,
                         pele=pal[0], roupa=pal[1], calca=pal[2], bota=pal[3])

    def braco_cor(self, longe):
        return c4(escurecer(self.roupa, 0.7 if longe else 0.95))

    def atras(self, t, sx, sy, hx, hy, d, pose):
        if self.tipo == 'andarilho':
            # mochila enorme com panelas e rolos
            t.retangulo(sx - 7, sy - 8, sx + 7, hy + 2, c4((110, 80, 50)))
            t.retangulo(sx - 6, sy - 11, sx + 6, sy - 8, c4((150, 120, 80)))
            t.circulo(sx + 8, sy - 2, 3, c4((90, 90, 100)))
            sombrear(t, 1, 0.65, 3)
            t.contornar(CONTORNO)
        if self.tipo in ('ysolde', 'penitente'):
            # capa/manto até o chão
            cor = c4(escurecer(self.roupa, 0.8))
            poligono(t, [(sx - 7, sy), (sx + 7, sy), (hx + 9, hy + 15), (hx - 9, hy + 15)], cor)
            sombrear(t, 1, 0.65, 3)
            t.contornar(CONTORNO)

    def tronco(self, t, ox, oy, sx, sy, hx, hy, d, pose):
        poligono(t, [(sx - self.ombros, sy), (sx + self.ombros, sy), (hx + self.quadril + 2, hy + 2), (hx - self.quadril - 2, hy + 2)], c4(self.roupa))

    def detalhes_tronco(self, t, sx, sy, hx, hy, d, pose):
        tp = self.tipo
        for k in range(-5, 6):
            t.set(hx + k, hy, c4((60, 40, 26)))  # cinto
        t.set(hx, hy, c4((200, 170, 70)))
        if tp == 'ysolde':
            for k in range(-6, 7):  # xale
                t.set(sx + k, sy + 2 + abs(k) * 0.3, c4((150, 110, 60)))
            t.circulo(hx + 4, hy + 2, 1.5, c4((200, 160, 60)))  # bolsinha de moedas
        if tp == 'gaspar':
            t.retangulo(sx - 5, sy + 2, sx + 5, hy - 1, c4((120, 92, 60)))  # avental de couro
            for k in range(3):
                t.set(sx - 3 + k * 3, sy + 4, c4((90, 66, 40)))
        if tp == 'penitente':
            for k in range(6):  # corrente
                t.set(sx - 4 + k * 1.6, sy + 3 + k, c4((150, 150, 160)) if k % 2 else c4((90, 90, 100)))
        if tp == 'ferreiro':
            t.retangulo(sx - 5, sy + 1, sx + 5, hy + 2, c4((70, 50, 36)))  # avental pesado

    def cabeca(self, t, x, y, d, pose):
        tp = self.tipo
        t.elipse(x, y, self.rc, self.rc * 1.05, c4(self.pele))
        if tp in ('ysolde', 'penitente', 'andarilho'):
            # capuz
            cor = c4(escurecer(self.roupa, 0.85))
            for yy in range(int(-self.rc - 2), int(self.rc * 0.4)):
                for xx in range(int(-self.rc - 1.5), int(self.rc + 2.5)):
                    dentro = (xx / (self.rc + 1.5)) ** 2 + (yy / (self.rc + 2)) ** 2 <= 1
                    rosto = (xx / (self.rc - 1.2)) ** 2 + ((yy - 1) / (self.rc - 1)) ** 2 <= 1 and d != 'cima'
                    if dentro and not rosto:
                        t.set(x + xx, y + yy, cor)
        if tp == 'gaspar':
            t.retangulo(x - self.rc - 1, y - self.rc - 1, x + self.rc + 1, y - self.rc + 2, c4((150, 120, 50)))  # capacete
            t.circulo(x, y - self.rc, 1.5, c4((255, 230, 140)))  # lampião
            brilho(t, x, y - self.rc, 3, (255, 200, 100), 80)
            for k in range(-3, 4):  # barba
                for j in range(3):
                    t.set(x + k, y + 3 + j - abs(k) * 0.3, c4((120, 90, 70)))
        if tp == 'ferreiro':
            for k in range(-4, 5):
                for j in range(4):
                    t.set(x + k, y + 2 + j - abs(k) * 0.4, c4((90, 60, 40)))  # barba grossa

    def rosto(self, t, x, y, d, pose):
        if d == 'cima':
            return
        if self.tipo == 'penitente':
            for k in (-2, 2):
                t.set(x + k, y, c4((255, 200, 120)))  # olhos sob o capuz
            return
        for k in (-2, 2):
            t.set(x + k, y - 0.5, c4((30, 20, 20)))
        t.set(x - 1, y + 2, c4(escurecer(self.pele, 0.7)))
        t.set(x + 1, y + 2, c4(escurecer(self.pele, 0.7)))

    def item_mao(self, t, hx, hy, d, pose, longe):
        t.circulo(hx, hy, 1.8, c4(self.pele))
        tp = self.tipo
        if longe:
            return
        if tp == 'gaspar':
            t.linha(hx, hy, hx + 2, hy - 14, c4((110, 80, 50)), largura=1.6)  # picareta no ombro
            t.linha(hx - 5, hy - 13, hx + 8, hy - 15, c4((150, 150, 160)), largura=1.6)
        if tp == 'penitente':
            t.linha(hx, hy, hx, hy + 4, c4((90, 90, 100)))
            t.retangulo(hx - 2, hy + 4, hx + 2, hy + 8, c4((60, 50, 40)))  # lanterna
            t.retangulo(hx - 1, hy + 5, hx + 1, hy + 7, c4((255, 200, 100)))
            brilho(t, hx, hy + 6, 4, (255, 180, 80), 90)
        if tp == 'ysolde':
            t.elipse(hx, hy + 3, 4, 2.5, c4((150, 110, 60)))  # cesta
            t.set(hx - 1, hy + 1, c4((200, 60, 60)))
            t.set(hx + 1, hy + 1, c4((90, 160, 70)))
        if tp == 'andarilho':
            t.linha(hx, hy - 14, hx, hy + 6, c4((110, 80, 50)), largura=1.4)  # cajado de viagem
        if tp == 'ferreiro':
            t.retangulo(hx - 1, hy - 1, hx + 1, hy + 6, c4((100, 70, 40)))  # martelo
            t.retangulo(hx - 3, hy + 6, hx + 3, hy + 9, c4((120, 120, 130)))


def npc_idle(m, n=6):
    fr = []
    for i in range(n):
        p = Pose()
        p.bob = math.sin(i / n * math.tau) * 0.6
        p.balanco = 0.0
        if m.tipo == 'ysolde':
            p.mao = [(1, 10), (-2, 11)]
        if m.tipo == 'penitente':
            p.mao = [(2, 9), (-1, 11)]
        fr.append(m.quadro('baixo', p))
    return fr


# ============================================================== geração
def queda(f, i, n, S, desmancha=None):
    """Morte: a figura tomba para o lado e some."""
    img = f.imagem()
    ang = min(90, i / (n * 0.55) * 90)
    rot = img.rotate(-ang, resample=Image.NEAREST, center=(S / 2, S - 8), translate=(i * 0.5, 0))
    t = Tela(S, S)
    t.px = np.array(rot)
    if i > n * 0.55:
        t.alpha(max(0.0, 1 - (i - n * 0.55) / (n * 0.45)))
    return t


def gerar_monstro(nome, corpo, pose_fn, ataque_fn, n_ataque=8, S=64, extra=None):
    pasta = ROOT + '/inimigos/' + nome
    os.makedirs(pasta, exist_ok=True)
    for d in DIRS:
        salvar_tira([corpo.quadro(d, pose_fn(i, d)) for i in range(8)], f'{pasta}/andar_{d}.png')
        salvar_tira([corpo.quadro(d, ataque_fn(i, d)) for i in range(n_ataque)], f'{pasta}/ataque_{d}.png')
    salvar_tira([corpo.quadro('baixo', ataque_fn(i, 'baixo')) for i in range(n_ataque)], f'{pasta}/ataque.png')
    p0 = pose_fn(0, 'baixo')
    dano = []
    for i, k in enumerate([1.0, 0.6, 0.2]):
        p = pose_fn(0, 'baixo')
        p.incl = -3 * k
        p.cab = (p.cab[0] - 2 * k, p.cab[1])
        dano.append(corpo.quadro('baixo', p, flash=(255, 255, 255) if i == 0 else None))
    salvar_tira(dano, f'{pasta}/dano.png')
    base = corpo.quadro('baixo', p0)
    morte = [queda(base, i, 8, S) for i in range(8)]
    salvar_tira(morte, f'{pasta}/morte.png')
    if extra:
        extra(pasta, morte)


def gerar():
    z = Zumbi()
    zat = lambda i, d: zumbi_pose(2, d, ataque=[0.0, -0.4, -0.6, 0.8, 1.4, 1.4, 1.0, 0.4][i])
    gerar_monstro('zumbi', z, lambda i, d: zumbi_pose(i, d), zat,
                  extra=lambda pasta, morte: salvar_tira(list(reversed(morte[:6])), pasta + '/levantar.png'))

    e = Esqueleto()
    golpes = [(-70, 0), (-110, 0), (-140, 0), (-150, 0), (10, 1.0), (40, 0.7), (30, 0.3), (-40, 0)]
    gerar_monstro('esqueleto', e, lambda i, d: esqueleto_pose(i, d), lambda i, d: esqueleto_pose(0, d, golpes[i]),
                  extra=lambda pasta, m: salvar_tira([e.quadro('baixo', esqueleto_pose(0, 'baixo', None))._bloqueio()] * 2
                                                     if False else [_bloqueio(e)] * 2, pasta + '/bloqueio.png'))

    s = Sombra()
    gar = [0.0, 0.4, 0.9, 1.0, -0.4, 1.0, -0.4, 0.2]
    gerar_monstro('sombra', s, lambda i, d: sombra_pose(i, d), lambda i, d: sombra_pose(i, d, garras=gar[i], boca=0.5))

    # chefes (96 px)
    rei = Esqueleto(S=96, altura=70, rei=True)
    golpes_rei = [(-70, 0), (-120, 0), (-150, 0), (-160, 0), (-160, 0), (20, 1.0), (50, 0.8), (40, 0.4), (-30, 0)]
    gerar_monstro('rei_ossudo', rei, lambda i, d: _escala(esqueleto_pose(i, d), 1.5), lambda i, d: _escala(esqueleto_pose(0, d, golpes_rei[i]), 1.5),
                  n_ataque=9, S=96)
    dev = Sombra(S=96, altura=80, gigante=True)
    gar2 = [0.0, 0.3, 0.8, 1.0, 1.0, -0.4, 0.5, 0.0]
    gerar_monstro('devorador', dev, lambda i, d: _escala(sombra_pose(i, d, boca=0.4), 1.5),
                  lambda i, d: _escala(sombra_pose(i, d, garras=gar2[i], boca=[0.4, 0.8, 1.2, 1.6, 1.6, 1.4, 1.0, 0.6][i]), 1.5), S=96)

    # mercadores e ferreiro
    pasta = ROOT + '/historia/arte/npcs'
    os.makedirs(pasta, exist_ok=True)
    for tp in ('ysolde', 'gaspar', 'andarilho', 'penitente', 'ferreiro'):
        salvar_tira(npc_idle(Mercador(tp)), f'{pasta}/{tp}.png')


def _escala(p, k):
    p.pe = [(dx * k, l * k) for dx, l in p.pe]
    p.mao = [None if m is None else (m[0] * k, m[1] * k) for m in p.mao]
    p.incl *= k
    p.cab = (p.cab[0] * k, p.cab[1] * k)
    p.bob *= k
    return p


def _bloqueio(e):
    p = esqueleto_pose(0, 'baixo')
    p.mao = [(2, 11), (4, 7)]  # escudo na frente do peito
    q = e.quadro('baixo', p)
    return q


if __name__ == '__main__':
    gerar()
    print('ok')
