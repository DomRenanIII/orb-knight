"""Arte v4 (Orb of Fury): zumbi, esqueleto, criatura sombria, chefes das masmorras,
tiles e objetos das masmorras e as camadas da nova tela inicial (orb sombrio)."""
import math, os
import numpy as np
from PIL import Image
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, ROOT
from inimigos import massa, pintar, sombra
import construcoes as C
from mundo_arte import c4

DIRS = ('baixo', 'cima', 'direita', 'esquerda')
OLHAR = {'baixo': (0, 1), 'cima': (0, -1), 'direita': (1, 0), 'esquerda': (-1, 0)}


def mao(t, x, y, c, cont=CONTORNO, r=2.6):
    m = Tela(t.w, t.h)
    m.circulo(x, y, r, c)
    m.contornar(cont)
    t.colar(m)


def brilho(t, x, y, r, cor, forca=70):
    for k in range(4, 0, -1):
        g = Tela(t.w, t.h)
        g.circulo(x, y, r * k / 2.2, (cor[0], cor[1], cor[2], int(forca / k)))
        t.colar(g)


def morte_padrao(fq, n=7, sobe=False):
    fr = []
    for i in range(n):
        q = fq(i)
        q.alpha(max(0.0, 1 - i * 0.14))
        fr.append(q.deslocar(0, -i * 2 if sobe else i))
    return fr


# ============================================================== ZUMBI
ZUMBI = ((106, 128, 86, 255), (52, 66, 48, 255), (150, 168, 118, 255))


def zumbi_quadro(fase=0, d='baixo', tipo='normal', flash=None, ataque=0.0, alpha=1.0, S=64, esc=1.0, pal=ZUMBI):
    t = Tela(S, S)
    k = S / 64.0
    trope = math.sin(fase / 8 * math.tau)
    cx = S / 2 + trope * 1.5 * k
    cy = S * 0.54 - abs(math.sin(fase / 8 * math.tau)) * 1.5 * k
    ox, oy = OLHAR[d]
    cx += ox * ataque * 6 * k
    cy += oy * ataque * 4 * k
    sombra(t, S / 2 + 1, S * 0.86, 14 * k * esc)
    base, esc_, cla = pal
    if flash:
        base = esc_ = cla = flash
    rx, ry = 14 * k * esc, 13.5 * k * esc
    # braços estendidos para frente (atrás do corpo quando de costas)
    def bracos(frente):
        for lado in (-1, 1):
            alc = (9 + ataque * 8 + (trope * lado) * 1.5) * k
            if d == 'baixo':
                sx, sy = cx + lado * rx * 0.85, cy + 2 * k
                hx, hy = cx + lado * (rx * 0.55 + 2 * k), cy + 4 * k + alc * 0.5
            elif d == 'cima':
                sx, sy = cx + lado * rx * 0.85, cy - 2 * k
                hx, hy = cx + lado * (rx * 0.55 + 2 * k), cy - ry * 0.4 - alc * 0.35
            else:
                sx, sy = cx + ox * rx * 0.1, cy + (6 + lado * 2) * k
                hx, hy = cx + ox * (rx * 0.8 + alc), cy + (5 + lado * 2) * k
            if frente:
                b = Tela(t.w, t.h)
                b.linha(sx, sy, hx, hy, esc_ if not flash else flash, largura=3.4 * k)
                b.contornar(CONTORNO)
                t.colar(b)
                for dd in (-1, 0, 1):  # dedos
                    t.set(hx + dd * 1.5 * k, hy + 2.4 * k, CONTORNO)
                mao(t, hx, hy, base if not flash else flash, r=3.0 * k)
                if not flash:
                    t.set(hx - 1, hy - 1, cla)
    if d == 'cima':
        bracos(True)
    m = massa(S, S, cx, cy, rx, ry)
    t.colar(pintar(m, base, esc_, cla, brilho=not flash))
    if not flash:
        # pele podre: manchas, pontos costurados e osso aparente
        for (x, y) in [(-6, 6), (5, -7), (8, 4)]:
            t.circulo(cx + x * k, cy + y * k, 2.2 * k, (78, 92, 62, int(255 * alpha)))
        t.circulo(cx + 7 * k, cy - 5 * k, 2.4 * k, (222, 212, 188, 255))
        t.set(cx + 7 * k, cy - 5 * k, (160, 150, 130, 255))
        for i in range(5):
            x = cx - 9 * k + i * 2 * k
            t.set(x, cy + 7 * k + (i % 2), (40, 30, 30, 255))
        # trapo de pano no "pé"
        for i in range(7):
            t.set(cx - 6 * k + i * 2 * k, cy + ry - 1 - (i % 2), (90, 64, 48, 255))
    if d != 'cima':
        if tipo == 'normal':
            ex = cx + ox * 4 * k
            ey = cy - 2 * k
            # olho bom (leitoso) e órbita vazia com brasa
            t.circulo(ex - 5 * k, ey, 3.4 * k, CONTORNO)
            t.circulo(ex - 5 * k, ey, 2.6 * k, (236, 238, 206, 255))
            t.set(ex - 5 * k, ey + 1 * k, (150, 140, 40, 255))
            t.set(ex - 4 * k, ey + 1 * k, (150, 140, 40, 255))
            t.circulo(ex + 5 * k, ey + 0.5 * k, 3.0 * k, (16, 8, 10, 255))
            t.set(ex + 5 * k, ey + 0.5 * k, (255, 80, 40, 255))
            t.set(ex + 5 * k + 1, ey + 0.5 * k, (255, 160, 80, 255))
            # pálpebra caída
            for i in range(5):
                t.set(ex - 7 * k + i * k, ey - 2.4 * k, esc_)
            # boca aberta com dentes
            ab = 1 + int(ataque * 3)
            for i in range(7):
                for j in range(ab + 1):
                    t.set(ex - 3 * k + i * k, ey + 5 * k + j * k, (34, 12, 18, 255))
            for i in range(0, 7, 2):
                t.set(ex - 3 * k + i * k, ey + 5 * k, (230, 220, 190, 255))
        elif tipo in ('dor', 'x'):
            ex, ey = cx, cy - 2 * k
            for lado in (-1, 1):
                for i in range(4):
                    t.set(ex + lado * 5 * k - 2 * k + i * k, ey - 1 * k + i * k, PRETO)
                    t.set(ex + lado * 5 * k + 1 * k - i * k, ey - 1 * k + i * k, PRETO)
    if d != 'cima':
        bracos(True)
    if alpha < 1:
        t.alpha(alpha)
    return t


