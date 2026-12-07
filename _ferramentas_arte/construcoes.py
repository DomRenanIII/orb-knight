"""Construções detalhadas e animadas: castelo (Cidadela do Orb), muros, torres e defesas especiais.
Mesmo estilo do Orb: contorno escuro, luz vindo de cima-esquerda, sombra na direita."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, AMARELO, ROOT, corpo, olhos
from inimigos import massa, pintar, sombra

OUT = ROOT + '/construcoes'

# paletas (base, escuro, claro, junta)
PEDRA = ((150, 144, 156), (100, 94, 112), (190, 186, 198), (70, 64, 82))
PEDRA_Q = ((168, 150, 128), (118, 100, 84), (204, 188, 162), (84, 68, 56))  # pedra quente (muralha)
TELHA = ((178, 48, 40), (118, 26, 30), (222, 98, 70))
MADEIRA = ((132, 84, 48), (88, 52, 30), (170, 116, 70))
FERRO = ((92, 96, 108), (52, 54, 66), (150, 156, 170))
MUSGO = ((92, 150, 70), (58, 108, 52))
OURO = ((236, 196, 70), (176, 128, 30), (255, 238, 150))


def c4(c, a=255):
    return (c[0], c[1], c[2], a)


def ruido(seed):
    return np.random.RandomState(seed)


# ---------------------------------------------------------------- blocos básicos
def parede(t, x0, y0, x1, y1, pal=PEDRA, alt_bloco=5, larg_bloco=8, seed=1, luz=True):
    """Parede de pedra com blocos de tamanhos variados, bisel claro em cima e sombra embaixo."""
    rng = ruido(seed)
    y = y0
    linha = 0
    while y <= y1:
        h = alt_bloco
        x = x0 - (rng.randint(0, larg_bloco) if linha % 2 else 0)
        while x <= x1:
            w = larg_bloco + rng.randint(-2, 3)
            tom = rng.randint(0, 6)
            base = pal[0] if tom < 4 else (pal[2] if tom == 4 else pal[1])
            for yy in range(y, min(y + h, y1 + 1)):
                for xx in range(max(x, x0), min(x + w, x1 + 1)):
                    c = base
                    if yy == y + h - 1 or xx == x + w - 1:
                        c = pal[3]  # junta
                    elif yy == y and luz:
                        c = pal[2]
                    elif yy == y + h - 2:
                        c = pal[1]
                    t.set(xx, yy, c4(c))
            x += w
        y += h
        linha += 1


def sombra_lateral(t, x0, y0, x1, y1, pal=PEDRA, largura=3):
    for y in range(y0, y1 + 1):
        for k in range(largura):
            p = t.get(x1 - k, y)
            if p[3] and p[:3] != pal[3]:
                t.set(x1 - k, y, c4(pal[1]))


def torre_redonda(t, cx, y0, y1, raio, pal=PEDRA, seed=1):
    """Cilindro de pedra: fileiras curvas, luz na esquerda, sombra na direita."""
    rng = ruido(seed)
    for y in range(y0, y1 + 1):
        fila = (y - y0) // 5
        off = (fila % 2) * 3
        for x in range(-raio, raio + 1):
            u = x / raio  # -1 .. 1
            # posição "angular" para curvar as juntas verticais
            ang = math.asin(max(-1, min(1, u)))
            col = int((ang + 1.6) * 6 + off)
            junta_v = col % 5 == 0
            junta_h = (y - y0) % 5 == 4
            if junta_h or junta_v:
                c = pal[3]
            elif u < -0.55:
                c = pal[2] if (y - y0) % 5 == 0 else pal[0]
            elif u > 0.45:
                c = pal[1]
            else:
                c = pal[0] if rng.rand() > 0.1 else pal[2]
            t.set(cx + x, y, c4(c))


def ameias(t, x0, x1, y, pal=PEDRA, alt=5, larg=4, vao=3):
    x = x0
    while x <= x1:
        for xx in range(x, min(x + larg, x1 + 1)):
            for yy in range(y - alt, y):
                c = pal[0]
                if yy == y - alt:
                    c = pal[2]
                if xx == min(x + larg, x1 + 1) - 1:
                    c = pal[1]
                t.set(xx, yy, c4(c))
        x += larg + vao
    for xx in range(x0, x1 + 1):
        t.set(xx, y, c4(pal[2]))
        t.set(xx, y + 1, c4(pal[1]))


def telhado_cone(t, cx, base_y, raio, altura, pal=TELHA):
    """Telhado cônico com fileiras de telhas e brilho na esquerda."""
    for k in range(altura + 1):
        y = base_y - k
        meia = raio * (1 - k / altura) + 1
        for x in range(int(-meia - 0.5), int(meia + 1.5)):
            u = x / max(meia, 0.5)
            fila = k // 3
            telha = ((x + fila * 2) % 4 == 0) and k % 3 != 2
            if k % 3 == 2:
                c = pal[1]
            elif u < -0.45:
                c = pal[2]
            elif u > 0.4:
                c = pal[1]
            else:
                c = pal[0]
            if telha and c == pal[0]:
                c = pal[1]
            t.set(cx + x, y, c4(c))
    # beiral
    for x in range(-raio - 2, raio + 3):
        t.set(cx + x, base_y + 1, c4(pal[1]))
        t.set(cx + x, base_y + 2, c4((60, 20, 24)))


def janela(t, x, y, w=3, h=5, acesa=1.0, arco=True):
    for yy in range(h):
        for xx in range(w):
            if arco and yy == 0 and xx in (0, w - 1):
                continue
            luz = (255, int(180 + 50 * acesa), int(60 + 40 * acesa))
            c = luz if acesa > 0 else (28, 22, 36)
            if yy == 0 or xx == 0:
                c = (255, 240, 170) if acesa > 0.5 else c
            t.set(x + xx, y + yy, c4(c))
    # moldura
    for yy in range(-1, h + 1):
        for xx in (-1, w):
            if t.get(x + xx, y + yy)[3]:
                t.set(x + xx, y + yy, c4((60, 52, 70)))
    for xx in range(-1, w + 1):
        t.set(x + xx, y + h, c4((60, 52, 70)))


def chama(t, x, y, f, escala=1.0):
    """Chama de tocha (4 fases)."""
    alt = [6, 7, 5, 8][f % 4] * escala
    oscila = [0, 1, 0, -1][f % 4]
    for k in range(int(alt) + 1):
        larg = max(0, (alt - k) * 0.45)
        cx = x + oscila * (k / max(alt, 1))
        for xx in range(int(-larg - 0.5), int(larg + 1.5)):
            u = abs(xx) / max(larg, 0.5)
            c = (255, 250, 200) if u < 0.4 and k < alt * 0.6 else ((255, 190, 50) if u < 0.8 else (230, 80, 20))
            t.set(cx + xx, y - k, c4(c))


def brilho(t, x, y, r, cor, alpha):
    g = Tela(t.w, t.h)
    g.circulo(x, y, r, (cor[0], cor[1], cor[2], alpha))
    g.circulo(x, y, r * 0.6, (cor[0], cor[1], cor[2], int(alpha * 1.3)))
    t.colar(g)


def bandeira(t, x, y, f, comp=10, alt=7, cor=(200, 30, 30), emblema=True):
    """Mastro + bandeira tremulando com um orbzinho no meio."""
    for yy in range(y, y + alt + 9):
        t.set(x, yy, c4((90, 60, 30)))
    t.set(x, y - 1, c4(OURO[0]))
    b = Tela(t.w, t.h)
    for xx in range(comp):
        o = math.sin((xx * 0.7) - f * 1.6) * 1.3 * (xx / comp)
        for yy in range(alt - (xx // 4)):
            c = cor if yy < alt - 2 - xx // 4 else (int(cor[0] * 0.6), int(cor[1] * 0.6), int(cor[2] * 0.6))
            if yy == 0:
                c = (min(255, cor[0] + 40), min(255, cor[1] + 40), min(255, cor[2] + 40))
            b.set(x + 1 + xx, y + yy + o, c4(c))
    b.contornar(c4(CONTORNO))
    t.colar(b)
    if emblema:
        ex, ey = x + 4, y + 2 + int(round(math.sin(3 * 0.7 - f * 1.6) * 1.3 * 0.3))
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
            t.set(ex + dx, ey + dy, c4((255, 236, 200)))


def estandarte(t, x, y, f, larg=8, alt=14):
    """Estandarte vermelho pendurado na muralha, com o símbolo do orb."""
    s = Tela(t.w, t.h)
    for yy in range(alt):
        balanço = int(round(math.sin(f * 1.57 + yy * 0.25) * (yy / alt) * 0.9))
        for xx in range(larg):
            c = (176, 30, 34) if xx < larg - 2 else (120, 20, 26)
            if xx == 0:
                c = (210, 60, 56)
            s.set(x + xx + balanço, y + yy, c4(c))
    # ponta em V
    for xx in range(larg):
        if abs(xx - (larg - 1) / 2) > 1.5:
            s.set(x + xx, y + alt, c4((176, 30, 34)))
    s.contornar(c4(CONTORNO))
    # varão dourado
    for xx in range(-1, larg + 1):
        s.set(x + xx, y - 1, c4(OURO[0]))
    # orb
    oc = x + larg // 2
    s.circulo(oc - 0.5, y + 6, 2.4, c4((255, 40, 40)))
    s.set(oc - 2, y + 5, c4(BRANCO))
    s.anel(oc - 0.5, y + 6, 3.3, 1, c4(OURO[0]))
    t.colar(s)


def musgo(t, x0, x1, y0, y1, seed=3, qtd=20):
    rng = ruido(seed)
    for i in range(qtd):
        x, y = rng.randint(x0, x1), rng.randint(y0, y1)
        if t.get(x, y)[3]:
            t.set(x, y, c4(MUSGO[0]))
            if t.get(x + 1, y)[3]:
                t.set(x + 1, y, c4(MUSGO[1]))


def hera(t, x, y0, comp, seed=1):
    rng = ruido(seed)
    xx = x
    for k in range(comp):
        xx += rng.choice([-1, 0, 0, 1])
        t.set(xx, y0 + k, c4((60, 120, 50)))
        if k % 2 == 0:
            t.set(xx + rng.choice([-1, 1]), y0 + k, c4((96, 168, 72)))


def rachaduras(t, regioes, seed=5, qtd=6):
    rng = ruido(seed)
    for i in range(qtd):
        x0, y0, x1, y1 = regioes[i % len(regioes)]
        x, y = rng.randint(x0, x1), rng.randint(y0, y1)
        for k in range(rng.randint(5, 10)):
            if t.get(x, y)[3]:
                t.set(x, y, c4((34, 28, 40)))
            x += rng.choice([-1, 0, 1])
            y += 1


def fumaca(t, x, y, f, n=4):
    for k in range(n):
        fase = (f + k * 2) % 8
        r = 2 + fase * 0.6
        yy = y - fase * 3.2
        xx = x + math.sin(fase * 0.8 + k) * 3
        a = int(170 * (1 - fase / 8))
        g = Tela(t.w, t.h)
        g.circulo(xx, yy, r, (70, 66, 72, a))
        t.colar(g)


# ---------------------------------------------------------------- CASTELO
def castelo(f, danificado=False):
    W, H = 160, 160
    t = Tela(W, H)
    sombra(t, 82, 146, 74, 120)
    c = Tela(W, H)
    # escadaria / base
    for y in range(136, 146):
        recuo = (y - 136) // 3
        for x in range(54 - recuo * 2, 106 + recuo * 2):
            c.set(x, y, c4(PEDRA_Q[2] if (y - 136) % 3 == 0 else PEDRA_Q[0]))
    # muralha frontal
    parede(c, 26, 92, 134, 136, PEDRA_Q, seed=11)
    sombra_lateral(c, 26, 92, 134, 136, PEDRA_Q, 2)
    ameias(c, 26, 134, 92, PEDRA_Q)
    # torre de menagem (centro, atrás)
    parede(c, 52, 38, 108, 92, PEDRA, seed=4)
    sombra_lateral(c, 52, 38, 108, 92, PEDRA, 4)
    ameias(c, 50, 110, 38, PEDRA, alt=6, larg=5, vao=3)
    c.contornar(c4(CONTORNO))
    t.colar(c)
    # torres redondas laterais (na frente da muralha)
    tr = Tela(W, H)
    for (tx, seed) in ((26, 2), (134, 7)):
        torre_redonda(tr, tx, 54, 136, 15, PEDRA, seed=seed)
        # parapeito
        for x in range(-17, 18):
            for y in range(50, 55):
                tr.set(tx + x, y, c4(PEDRA[2] if y == 50 else (PEDRA[0] if x < 10 else PEDRA[1])))
    tr.contornar(c4(CONTORNO))
    t.colar(tr)
    # telhados cônicos
    tl = Tela(W, H)
    for tx in (26, 134):
        telhado_cone(tl, tx, 48, 18, 30)
    tl.contornar(c4(CONTORNO))
    t.colar(tl)
    # janelas (piscam de leve)
    acesa = [1.0, 0.85, 1.0, 0.7, 1.0, 0.9, 0.75, 1.0][f % 8]
    for (x, y) in ((64, 52), (77, 52), (90, 52), (64, 70), (90, 70)):
        janela(t, x, y, 4, 7, acesa)
    for (x, y) in ((24, 70), (24, 98), (132, 70), (132, 98)):
        janela(t, x - 1, y, 3, 6, acesa * 0.9)
    # portão em arco com grade levadiça e portas de madeira
    p = Tela(W, H)
    gx0, gx1, gy0, gy1 = 66, 94, 104, 136
    for y in range(gy0, gy1 + 1):
        for x in range(gx0, gx1 + 1):
            dx = (x - (gx0 + gx1) / 2) / ((gx1 - gx0) / 2)
            topo = gy0 + 8 - math.sqrt(max(0, 1 - dx * dx)) * 8
            if y >= topo:
                tabua = (x - gx0) % 5 == 0
                c = MADEIRA[1] if tabua else (MADEIRA[2] if (x - gx0) % 5 == 1 else MADEIRA[0])
                if x > (gx0 + gx1) / 2 + 6:
                    c = MADEIRA[1]
                p.set(x, y, c4(c))
    # arco de pedra
    for k in range(-2, 0):
        for x in range(gx0 + k, gx1 - k + 1):
            dx = (x - (gx0 + gx1) / 2) / ((gx1 - gx0) / 2 - k)
            y = gy0 + 8 - math.sqrt(max(0, 1 - dx * dx)) * (8 - k) + k
            p.set(x, y, c4(PEDRA[2] if k == -2 else PEDRA[0]))
    # grade levadiça (metade erguida)
    for x in range(gx0 + 2, gx1 - 1, 4):
        for y in range(gy0 + 3, gy0 + 15):
            if p.get(x, y)[3]:
                p.set(x, y, c4(FERRO[1]))
    for y in range(gy0 + 6, gy0 + 15, 4):
        for x in range(gx0 + 1, gx1):
            if p.get(x, y)[3]:
                p.set(x, y, c4(FERRO[0]))
    # cravos de ferro nas portas
    for y in (122, 130):
        for x in range(gx0 + 3, gx1 - 1, 5):
            p.set(x, y, c4(FERRO[2]))
    p.set((gx0 + gx1) // 2 - 3, 126, c4(OURO[0]))
    p.set((gx0 + gx1) // 2 + 3, 126, c4(OURO[0]))
    p.contornar(c4(CONTORNO))
    t.colar(p)
    # estandartes na muralha
    estandarte(t, 42, 100, f)
    estandarte(t, 110, 100, f + 2)
    # tochas ao lado do portão (com brilho)
    for tx in (60, 100):
        brilho(t, tx, 112, 7 + (f % 2), (255, 170, 60), 50)
        for y in range(114, 121):
            t.set(tx, y, c4(MADEIRA[1]))
        t.set(tx - 1, 114, c4(FERRO[0])); t.set(tx + 1, 114, c4(FERRO[0]))
        chama(t, tx, 113, f + (tx // 10))
    # bandeiras nos telhados
    bandeira(t, 26, 6, f, comp=11)
    bandeira(t, 134, 6, f + 3, comp=11)
    # O ORB: o coração do castelo flutua sobre a torre de menagem
    flut = [0, -1, -2, -2, -1, 0, 1, 1][f % 8]
    pulso = [0, 1, 2, 3, 2, 1, 0, 0][f % 8]
    brilho(t, 80, 22 + flut, 13 + pulso * 0.7, (255, 80, 60), 45 + pulso * 8)
    # suporte (coroa de pedra)
    s = Tela(W, H)
    for x in range(-9, 10):
        for y in range(32, 38):
            if abs(x) <= 9 - (37 - y):
                s.set(80 + x, y, c4(PEDRA[0] if x < 3 else PEDRA[1]))
    for x in (-8, -3, 3, 8):
        for y in range(29, 33):
            s.set(80 + x, y, c4(OURO[0] if y == 29 else PEDRA[2]))
    s.contornar(c4(CONTORNO))
    t.colar(s)
    orb = corpo(48, 48, 9.6, 9.6)
    o = Tela(W, H)
    o.colar(orb, 80 - 48, 22 + flut - 48)
    t.colar(o)
    # partículas de luz subindo do orb
    for k in range(3):
        fase = (f + k * 3) % 8
        t.set(80 + (k - 1) * 6 + math.sin(fase) * 1.5, 12 + flut - fase * 1.5, c4((255, 200, 160), int(255 * (1 - fase / 8))))
    # detalhes naturais
    musgo(t, 26, 134, 120, 136, seed=2, qtd=26)
    hera(t, 37, 96, 18, seed=4)
    hera(t, 122, 96, 22, seed=9)
    # arbustinhos na base
    for bx in (18, 142):
        m = massa(W, H, bx, 140, 8, 5)
        t.colar(pintar(m, (70, 150, 64, 255), (36, 96, 44, 255), (118, 192, 86, 255)))

    if danificado:
        rachaduras(t, [(30, 96, 60, 130), (100, 96, 130, 130), (56, 44, 104, 88), (16, 60, 36, 130), (124, 60, 144, 130)], qtd=12)
        # pedaço da ameia quebrado e telhado furado
        for x in range(112, 128):
            for y in range(86, 93):
                if (x + y) % 3:
                    t.set(x, y, (0, 0, 0, 0))
        for x in range(122, 132):
            for y in range(30, 40):
                if t.get(x, y)[3] and (x * y) % 4 == 0:
                    t.set(x, y, c4((40, 20, 20)))
        # fogo na torre e fumaça
        chama(t, 128, 34, f, 1.4)
        chama(t, 36, 120, f + 2, 1.1)
        fumaca(t, 128, 26, f)
        fumaca(t, 70, 36, f + 3)
        # o orb fica mais fraco
        t.colar(Tela(W, H))
    return t


# ---------------------------------------------------------------- MUROS
def paliçada(f=0, dano=0):
    W, H = 32, 40
    t = Tela(W, H)
    sombra(t, 17, 36, 15, 110)
    m = Tela(W, H)
    for i, x0 in enumerate(range(3, 29, 5)):
        topo = 6 + (i % 2) * 2
        for y in range(topo, 36):
            for x in range(x0, x0 + 4):
                c = MADEIRA[2] if x == x0 else (MADEIRA[1] if x == x0 + 3 else MADEIRA[0])
                if (y + i) % 7 == 0 and x == x0 + 1:
                    c = MADEIRA[1]
                m.set(x, y, c4(c))
        # ponta afiada
        for k in range(3):
            for x in range(x0 + k // 2 + (1 if k == 2 else 0), x0 + 4 - k // 2 - (1 if k == 2 else 0)):
                m.set(x, topo - 1 - k, c4(MADEIRA[2] if k < 2 else (230, 200, 150)))
    # amarras de corda
    for y in (14, 27):
        for x in range(3, 29):
            m.set(x, y, c4((196, 168, 110)))
            if x % 3 == 0:
                m.set(x, y + 1, c4((150, 120, 70)))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    if dano:
        rachaduras(t, [(4, 10, 28, 30)], qtd=dano * 2)
    return t


def muro_pedra(f=0, dano=0, espinhos=False):
    W, H = 32, 40
    t = Tela(W, H)
    sombra(t, 17, 36, 16, 110)
    m = Tela(W, H)
    parede(m, 2, 12, 29, 35, PEDRA, alt_bloco=5, larg_bloco=7, seed=6)
    sombra_lateral(m, 2, 12, 29, 35, PEDRA, 2)
    ameias(m, 2, 29, 12, PEDRA, alt=5, larg=5, vao=3)
    m.contornar(c4(CONTORNO))
    t.colar(m)
    musgo(t, 2, 29, 30, 35, seed=8, qtd=6)
    if espinhos:
        # espinhos de ferro saindo da parede (brilham)
        e = Tela(W, H)
        for (x, y, d) in [(4, 20, -1), (4, 29, -1), (28, 20, 1), (28, 29, 1), (10, 36, 0), (16, 36, 0), (22, 36, 0)]:
            for k in range(4):
                if d == 0:
                    e.set(x, y + k, c4(FERRO[2] if k < 2 else FERRO[0]))
                else:
                    e.set(x + d * k, y, c4(FERRO[2] if k < 2 else FERRO[0]))
        for x in range(6, 27, 4):
            for k in range(4):
                e.set(x, 6 - k + 2, c4(FERRO[2] if k == 3 else FERRO[0]))
        e.contornar(c4(CONTORNO))
        t.colar(e)
        # brilho correndo pelos espinhos
        x = 6 + (f % 6) * 4
        if x < 28:
            t.set(x, 5, c4(BRANCO))
    if dano:
        rachaduras(t, [(4, 14, 28, 32)], qtd=dano * 2)
    return t


# ---------------------------------------------------------------- TORRES
def torre_arcana(f):
    W, H = 56, 88
    t = Tela(W, H)
    sombra(t, 29, 82, 19, 120)
    c = Tela(W, H)
    torre_redonda(c, 28, 34, 80, 12, PEDRA, seed=3)
    # base mais larga
    for y in range(72, 81):
        for x in range(-15, 16):
            c.set(28 + x, y, c4(PEDRA[2] if y == 72 else (PEDRA[0] if x < 8 else PEDRA[1])))
    # topo: plataforma com pilares
    for x in range(-15, 16):
        for y in range(30, 35):
            c.set(28 + x, y, c4(PEDRA[2] if y == 30 else (PEDRA[0] if x < 8 else PEDRA[1])))
    for px in (-13, 12):
        for y in range(20, 30):
            c.set(28 + px, y, c4(PEDRA[0])); c.set(29 + px, y, c4(PEDRA[1]))
    c.contornar(c4(CONTORNO))
    t.colar(c)
    # porta e runas que acendem em sequência
    for y in range(64, 81):
        for x in range(24, 33):
            if y > 66 or 25 < x < 31:
                t.set(x, y, c4(MADEIRA[0] if x < 30 else MADEIRA[1]))
    for i, ry in enumerate((40, 48, 56)):
        aceso = (f // 2) % 3 == i
        cor = (140, 220, 255) if aceso else (70, 110, 160)
        for dx, dy in [(0, 0), (1, 1), (0, 2), (-1, 1)]:
            t.set(28 + dx, ry + dy, c4(cor))
    # cristal girando (8 quadros: largura muda)
    larg = [5, 4, 2, 1, 2, 4, 5, 5][f % 8]
    y0 = 6 + [0, -1, -1, -2, -2, -1, -1, 0][f % 8]
    brilho(t, 28, y0 + 8, 10, (110, 190, 255), 55)
    cr = Tela(W, H)
    for k in range(9):
        w = larg * (k / 8)
        for x in range(int(-w - 0.5), int(w + 1.5)):
            cr.set(28 + x, y0 + k, c4((110, 190, 255) if x < 0 else (60, 110, 220)))
    for k in range(6):
        w = larg * (1 - k / 6)
        for x in range(int(-w - 0.5), int(w + 1.5)):
            cr.set(28 + x, y0 + 9 + k, c4((60, 110, 220) if x >= 0 else (90, 160, 250)))
    cr.contornar(c4((20, 30, 70)))
    cr.set(27, y0 + 4, c4(BRANCO))
    t.colar(cr)
    # anel de runas orbitando
    for k in range(3):
        a = f * 0.785 + k * 2.09
        x, y = 28 + math.cos(a) * 14, y0 + 8 + math.sin(a) * 4
        t.set(x, y, c4((200, 240, 255)))
        t.set(x + 1, y, c4((140, 210, 255)))
    return t


def torre_gelo(f):
    W, H = 56, 88
    t = Tela(W, H)
    sombra(t, 29, 82, 19, 120)
    gelo = ((150, 210, 240), (90, 150, 210), (225, 248, 255), (60, 110, 170))
    c = Tela(W, H)
    # pilar de gelo cristalino (hexagonal)
    for y in range(30, 81):
        meia = 10 + (2 if y > 72 else 0)
        for x in range(-meia, meia + 1):
            u = x / meia
            cc = gelo[2] if u < -0.6 else (gelo[0] if u < 0.3 else gelo[1])
            if x in (-meia // 2, meia // 2) and y % 2:
                cc = gelo[3] if u > 0 else gelo[2]
            c.set(28 + x, y, c4(cc))
    # pontas de cristal no topo (coroa)
    for (dx, h, w) in ((-9, 12, 3), (-3, 22, 4), (4, 16, 3), (10, 9, 2)):
        for k in range(h):
            ww = w * (1 - k / h)
            for x in range(int(-ww - 0.5), int(ww + 1.5)):
                c.set(28 + dx + x, 30 - k, c4(gelo[2] if x < 0 else gelo[0]))
    c.contornar(c4((30, 60, 110)))
    t.colar(c)
    # floquinhos girando
    for k in range(4):
        a = f * 0.785 + k * 1.57
        x, y = 28 + math.cos(a) * 18, 22 + math.sin(a) * 5
        for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            t.set(x + dx, y + dy, c4((240, 252, 255), 220))
    # brilho pulsante interno
    p = [0, 1, 2, 1][f % 4]
    for y in range(40, 70, 6):
        t.set(25 + p, y, c4(BRANCO))
    # neve na base
    m = massa(W, H, 28, 80, 16, 3.5)
    t.colar(pintar(m, (236, 246, 255, 255), (170, 200, 230, 255), None, brilho=False))
    return t


def catapulta(f):
    """Catapulta: 8 quadros de disparo (puxa, solta, braço bate, volta)."""
    W, H = 64, 64
    t = Tela(W, H)
    sombra(t, 32, 58, 24, 120)
    m = Tela(W, H)
    # base de madeira
    for x in range(8, 57):
        for y in range(44, 50):
            m.set(x, y, c4(MADEIRA[2] if y == 44 else (MADEIRA[0] if y < 48 else MADEIRA[1])))
    # rodas
    for wx in (16, 48):
        m.circulo(wx, 51, 6, c4(MADEIRA[1]))
        m.circulo(wx, 51, 4, c4(MADEIRA[0]))
        m.circulo(wx, 51, 1.5, c4(FERRO[0]))
        for a in range(0, 360, 60):
            r = math.radians(a + f * 12)
            m.set(wx + math.cos(r) * 3, 51 + math.sin(r) * 3, c4(MADEIRA[1]))
    # suporte em A
    for k in range(18):
        m.set(26 + k * 0.35, 44 - k, c4(MADEIRA[0]))
        m.set(38 - k * 0.35, 44 - k, c4(MADEIRA[1]))
        m.set(27 + k * 0.35, 44 - k, c4(MADEIRA[0]))
        m.set(37 - k * 0.35, 44 - k, c4(MADEIRA[1]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    # braço: ângulo por quadro
    angs = [200, 210, 218, 150, 85, 70, 120, 180]
    a = math.radians(angs[f % 8])
    px, py = 32, 27
    b = Tela(W, H)
    comp = 24
    ex, ey = px + math.cos(a) * comp, py + math.sin(a) * comp
    b.linha(px - math.cos(a) * 6, py - math.sin(a) * 6, ex, ey, c4(MADEIRA[0]), largura=3)
    # concha com a pedra (some depois do disparo)
    b.circulo(ex, ey, 4, c4(MADEIRA[1]))
    if f % 8 < 4:
        b.circulo(ex, ey - 1, 3.2, c4(PEDRA[0]))
        b.set(ex - 1, ey - 2, c4(PEDRA[2]))
    b.contornar(c4(CONTORNO))
    t.colar(b)
    # eixo
    t.circulo(px, py, 2, c4(FERRO[0]))
    t.set(px - 1, py - 1, c4(FERRO[2]))
    # corda tensionada
    if f % 8 < 3:
        t.linha(px - math.cos(a) * 6, py - math.sin(a) * 6, 12, 44, c4((196, 168, 110)))
    return t


def totem_cura(f):
    W, H = 40, 72
    t = Tela(W, H)
    sombra(t, 21, 66, 13, 110)
    m = Tela(W, H)
    # tronco entalhado com 3 rostos
    for y in range(14, 66):
        for x in range(-7, 8):
            c = MADEIRA[2] if x < -4 else (MADEIRA[1] if x > 3 else MADEIRA[0])
            if (y - 14) % 17 == 0:
                c = MADEIRA[1]
            m.set(20 + x, y, c4(c))
    # asas no topo
    for k in range(9):
        for x in range(k):
            m.set(12 - k + x // 1, 16 - x // 2 + k // 3, c4(MADEIRA[0]))
            m.set(28 + k - x, 16 - x // 2 + k // 3, c4(MADEIRA[1]))
    # cabeça redonda no topo (orb verde)
    m.circulo(20, 10, 6, c4(MADEIRA[0]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    # rostos (olhos e bocas) com runas verdes pulsando
    pulso = [0.4, 0.7, 1.0, 0.7][f % 4]
    verde = (int(90 + 120 * pulso), 255, int(110 + 80 * pulso))
    for fy in (22, 39, 56):
        for ox in (-3, 2):
            t.set(20 + ox, fy, c4(verde)); t.set(21 + ox, fy, c4(verde))
        for x in range(-3, 4):
            t.set(20 + x, fy + 5, c4((50, 30, 18)))
    brilho(t, 20, 10, 8 + pulso * 3, (120, 255, 140), int(40 + 40 * pulso))
    t.circulo(20, 10, 3.2, c4(verde))
    t.set(19, 9, c4(BRANCO))
    # cruzinhas de cura subindo
    for k in range(2):
        fase = (f + k * 2) % 4
        x, y = 12 + k * 16, 30 - fase * 5
        for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            t.set(x + dx, y + dy, c4((150, 255, 160), int(255 * (1 - fase / 4))))
    return t


def armadilha(f):
    """Armadilha de espinhos no chão: 6 quadros (escondida -> espinhos sobem -> descem)."""
    W, H = 32, 24
    t = Tela(W, H)
    m = Tela(W, H)
    for y in range(10, 22):
        for x in range(2, 30):
            c = FERRO[1]
            if y == 10 or x == 2:
                c = FERRO[2]
            if (x - 2) % 6 == 3 and (y - 10) % 4 == 2:
                c = (30, 30, 40)  # furos
            m.set(x, y, c4(c))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    alt = [0, 0, 3, 7, 5, 2][f % 6]
    if alt:
        e = Tela(W, H)
        for xx in range(5, 30, 6):
            for yy in (12, 20):
                for k in range(alt):
                    e.set(xx, yy - k, c4(FERRO[2] if k > alt - 3 else FERRO[0]))
                e.set(xx, yy - alt, c4(BRANCO))
        e.contornar(c4(CONTORNO))
        t.colar(e)
    return t


def gerar():
    os.makedirs(OUT, exist_ok=True)
    salvar_tira([castelo(f) for f in range(8)], OUT + '/castelo.png')
    salvar_tira([castelo(f, True) for f in range(8)], OUT + '/castelo_danificado.png')
    salvar_tira([paliçada(0)], OUT + '/palicada.png')
    salvar_tira([paliçada(0, 2)], OUT + '/palicada_danificado.png')
    salvar_tira([muro_pedra(0)], OUT + '/muro.png')
    salvar_tira([muro_pedra(0, 2)], OUT + '/muro_danificado.png')
    salvar_tira([muro_pedra(f, 0, True) for f in range(6)], OUT + '/muro_espinhos.png')
    salvar_tira([muro_pedra(f, 2, True) for f in range(6)], OUT + '/muro_espinhos_danificado.png')
    salvar_tira([torre_arcana(f) for f in range(8)], OUT + '/torre.png')
    salvar_tira([torre_gelo(f) for f in range(8)], OUT + '/torre_gelo.png')
    salvar_tira([catapulta(f) for f in range(8)], OUT + '/catapulta.png')
    salvar_tira([totem_cura(f) for f in range(4)], OUT + '/totem.png')
    salvar_tira([armadilha(f) for f in range(6)], OUT + '/armadilha.png')


if __name__ == '__main__':
    gerar()
    print('ok')
