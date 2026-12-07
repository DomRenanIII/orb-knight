"""Tela inicial de Orb of Fury: o Orb sombrio (olhos amarelos, espada envolta em energia roxa)
num penhasco diante de um eclipse, ruínas colossais e tempestade. Camadas 320x180 (x4 na tela)."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, ROOT
from inimigos import massa, pintar
from mundo_arte import c4

PASTA = ROOT + '/UI/arte/fury'
W, H = 320, 180


def brilho(t, x, y, r, cor, forca=70):
    for k in range(5, 0, -1):
        g = Tela(t.w, t.h)
        g.circulo(x, y, r * k / 2.5, (cor[0], cor[1], cor[2], int(forca / k)))
        t.colar(g)


def ceu():
    t = Tela(W, H)
    faixas = [(5, 3, 9), (9, 5, 14), (16, 7, 20), (28, 10, 26), (48, 12, 30), (80, 18, 32), (120, 30, 34), (150, 44, 36)]
    for y in range(H):
        u = min(0.999, y / 150)
        k = int(u * len(faixas))
        k2 = min(len(faixas) - 1, int((y + 3) / 150 * len(faixas)))
        for x in range(W):
            kk = k2 if (k2 != k and (x + y) % 2 == 0) else k
            t.set(x, y, c4(faixas[min(kk, len(faixas) - 1)]))
    rng = np.random.RandomState(4)
    for i in range(70):
        x, y = rng.randint(0, W), rng.randint(0, 70)
        t.set(x, y, c4((180, 170, 200)) if i % 3 else c4((255, 230, 220)))
    t.imagem().save(f'{PASTA}/ceu.png')


def eclipse():
    S = 120
    t = Tela(S, S)
    c = S / 2
    brilho(t, c, c, 29, (120, 40, 200), 150)
    brilho(t, c, c, 20, (255, 110, 60), 110)
    # raios da coroa
    rng = np.random.RandomState(9)
    for i in range(48):
        a = i / 48 * math.tau + rng.rand() * 0.05
        comp = 26 + rng.rand() * 20
        for s in range(int(comp)):
            r = 21 + s
            al = int(200 * (1 - s / comp) ** 1.6)
            cor = (255, 200, 170, al) if s < comp * 0.3 else (190, 100, 255, al)
            t.set(c + math.cos(a) * r, c + math.sin(a) * r, cor)
    t.anel(c, c, 22.5, 2.5, (255, 236, 210, 255))
    t.anel(c, c, 24.5, 2, (255, 150, 90, 200))
    t.circulo(c, c, 21, (2, 0, 4, 255))
    t.imagem().save(f'{PASTA}/eclipse.png')


def nuvens(nome, y0, y1, cor, borda, seed, qtd):
    t = Tela(W, 90)
    rng = np.random.RandomState(seed)
    for i in range(qtd):
        x0 = rng.randint(0, W)
        y = rng.randint(y0, y1)
        for k in range(6):
            for dx in (0, W, -W):
                g = Tela(W, 90)
                rx, ry = 12 + rng.randint(0, 14), 4 + rng.randint(0, 5)
                g.elipse(x0 + k * 9 + dx, y - (k % 3) * 2, rx, ry, c4(cor))
                g.elipse(x0 + k * 9 + dx, y - (k % 3) * 2 + ry * 0.55, rx * 0.8, ry * 0.45, c4(borda))
                t.colar(g)
    t.imagem().save(f'{PASTA}/{nome}.png')


def ruinas():
    t = Tela(W, H)
    far = (30, 12, 26)
    # montanhas distantes
    for x in range(W):
        h = 118 + math.sin(x * 0.03) * 7 + math.sin(x * 0.11 + 2) * 3
        for y in range(int(h), H):
            t.set(x, y, c4(far))
    # estátua colossal ajoelhada com a espada cravada (silhueta) — à esquerda
    s = Tela(W, H)
    cor = (22, 8, 20)
    bx, by = 62, 128
    s.elipse(bx, by - 52, 15, 15, c4(cor))           # cabeça-orb gigante
    s.elipse(bx, by - 30, 26, 16, c4(cor))           # ombros
    s.retangulo(bx - 22, by - 34, bx + 22, by - 10, c4(cor))  # tronco/manto
    for k in range(30):  # manto caindo
        w = 22 + k * 0.5
        s.retangulo(bx - w, by - 12 + k * 0.4, bx + w * 0.7, by - 11 + k * 0.4, c4(cor))
    s.retangulo(bx + 25, by - 90, bx + 31, by, c4(cor))   # lâmina enorme cravada
    s.elipse(bx + 28, by - 94, 4, 4, c4(cor))
    s.retangulo(bx + 18, by - 72, bx + 38, by - 68, c4(cor))  # guarda
    s.retangulo(bx + 18, by - 46, bx + 28, by - 40, c4(cor))  # mãos no cabo
    for k in range(12):  # rachadura / pedaço caído
        s.set(bx - 6 + k, by - 60 + k * 0.6, c4((40, 16, 30)))
    t.colar(s)
    # torres da catedral em ruínas à direita-meio
    for (x, w, h) in [(150, 6, 40), (162, 4, 56), (172, 7, 34), (118, 4, 26)]:
        for k in range(h):
            ww = w if k < h - 10 else w * (h - k) / 10
            for xx in range(int(-ww), int(ww) + 1):
                if not (k > h * 0.55 and xx == 0 and k % 5 < 2):
                    t.set(x + xx, 124 - k, c4(cor))
    for x in range(100, 190):
        for y in range(118, 128):
            t.set(x, y, c4(cor))
    # luz de borda vermelha nas silhuetas (contraluz do eclipse)
    m = t.mask()
    for y in range(1, H):
        for x in range(W - 1):
            if m[y, x] and not m[y - 1, x] and t.px[y, x][0] < 40:
                t.set(x, y, c4((110, 30, 50)))
    t.imagem().save(f'{PASTA}/ruinas.png')


def penhasco():
    t = Tela(W, H)
    rng = np.random.RandomState(3)
    pedra, borda = (14, 8, 12), (120, 34, 40)
    # chão baixo à esquerda (campo de batalha)
    for x in range(W):
        h = 160 + math.sin(x * 0.07) * 2
        for y in range(int(h), H):
            t.set(x, y, c4(pedra))
        t.set(x, h, c4((70, 22, 30)))
    # penhasco à direita onde o herói está
    for x in range(178, W):
        u = (x - 178) / 30
        topo = 140 - min(1.0, u) * 2 + math.sin(x * 0.4) * 1.2
        if x < 200:
            topo = 140 + (200 - x) * 0.9
        for y in range(int(topo), H):
            c = pedra if (x * 7 + y * 3) % 23 else (26, 14, 20)
            t.set(x, y, c4(c))
        t.set(x, int(topo), c4(borda))
        t.set(x, int(topo) + 1, c4((60, 18, 26)))
    # rachaduras no penhasco
    for i in range(6):
        x, y = rng.randint(200, 310), rng.randint(146, 175)
        for k in range(8):
            t.set(x + k * 0.5, y + k, c4((30, 16, 22)))
    # espadas cravadas no campo (silhuetas com brilho na borda)
    for (x, alt, inc) in [(24, 16, -2), (46, 12, 1), (90, 18, 2), (128, 14, -1), (150, 11, 3), (300, 10, -1), (262, 9, 2)]:
        base = 160 if x < 178 else 142
        for k in range(alt):
            xx = x + inc * k / alt
            t.set(xx, base - k, c4((26, 18, 24)))
            t.set(xx + 1, base - k, c4((90, 50, 60)) if k > 2 else c4((26, 18, 24)))
        t.retangulo(x - 3 + inc, base - alt + 3, x + 3 + inc, base - alt + 3, c4((40, 26, 30)))
    # estandarte rasgado
    for k in range(26):
        t.set(110, 160 - k, c4((30, 20, 24)))
    for y in range(6):
        for x in range(12 - y):
            if (x + y) % 5 != 0:
                t.set(111 + x, 136 + y * 2 - x * 0.2, c4((90, 16, 24)))
                t.set(111 + x, 137 + y * 2 - x * 0.2, c4((60, 10, 18)))
    t.imagem().save(f'{PASTA}/penhasco.png')


# ---------------------------------------------------------------- o Orb sombrio
CORPO = ((42, 38, 52, 255), (18, 14, 26, 255), (82, 76, 98, 255))
ROXO_E = (160, 70, 255)


def heroi_quadro(f):
    S = 128
    t = Tela(S, S)
    resp = math.sin(f / 8 * math.tau)
    cx, cy = 60, 80 + resp * 0.8
    r = 24
    # sombra no chão
    sm = Tela(S, S)
    sm.elipse(cx + 4, 108, 30, 5, (0, 0, 0, 120))
    t.colar(sm)
    # capa esfarrapada atrás, esvoaçando para a esquerda com o vento
    capa = Tela(S, S)
    vento = math.sin(f / 8 * math.tau)
    y0 = int(cy - 22)
    for y in range(y0, int(cy + 16)):
        u = (y - y0) / 38
        esq = cx - 14 - 36 * (u ** 0.6) - vento * 4 * u
        for x in range(int(esq), int(cx + 6)):
            fundo = cy + 16 - ((x * 5 + f * 3) % 7) * 1.1 - abs(math.sin((x + f) * 0.5)) * 3
            if y <= fundo:
                borda_sup = y < y0 + 3 + (x - esq) * 0.02
                capa.set(x, y, c4((150, 30, 42)) if borda_sup else (c4((104, 16, 30)) if (x - esq) > 4 else c4((62, 10, 20))))
    capa.contornar(CONTORNO)
    t.colar(capa)
    # corpo
    m = massa(S, S, cx, cy, r, r)
    corpo = pintar(m, CORPO[0], CORPO[1], CORPO[2], brilho=True, brilho_cor=(170, 160, 200, 255), brilho_cinza=(110, 104, 130, 255))
    t.colar(corpo)
    # luz de borda roxa (contraluz do eclipse) na direita
    for y in range(S):
        for x in range(S - 1):
            if m[y, x] and not m[y, x + 1]:
                t.set(x - 1, y, c4((120, 70, 170)))
                t.set(x - 2, y, c4((70, 44, 104)))
    # rachaduras de energia roxa no corpo
    for (pts) in [[(cx - 14, cy + 8), (cx - 9, cy + 12), (cx - 10, cy + 17)], [(cx + 9, cy - 15), (cx + 13, cy - 10), (cx + 12, cy - 4)]]:
        for (a, b) in zip(pts, pts[1:]):
            t.linha(a[0], a[1], b[0], b[1], c4((180, 110, 255)))
    # olhos amarelos furiosos (fendas inclinadas) com brilho pulsando
    pulso = 0.75 + 0.25 * math.sin(f / 8 * math.tau * 2)
    for lado in (-1, 1):
        ex, ey = cx + lado * 9, cy - 3
        brilho(t, ex, ey, 4.5, (255, 190, 40), int(110 * pulso))
        for i in range(8):
            xx = ex - 4 + i
            # fenda inclinada: mais baixa perto do nariz (cara de fúria)
            inc = (i if lado < 0 else 7 - i) * 0.35
            for j in range(3):
                c = (255, 248, 200) if j == 1 and 1 < i < 6 else (255, 200, 50)
                t.set(xx, ey - 1 + inc + j, c4(c))
            t.set(xx, ey - 2 + inc, CONTORNO)
    # espada larga, envolta em energia roxa
    hx, hy = cx + 24, cy + 6
    ang = math.radians(-62)
    dx, dy = math.cos(ang), math.sin(ang)
    px, py = -dy, dx
    comp = 70
    aura = Tela(S, S)
    rng = np.random.RandomState(f * 31 + 7)
    for s in range(6, comp, 2):
        bx, by = hx + dx * s, hy + dy * s
        rr = 4.5 + math.sin(s * 0.35 + f * 1.3) * 1.5
        aura.circulo(bx, by, rr + 4.5, (110, 30, 220, 90))
        aura.circulo(bx, by, rr + 1.5, (150, 70, 255, 170))
        aura.circulo(bx, by, rr * 0.6, (215, 160, 255, 210))
        # línguas de energia subindo
        if rng.rand() < 0.75:
            alt = 5 + rng.rand() * 12
            lx = bx + px * rng.uniform(-4, 4)
            for k in range(int(alt)):
                aura.set(lx + math.sin(k * 0.8 + f) * 1.2, by - 3 - k, (200, 140, 255, int(220 * (1 - k / alt))))
    t.colar(aura)
    lam = Tela(S, S)
    for s in range(0, int(comp * 2)):
        s2 = s * 0.5
        bx, by = hx + dx * (s2 + 5), hy + dy * (s2 + 5)
        larg = 2 if s2 < comp - 6 else (1 if s2 < comp - 3 else 0)
        for w in range(-larg, larg + 1):
            c = (64, 64, 78) if w > 0 else ((112, 110, 128) if w == 0 else (190, 186, 210))
            lam.setf(bx + px * w + 0.5, by + py * w + 0.5, c4(c))
    # sulco central com runas roxas
    for s in range(10, comp - 8, 5):
        lam.set(hx + dx * s, hy + dy * s, c4((210, 150, 255)))
    lam.contornar(CONTORNO)
    t.colar(lam)
    gu = Tela(S, S)  # guarda e cabo
    for w in range(-8, 9):
        gu.setf(hx + dx * 4 + px * w + 0.5, hy + dy * 4 + py * w + 0.5, c4((52, 46, 58)))
        gu.setf(hx + dx * 5 + px * w + 0.5, hy + dy * 5 + py * w + 0.5, c4((80, 72, 88)))
    for s in range(-8, 3):
        gu.setf(hx + dx * s + 0.5, hy + dy * s + 0.5, c4((40, 22, 22) if s % 2 else (70, 40, 34)))
    gu.circulo(hx - dx * 9, hy - dy * 9, 2, c4((90, 80, 100)))
    gu.contornar(CONTORNO)
    t.colar(gu)
    # mãos
    for (x, y) in [(hx, hy), (cx - 25, cy + 9)]:
        mm = Tela(S, S)
        mm.circulo(x, y, 4, c4(CORPO[1][:3]))
        mm.set(x - 1, y - 1, c4((70, 64, 86)))
        mm.contornar(CONTORNO)
        t.colar(mm)
    # faíscas roxas
    for k in range(5):
        s = rng.uniform(10, comp)
        t.set(hx + dx * s + rng.uniform(-9, 9), hy + dy * s - rng.uniform(4, 16), c4((235, 210, 255)))
    return t


def heroi():
    salvar_tira([heroi_quadro(f) for f in range(8)], f'{PASTA}/heroi.png')


if __name__ == '__main__':
    os.makedirs(PASTA, exist_ok=True)
    ceu()
    eclipse()
    nuvens('nuvens1', 20, 70, (26, 10, 22), (70, 22, 34), 5, 9)
    nuvens('nuvens2', 40, 80, (14, 6, 14), (46, 14, 24), 8, 7)
    ruinas()
    penhasco()
    heroi()
    print('ok')