def zumbi(pasta=ROOT + '/inimigos/zumbi'):
    os.makedirs(pasta, exist_ok=True)
    for d in DIRS:
        salvar_tira([zumbi_quadro(i, d) for i in range(8)], f'{pasta}/andar_{d}.png')
    seq = [0.0, -0.3, -0.5, 0.6, 1.0, 1.0, 0.5]
    salvar_tira([zumbi_quadro(i, 'baixo', ataque=a) for i, a in enumerate(seq)], f'{pasta}/ataque.png')
    salvar_tira([zumbi_quadro(0, 'baixo', 'dor', flash=BRANCO), zumbi_quadro(1, 'baixo', 'dor'), zumbi_quadro(2, 'baixo', 'dor')],
                f'{pasta}/dano.png')
    fr = []
    for i in range(8):
        q = zumbi_quadro(0, 'baixo', 'x')
        # desaba: achata e afunda
        h = max(0.15, 1 - i * 0.12)
        img = q.imagem()
        nova = img.resize((64, max(1, int(64 * h))), Image.NEAREST)
        t = Tela(64, 64)
        t2 = Tela(nova.width, nova.height)
        t2.px = np.array(nova)
        t.colar(t2, 0, 64 - nova.height - 6)
        t.alpha(1 - i * 0.08)
        fr.append(t)
    salvar_tira(fr, f'{pasta}/morte.png')
    # levantar = morte ao contrário
    salvar_tira(list(reversed(fr[:6])), f'{pasta}/levantar.png')


# ============================================================== ESQUELETO
OSSO = ((222, 212, 190, 255), (138, 124, 104, 255), (250, 246, 232, 255))


def espada_ferrugem(t, hx, hy, ang, comp, k=1.0, lamina=(160, 160, 172, 255), fio=(214, 214, 224, 255)):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    px, py = -dy, dx
    e = Tela(t.w, t.h)
    for i in range(int(comp * 2)):
        s = i * 0.5
        bx, by = hx + dx * (s + 3 * k), hy + dy * (s + 3 * k)
        for w in (-1, 0, 1):
            if s > comp - 2 and w != 0:
                continue
            c = fio if w == -1 else lamina
            if (i * 7) % 11 == 0 and w == 1:
                c = (140, 84, 52, 255)  # ferrugem
            e.setf(bx + px * w * k + 0.5, by + py * w * k + 0.5, c)
    for w in range(-3, 4):
        e.setf(hx + dx * 2 * k + px * w * k + 0.5, hy + dy * 2 * k + py * w * k + 0.5, (96, 70, 44, 255))
    e.contornar(CONTORNO)
    t.colar(e)


def escudo(t, x, y, k=1.0):
    e = Tela(t.w, t.h)
    e.circulo(x, y, 6.5 * k, (40, 30, 24, 255))
    e.circulo(x, y, 5.5 * k, (112, 74, 44, 255))
    e.anel(x, y, 5.5 * k, 1.2, (150, 150, 160, 255))
    e.circulo(x, y, 1.6 * k, (190, 190, 200, 255))
    e.contornar(CONTORNO)
    t.colar(e)


def esqueleto_quadro(fase=0, d='baixo', tipo='normal', flash=None, ang_espada=None, alpha=1.0, S=64, esc=1.0,
                     coroa=False, rastro=0.0, olho=(255, 60, 40, 255), pal=OSSO):
    t = Tela(S, S)
    k = S / 64.0
    pulo = abs(math.sin(fase / 8 * math.tau)) * 2 * k
    cx, cy = S / 2, S * 0.54 - pulo
    ox, oy = OLHAR[d]
    sombra(t, S / 2 + 1, S * 0.86, 12 * k * esc)
    base, esc_, cla = pal
    if flash:
        base = esc_ = cla = flash
    rx, ry = 12.5 * k * esc, 13 * k * esc
    ang = ang_espada if ang_espada is not None else (-60 + math.sin(fase / 8 * math.tau) * 8)
    hand_r = (cx + 13 * k * esc, cy + 5 * k)
    hand_l = (cx - 13 * k * esc, cy + 5 * k)
    if d == 'direita':
        hand_r = (cx + 10 * k * esc, cy + 6 * k)
        hand_l = (cx - 6 * k * esc, cy + 7 * k)
    elif d == 'esquerda':
        hand_r = (cx + 6 * k * esc, cy + 7 * k)
        hand_l = (cx - 10 * k * esc, cy + 6 * k)
    if d == 'cima':
        escudo(t, hand_l[0], hand_l[1], k * esc)
        espada_ferrugem(t, hand_r[0], hand_r[1], ang, 17 * k * esc, k * esc)
    # rastro do golpe
    if rastro > 0 and not flash:
        r = Tela(S, S)
        for a in range(-110, 40, 4):
            rr = 20 * k * esc
            for w in range(3):
                r.set(hand_r[0] + math.cos(math.radians(a)) * (rr + w * 2 * k), hand_r[1] + math.sin(math.radians(a)) * (rr + w * 2 * k),
                      (255, 240, 220, int(160 * rastro * (1 - w * 0.3))))
        t.colar(r)
    # crânio-orb
    m = massa(S, S, cx, cy, rx, ry)
    # mandíbula estreita embaixo
    ys, xs = np.mgrid[0:S, 0:S]
    m &= ~((ys > cy + ry * 0.55) & (np.abs(xs + 0.5 - cx) > rx * 0.55))
    t.colar(pintar(m, base, esc_, cla, brilho=not flash))
    if not flash and d != 'cima':
        ex = cx + ox * 3 * k
        ey = cy - 1.5 * k
        for lado in (-1, 1):
            t.elipse(ex + lado * 4.5 * k, ey, 3.2 * k, 3.6 * k, (18, 10, 14, 255))
            if tipo == 'normal':
                t.set(ex + lado * 4.5 * k, ey + 0.5 * k, olho)
                g = Tela(S, S)
                g.circulo(ex + lado * 4.5 * k, ey + 0.5 * k, 2.4 * k, (olho[0], olho[1], olho[2], 70))
                t.colar(g)
        # nariz
        t.set(ex, ey + 4 * k, (40, 26, 24, 255))
        t.set(ex - k, ey + 5 * k, (40, 26, 24, 255))
        t.set(ex + k, ey + 5 * k, (40, 26, 24, 255))
        # dentes
        for i in range(-3, 4):
            t.set(ex + i * 1.4 * k, ey + 8 * k, (60, 40, 34, 255) if i % 2 else cla)
            t.set(ex + i * 1.4 * k, ey + 9 * k, esc_)
        # rachadura
        for i in range(4):
            t.set(cx - 6 * k + i * k, cy - 9 * k + (i % 2) * k, esc_)
    elif not flash:
        for i in range(4):
            t.set(cx - 2 * k + i * k, cy - 8 * k + (i % 2), esc_)
    if coroa and not flash:
        topo = cy - ry
        c = Tela(S, S)
        for x in range(int(-8 * k), int(8 * k) + 1):
            for y in range(int(3 * k)):
                c.set(cx + x, topo - y + k, (120, 96, 40, 255))
        for p in (-8, -3, 3, 8):
            for y in range(int(6 * k)):
                c.set(cx + p * k, topo - 2 * k - y, (150, 120, 50, 255))
                c.set(cx + p * k + 1, topo - 2 * k - y, (96, 70, 30, 255))
        c.set(cx, topo, (150, 40, 220, 255))
        c.contornar(CONTORNO)
        t.colar(c)
    if d != 'cima':
        if d != 'esquerda':
            escudo(t, hand_l[0], hand_l[1], k * esc)
        espada_ferrugem(t, hand_r[0], hand_r[1], ang, 17 * k * esc, k * esc)
        if d == 'esquerda':
            escudo(t, hand_l[0], hand_l[1], k * esc)
        mao(t, hand_r[0], hand_r[1], esc_, r=2.2 * k)
    if alpha < 1:
        t.alpha(alpha)
    return t


def esqueleto(pasta=ROOT + '/inimigos/esqueleto'):
    os.makedirs(pasta, exist_ok=True)
    for d in DIRS:
        salvar_tira([esqueleto_quadro(i, d) for i in range(8)], f'{pasta}/andar_{d}.png')
    angs = [-60, -100, -130, -140, 10, 40, 30, -30]
    rast = [0, 0, 0, 0, 1.0, 0.7, 0.3, 0]
    salvar_tira([esqueleto_quadro(0, 'baixo', ang_espada=a, rastro=r) for a, r in zip(angs, rast)], f'{pasta}/ataque.png')
    salvar_tira([esqueleto_quadro(0, 'baixo', 'dor', flash=BRANCO), esqueleto_quadro(1, 'baixo', 'dor'),
                 esqueleto_quadro(2, 'baixo', 'dor')], f'{pasta}/dano.png')
    # bloqueio: escudo na frente
    q = esqueleto_quadro(0, 'baixo')
    escudo(q, 32, 40, 1.25)
    salvar_tira([q, q], f'{pasta}/bloqueio.png')
    # morte: desmonta em ossos
    fr = []
    for i in range(7):
        q = Tela(64, 64)
        if i < 2:
            q = esqueleto_quadro(0, 'baixo', 'x')
            q = q.deslocar(0, i * 2)
        else:
            sombra(q, 33, 55, 10)
            for j in range(7):
                a = j * 52 + i * 9
                r = 4 + (i - 2) * 3 + (j % 3)
                x = 32 + math.cos(math.radians(a)) * r
                y = 50 + math.sin(math.radians(a)) * r * 0.4
                o = Tela(64, 64)
                o.linha(x - 2, y, x + 2, y + (1 if j % 2 else -1), OSSO[0], largura=2)
                o.contornar(CONTORNO)
                q.colar(o)
            cr = Tela(64, 64)
            cr.circulo(32 + (i - 2) * 2, 48 + (i - 2) * 0.5, 5, OSSO[0])
            cr.set(30 + (i - 2) * 2, 47, (20, 10, 14, 255)); cr.set(34 + (i - 2) * 2, 47, (20, 10, 14, 255))
            cr.contornar(CONTORNO)
            q.colar(cr)
            q.alpha(max(0.2, 1 - (i - 2) * 0.12))
        fr.append(q)
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== CRIATURA SOMBRIA (Rastejante Umbral)
SOMBRA = ((26, 18, 38, 255), (10, 6, 16, 255), None)
OLHO_UMBRA = (190, 130, 255, 255)


def sombra_quadro(fase=0, d='baixo', tipo='normal', flash=None, garras=0.0, alpha=1.0, S=64, esc=1.0, boca=0.0):
    t = Tela(S, S)
    k = S / 64.0
    f = fase / 8 * math.tau
    cx, cy = S / 2, S * 0.5 + math.sin(f) * 1.5 * k
    ox, oy = OLHAR[d]
    sombra(t, S / 2, S * 0.86, 13 * k * esc, 140)
    base, esc_, cla = SOMBRA
    if flash:
        base = esc_ = flash
        cla = None
    rx, ry = 13 * k * esc, 12 * k * esc
    m = massa(S, S, cx, cy, rx, ry)
    ys, xs = np.mgrid[0:S, 0:S]
    # fiapos de fumaça embaixo e espinhos em cima
    for i in range(7):
        x0 = cx - rx + i * rx / 3.0
        ond = math.sin(f + i * 1.7) * 2 * k
        comp = (7 + (i % 3) * 3) * k
        m |= ((xs + 0.5 - (x0 + ond)) ** 2 / (2.4 * k) ** 2 + (ys + 0.5 - (cy + ry * 0.6 + comp / 2)) ** 2 / (comp / 2) ** 2 <= 1) & (ys > cy)
    for i in range(4):
        a = math.radians(-150 + i * 40 + math.sin(f + i) * 6)
        for s in range(int(6 * k)):
            r = ry + s
            m[np.clip(int(cy + math.sin(a) * r), 0, S - 1), np.clip(int(cx + math.cos(a) * r), 0, S - 1)] = True
    t.colar(pintar(m, base, esc_, cla, brilho=False, contorno=(8, 2, 14, 255)))
    # garras longas
    if not flash:
        for lado in (-1, 1):
            hx = cx + lado * (rx + 2 * k + garras * 7 * k)
            hy = cy + 4 * k - garras * 6 * k
            g = Tela(S, S)
            for j in range(3):
                a = math.radians((70 if lado > 0 else 110) - garras * 70 * lado * -1 + (j - 1) * 16)
                g.linha(hx, hy, hx + math.cos(a) * 9 * k, hy + math.sin(a) * 9 * k, (220, 200, 255, 255))
            g.contornar((8, 2, 14, 255))
            t.colar(g)
            mao(t, hx, hy, base, cont=(8, 2, 14, 255), r=2.4 * k)
    if d != 'cima' and not flash:
        ex = cx + ox * 4 * k
        ey = cy - 2 * k
        olhos = [(-5, 0), (5, 0), (0, -4)] if tipo == 'normal' else [(-5, 0), (5, 0)]
        for (x, y) in olhos:
            if tipo == 'normal':
                brilho(t, ex + x * k, ey + y * k, 3.5 * k, OLHO_UMBRA[:3], 140)
                t.circulo(ex + x * k, ey + y * k, 1.6 * k, OLHO_UMBRA)
                t.set(ex + x * k, ey + y * k, (255, 255, 255, 255))
                t.set(ex + x * k - 1, ey + y * k, (255, 255, 255, 255))
            else:
                t.set(ex + x * k, ey + y * k, (120, 80, 160, 255))
        # boca rasgada
        if boca > 0:
            for i in range(-5, 6):
                for j in range(int(1 + boca * 3 * k)):
                    t.set(ex + i * k, ey + 6 * k + j - abs(i) * 0.3 * k, (6, 0, 10, 255))
            for i in range(-5, 6, 2):
                t.set(ex + i * k, ey + 6 * k - abs(i) * 0.3 * k, (240, 230, 255, 255))
    if alpha < 1:
        t.alpha(alpha)
    return t


def criatura_sombria(pasta=ROOT + '/inimigos/sombra'):
    os.makedirs(pasta, exist_ok=True)
    for d in DIRS:
        salvar_tira([sombra_quadro(i, d) for i in range(8)], f'{pasta}/andar_{d}.png')
    seq = [(0.0, 0.0), (0.4, 0.4), (0.9, 0.8), (1.0, 1.0), (-0.4, 1.0), (1.0, 1.0), (-0.4, 0.6), (0.2, 0.2)]
    salvar_tira([sombra_quadro(i, garras=g, boca=b) for i, (g, b) in enumerate(seq)], f'{pasta}/ataque.png')
    salvar_tira([sombra_quadro(0, tipo='dor', flash=(235, 220, 255, 255)), sombra_quadro(2, tipo='dor'),
                 sombra_quadro(4, tipo='dor')], f'{pasta}/dano.png')
    fr = []
    for i in range(8):
        q = sombra_quadro(i, tipo='x')
        img = q.imagem().resize((64, max(1, int(64 * (1 - i * 0.1)))), Image.NEAREST)
        t = Tela(64, 64)
        t2 = Tela(img.width, img.height)
        t2.px = np.array(img)
        t.colar(t2, int(i * 0.5), 64 - img.height - 4)
        t.alpha(1 - i * 0.12)
        fr.append(t)
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== CHEFES DAS MASMORRAS (96 px)
def rei_ossudo(pasta=ROOT + '/inimigos/rei_ossudo'):
    """Ossian, o Rei Sem Carne: crânio coroado, olhos violeta, espadão."""
    os.makedirs(pasta, exist_ok=True)
    pal = ((206, 194, 170, 255), (118, 102, 86, 255), (240, 232, 214, 255))
    kw = dict(S=96, esc=1.0, coroa=True, olho=(190, 110, 255, 255), pal=pal)
    for d in DIRS:
        salvar_tira([esqueleto_quadro(i, d, **kw) for i in range(8)], f'{pasta}/andar_{d}.png')
    angs = [-60, -120, -150, -160, -160, 20, 50, 40, 0]
    rast = [0, 0, 0, 0, 0, 1, 0.8, 0.4, 0]
    salvar_tira([esqueleto_quadro(0, 'baixo', ang_espada=a, rastro=r, **kw) for a, r in zip(angs, rast)], f'{pasta}/ataque.png')
    salvar_tira([esqueleto_quadro(0, 'baixo', 'dor', flash=BRANCO, **kw), esqueleto_quadro(1, 'baixo', 'dor', **kw),
                 esqueleto_quadro(2, 'baixo', 'dor', **kw)], f'{pasta}/dano.png')
    fr = []
    for i in range(9):
        q = esqueleto_quadro(0, 'baixo', 'x', **kw)
        img = q.imagem().resize((96, max(1, int(96 * (1 - i * 0.09)))), Image.NEAREST)
        t = Tela(96, 96)
        t2 = Tela(img.width, img.height)
        t2.px = np.array(img)
        t.colar(t2, 0, 96 - img.height - 8)
        t.alpha(1 - i * 0.1)
        fr.append(t)
    salvar_tira(fr, f'{pasta}/morte.png')


def devorador(pasta=ROOT + '/inimigos/devorador'):
    """A Fome Sem Rosto: uma massa de sombra com bocarra cheia de dentes."""
    os.makedirs(pasta, exist_ok=True)
    kw = dict(S=96, esc=1.25)
    for d in DIRS:
        salvar_tira([sombra_quadro(i, d, boca=0.6, **kw) for i in range(8)], f'{pasta}/andar_{d}.png')
    seq = [(0.0, 0.6), (0.3, 1.0), (0.8, 1.6), (1.0, 2.2), (1.0, 2.2), (-0.4, 2.0), (0.5, 1.2), (0.0, 0.8)]
    salvar_tira([sombra_quadro(i, garras=g, boca=b, **kw) for i, (g, b) in enumerate(seq)], f'{pasta}/ataque.png')
    salvar_tira([sombra_quadro(0, tipo='dor', flash=(235, 220, 255, 255), **kw), sombra_quadro(2, tipo='dor', **kw),
                 sombra_quadro(4, tipo='dor', **kw)], f'{pasta}/dano.png')
    fr = []
    for i in range(9):
        q = sombra_quadro(i, tipo='x', **kw)
        q.alpha(1 - i * 0.1)
        fr.append(q.deslocar(0, -i * 3))
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== MASMORRAS: tiles 32 px + objetos
DG = ROOT + '/masmorra/arte'
TEMAS = {
    # chão (base, junta, detalhe), parede (topo, tijolo, junta, musgo)
    'catacumba': ((62, 54, 56), (46, 40, 44), (88, 78, 72), (40, 32, 38), (128, 104, 94), (52, 40, 42), (70, 96, 56)),
    'poco': ((44, 38, 60), (32, 28, 46), (76, 62, 104), (32, 24, 48), (98, 76, 136), (40, 30, 58), (140, 80, 200)),
}


def _ruido(seed, tam=32):
    rng = np.random.RandomState(seed)
    return rng.rand(tam, tam)


def tile_chao(tema, var):
    b, j, det = [c4(c) for c in TEMAS[tema][:3]]
    t = Tela(32, 32)
    r = _ruido(var * 7 + 3)
    rl = np.random.RandomState(var * 13 + 1).rand(4)
    for y in range(32):
        for x in range(32):
            laje = (y // 16) * 2 + ((x + (8 if var % 2 else 0)) % 32) // 16
            k = 0.9 + rl[laje] * 0.2 - (0.06 if (x % 16 in (1, 2) or y % 16 in (1, 2)) else 0)
            c = c4(tuple(int(v * k) for v in TEMAS[tema][0]))
            if r[y, x] > 0.965:
                c = det
            elif r[y, x] < 0.025:
                c = j
            t.set(x, y, c)
    # lajes 16x16 desencontradas
    for y in (0, 16):
        for x in range(32):
            t.set(x, y, j)
    off = 8 if var % 2 else 0
    for y in range(32):
        t.set((off + (0 if y < 16 else 16)) % 32, y, j)
    if var == 2:
        for i in range(9):  # rachadura
            t.set(6 + i, 20 + (i % 3) - i // 3, j)
    if var == 3:
        for (x, y) in [(22, 6), (23, 6), (22, 7), (9, 25)]:  # ossinhos
            t.set(x, y, c4((200, 190, 170)))
    return t


def tile_parede_topo(tema, var):
    topo = c4(TEMAS[tema][3])
    t = Tela(32, 32)
    r = _ruido(var * 11 + 5)
    for y in range(32):
        for x in range(32):
            k = 1.0 + (r[y, x] - 0.5) * 0.25
            if x <= 1 or y <= 1:
                k *= 1.45   # bisel claro (bloco de pedra)
            elif x >= 30 or y >= 30:
                k *= 0.55   # bisel escuro
            t.set(x, y, c4(tuple(min(255, int(v * k)) for v in TEMAS[tema][3])))
    return t


def tile_parede_face(tema, var):
    _, _, _, topo, tij, junta, musgo = TEMAS[tema]
    t = Tela(32, 32)
    for y in range(32):
        for x in range(32):
            t.set(x, y, c4(junta))
    for row in range(4):
        off = 4 if row % 2 else 0
        for col in range(-1, 4):
            x0 = col * 10 + off
            y0 = row * 8
            for y in range(y0 + 1, y0 + 7):
                for x in range(x0 + 1, x0 + 9):
                    sh = 0.75 + 0.25 * (y - y0) / 7 + (0.08 if (col + row + var) % 3 == 0 else 0)
                    sh *= 0.55 + 0.45 * (y / 32)
                    t.set(x, y, c4(tuple(min(255, int(v * sh)) for v in tij)))
    # borda escura no topo e musgo pingando
    for x in range(32):
        t.set(x, 0, c4(topo))
        t.set(x, 1, c4(topo))
    rng = np.random.RandomState(var + 40)
    for i in range(3 + var):
        x = rng.randint(0, 32)
        for y in range(rng.randint(2, 8)):
            t.set(x, 2 + y, c4(musgo))
    return t


def atlas():
    """dungeon_atlas.png: 8 colunas x 4 linhas de 32 px.
    linha tema*2: chão 0-3, parede topo 4-5, parede face 6-7
    linha tema*2+1: reservado (variações extras de chão)"""
    os.makedirs(DG, exist_ok=True)
    img = Image.new('RGBA', (32 * 8, 32 * 4), (0, 0, 0, 0))
    for ti, tema in enumerate(TEMAS):
        for v in range(4):
            img.paste(tile_chao(tema, v).imagem(), (v * 32, ti * 64))
            img.paste(tile_chao(tema, v + 4).imagem(), (v * 32, ti * 64 + 32))
        for v in range(2):
            img.paste(tile_parede_topo(tema, v).imagem(), ((4 + v) * 32, ti * 64))
            img.paste(tile_parede_face(tema, v).imagem(), ((6 + v) * 32, ti * 64))
    img.save(f'{DG}/atlas.png')


def bau(aberto):
    t = Tela(32, 32)
    sombra(t, 16, 27, 12)
    m = Tela(32, 32)
    m.retangulo(5, 14, 26, 26, c4((96, 60, 34)))
    if aberto:
        m.retangulo(5, 6, 26, 12, c4((70, 42, 24)))
        m.retangulo(7, 13, 24, 15, c4((20, 10, 8)))
        brilho(m, 16, 13, 6, (255, 210, 120), 120)
    else:
        m.retangulo(5, 9, 26, 14, c4((120, 76, 42)))
    for x in (5, 26):
        m.retangulo(x - 1, 9 if not aberto else 6, x, 26, c4((150, 150, 160)))
    m.retangulo(5, 18, 26, 19, c4((150, 150, 160)))
    m.retangulo(14, 15, 17, 19, c4((226, 178, 64)))
    m.contornar(CONTORNO)
    t.colar(m)
    return t


def espinhos(f):
    t = Tela(32, 32)
    for y in range(4, 28):
        for x in range(4, 28):
            t.set(x, y, c4((30, 24, 28)))
    for (x, y) in [(9, 10), (16, 10), (23, 10), (9, 17), (16, 17), (23, 17), (9, 24), (16, 24), (23, 24)]:
        t.set(x, y, c4((10, 6, 8)))
        alt = [0, 2, 6, 7][f]
        for k in range(alt):
            t.set(x, y - k, c4((200, 200, 210) if k < alt - 1 else (255, 255, 255)))
            if alt > 3 and k < alt - 2:
                t.set(x + 1, y - k, c4((120, 120, 130)))
        if f == 3:
            t.set(x, y - alt + 1, c4((170, 20, 30)))
    return t


def tocha(f):
    t = Tela(16, 32)
    brilho(t, 8, 10, 7 + (f % 2), (255, 150, 60), 60)
    m = Tela(16, 32)
    m.retangulo(7, 16, 9, 28, c4((80, 50, 30)))
    m.retangulo(5, 14, 11, 16, c4((110, 110, 120)))
    m.contornar(CONTORNO)
    t.colar(m)
    C.chama(t, 8, 14, f, 1.3)
    return t


def grade():
    t = Tela(32, 32)
    m = Tela(32, 32)
    for x in range(3, 32, 7):
        m.retangulo(x, 0, x + 2, 31, c4((70, 70, 80)))
        m.set(x, 0, c4((140, 140, 150)))
    for y in (6, 24):
        m.retangulo(0, y, 31, y + 2, c4((56, 56, 64)))
    m.contornar(CONTORNO)
    t.colar(m)
    return t


def escada():
    t = Tela(32, 32)
    for i in range(6):
        c = c4(tuple(int(v * (1 - i * 0.14)) for v in (110, 100, 96)))
        t.retangulo(3 + i, 4 + i * 4, 28 - i, 7 + i * 4, c)
        t.retangulo(3 + i, 7 + i * 4, 28 - i, 7 + i * 4, c4((20, 14, 18)))
    return t


def portal(f):
    t = Tela(48, 48)
    brilho(t, 24, 24, 14, (170, 80, 255), 110)
    for r in range(4):
        a0 = f * 0.4 + r * 1.6
        for s in range(40):
            a = a0 + s * 0.15
            rr = 17 - s * 0.38
            t.set(24 + math.cos(a) * rr, 24 + math.sin(a) * rr * 0.8, c4((210, 160, 255) if s % 3 else (255, 255, 255)))
    t.circulo(24, 24, 5, c4((20, 0, 40)))
    return t


def entrada(tema):
    """Entrada de masmorra no mundo: arco de pedra afundando com escadas e caveiras."""
    W, H = 96, 80
    t = Tela(W, H)
    sombra(t, 48, 72, 40, 120)
    m = Tela(W, H)
    pedra = (82, 74, 78) if tema == 'catacumba' else (66, 56, 84)
    esc = (44, 38, 44) if tema == 'catacumba' else (34, 26, 48)
    for x in range(W):
        for y in range(H):
            dx, dy = (x - 48) / 44, (y - 50) / 34
            if dx * dx + dy * dy <= 1.0 and y < 74:
                m.set(x, y, c4(pedra if (x * 3 + y * 5) % 17 else esc))
    # buraco escuro em arco
    for x in range(W):
        for y in range(H):
            dx, dy = (x - 48) / 22, (y - 56) / 26
            if dx * dx + dy * dy <= 1.0 and y < 74:
                m.set(x, y, c4((6, 4, 8)))
    for i in range(5):  # degraus descendo
        m.retangulo(30 + i * 2, 60 + i * 3, 66 - i * 2, 61 + i * 3, c4(tuple(int(v * (0.55 - i * 0.09)) for v in pedra)))
    for (x, y) in [(18, 40), (78, 42), (48, 22)]:  # caveiras
        m.circulo(x, y, 4, c4((210, 200, 180)))
        m.set(x - 1, y, c4((20, 10, 10))); m.set(x + 1, y, c4((20, 10, 10)))
    m.contornar(CONTORNO)
    t.colar(m)
    cor = (255, 120, 60) if tema == 'catacumba' else (170, 90, 255)
    brilho(t, 48, 62, 10, cor, 70)
    return t


def pilha_ossos():
    t = Tela(32, 24)
    sombra(t, 16, 20, 12)
    m = Tela(32, 24)
    for (x, y, a) in [(8, 17, 20), (18, 18, -30), (24, 15, 60), (12, 13, -10)]:
        m.linha(x - 4, y, x + 4, y + a / 20, c4((210, 200, 180)), largura=2)
    m.circulo(16, 12, 4, c4((222, 212, 190)))
    m.set(15, 12, c4((20, 10, 14))); m.set(17, 12, c4((20, 10, 14)))
    m.contornar(CONTORNO)
    t.colar(m)
    return t


def cristal_umbral(f):
    t = Tela(24, 32)
    brilho(t, 12, 16, 9, (170, 80, 255), 60 + 20 * (f % 2))
    m = Tela(24, 32)
    for (x, h, w) in [(12, 22, 4), (7, 13, 3), (17, 15, 3)]:
        for k in range(h):
            ww = w * (1 - k / h)
            for xx in range(int(-ww), int(ww) + 1):
                m.set(x + xx, 29 - k, c4((150, 90, 230) if xx < 0 else (90, 40, 170)))
    m.contornar(CONTORNO)
    t.colar(m)
    return t


def masmorra():
    atlas()
    salvar_tira([bau(False), bau(True)], f'{DG}/bau.png')
    salvar_tira([espinhos(f) for f in range(4)], f'{DG}/espinhos.png')
    salvar_tira([tocha(f) for f in range(6)], f'{DG}/tocha.png')
    salvar_tira([grade()], f'{DG}/grade.png')
    salvar_tira([escada()], f'{DG}/escada.png')
    salvar_tira([portal(f) for f in range(8)], f'{DG}/portal.png')
    salvar_tira([entrada('catacumba')], f'{DG}/entrada_catacumba.png')
    salvar_tira([entrada('poco')], f'{DG}/entrada_poco.png')
    salvar_tira([pilha_ossos()], f'{DG}/pilha_ossos.png')
    salvar_tira([cristal_umbral(f) for f in range(4)], f'{DG}/cristal.png')


if __name__ == '__main__':
    # os monstros agora são humanoides: veja humanos.py (as funções acima ficaram só como referência)
    masmorra()
    print('ok')
