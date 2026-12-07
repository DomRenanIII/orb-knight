"""Inimigos, efeitos e construções no mesmo estilo do Orb (contorno escuro, sombra em crescente, brilho)."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, AMARELO, AMARELO_ESC, SOMBRA1, SOMBRA2, ROOT

S = 64  # quadro padrão dos inimigos


def massa(w, h, cx, cy, rx, ry, base_plana=None, topo_extra=0.0):
    """Máscara de blob: elipse, opcionalmente com a base achatada (slime)."""
    ys, xs = np.mgrid[0:h, 0:w]
    dx = (xs + 0.5 - cx) / rx
    dy = (ys + 0.5 - cy) / ry
    m = dx * dx + dy * dy <= 1.0
    if base_plana is not None:
        # parte de baixo vira um "pudim": achata abaixo de base_plana
        abaixo = ys + 0.5 > base_plana
        m &= ~(abaixo & (ys + 0.5 > base_plana + 0.5))
        largura = rx * math.sqrt(max(0.0, 1 - ((base_plana - cy) / ry) ** 2))
        base = (ys == int(base_plana)) & (np.abs(xs + 0.5 - cx) <= largura + 1.0)
        m |= base
    return m


def pintar(m, base, escuro, claro=None, luz=(-0.28, -0.32), contorno=CONTORNO, brilho=True,
           brilho_cor=BRANCO, brilho_cinza=(195, 195, 195, 255)):
    """Pinta uma máscara com contorno, crescente de sombra (baixo-direita) e brilho diagonal (cima-esquerda)."""
    h, w = m.shape
    t = Tela(w, h)
    if not m.any():
        return t
    ys, xs = np.nonzero(m)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
    viz = np.zeros_like(m)
    viz[1:, :] |= ~m[:-1, :]
    viz[:-1, :] |= ~m[1:, :]
    viz[:, 1:] |= ~m[:, :-1]
    viz[:, :-1] |= ~m[:, 1:]
    borda = m & viz
    dentro = m & ~borda
    YY, XX = np.mgrid[0:h, 0:w]
    ox, oy = -0.22 * rx, -0.16 * ry
    som = dentro & ((((XX + 0.5 - cx - ox) / (rx * 1.02)) ** 2 + ((YY + 0.5 - cy - oy) / (ry * 1.02)) ** 2) > 1.0)
    t.px[dentro] = base
    t.px[som] = escuro
    if claro is not None:
        luzm = dentro & ~som & ((((XX + 0.5 - cx + 0.30 * rx) / (rx * 0.55)) ** 2 + ((YY + 0.5 - cy + 0.30 * ry) / (ry * 0.5)) ** 2) <= 1.0)
        t.px[luzm] = claro
    t.px[borda] = contorno
    if brilho:
        # listra diagonal de brilho (igual à do orb)
        bx, by = cx - rx * 0.52, cy - ry * 0.38
        comp = max(2, int(min(rx, ry) * 0.42))
        for k in range(comp):
            for w2 in (0, 1):
                x, y = int(bx + k * 0.8 + w2), int(by - k * 0.8 + w2 * 0.0)
                if 0 <= x < w and 0 <= y < h and dentro[y, x]:
                    t.px[y, x] = brilho_cor if w2 == 0 else brilho_cinza
    return t


def sombra(t, cx, y, largura, alpha=110):
    s = Tela(t.w, t.h)
    s.elipse(cx, y, largura, max(1.5, largura * 0.22), (10, 8, 8, alpha))
    t.colar(s)
    return t


def olho_simples(t, x, y, tam=3, cor_iris=(20, 16, 24, 255), brilho=True, alto=None):
    """Olho de inimigo: oval escuro com reflexo branco."""
    alto = alto or tam + 1
    for yy in range(alto):
        for xx in range(tam):
            if (yy in (0, alto - 1)) and xx in (0, tam - 1) and tam > 2:
                continue
            t.set(x + xx, y + yy, cor_iris)
    if brilho:
        t.set(x + (1 if tam > 2 else 0), y + 1, BRANCO)
    return t


def olho_orb(t, x, y, pupila=(16, 60, 34, 255)):
    """Mesmo desenho do olho do Orb, em tamanho menor (5x6)."""
    for yy in range(6):
        for xx in range(5):
            borda = xx in (0, 4) or yy in (0, 5)
            if borda and (xx in (0, 4) and yy in (0, 5)):
                continue
            t.set(x + xx, y + yy, PRETO if borda else BRANCO)
    t.set(x + 2, y + 2, pupila)
    t.set(x + 3, y + 2, pupila)
    t.set(x + 2, y + 3, pupila)
    t.set(x + 3, y + 3, pupila)
    t.set(x + 2, y + 2, (120, 200, 140, 255))


# ============================================================== SLIME
def slime_quadro(squash=1.0, salto=0, olhar=(0, 0), tipo='normal', flash=None, alpha=1.0,
                 verde=((60, 196, 70, 255), (24, 110, 46, 255), (150, 240, 120, 255)), coroa=False, escala=1.0):
    t = Tela(S, S)
    chao = 52
    rx = 15.5 * escala * (1 / squash) ** 0.5
    ry = 11.5 * escala * squash
    cx = 32
    cy = chao - ry - salto + 2.5
    sombra(t, cx + 2, chao + 1.5, 15 * escala * (1 - salto * 0.04))
    m = massa(S, S, cx, cy, rx, ry, base_plana=chao - salto + 1)
    base, esc, cla = verde
    if flash:
        base, esc, cla = flash, flash, flash
    corpo = pintar(m, base, esc, cla)
    # bolhinhas internas
    if not flash:
        for (bx, by) in [(cx + rx * 0.35, cy + ry * 0.2), (cx - rx * 0.1, cy + ry * 0.45)]:
            if m[int(by), int(bx)]:
                corpo.set(bx, by, cla)
                corpo.set(bx + 1, by, cla)
    t.colar(corpo)
    ox, oy = olhar
    ey = int(cy - ry * 0.05 + oy)
    if tipo == 'normal':
        if oy < 0:
            pass  # de costas: sem olhos
        else:
            olho_orb(t, int(cx - 8 + ox), ey - 1)
            olho_orb(t, int(cx + 3 + ox), ey - 1)
            # boquinha
            if ox == 0:
                t.set(cx - 1, ey + 7, (20, 60, 30, 255))
                t.set(cx, ey + 7, (20, 60, 30, 255))
    elif tipo == 'dor':
        for (x, sgn) in [(cx - 7 + ox, 1), (cx + 4 + ox, -1)]:
            pts = [(0, 0), (1, 1), (2, 2), (1, 3), (0, 4)] if sgn > 0 else [(2, 0), (1, 1), (0, 2), (1, 3), (2, 4)]
            for dx, dy in pts:
                t.set(x + dx, ey - 1 + dy, PRETO)
    elif tipo == 'x':
        for x in (cx - 7, cx + 4):
            for k in range(4):
                t.set(x + k, ey + k, PRETO)
                t.set(x + 3 - k, ey + k, PRETO)
    if coroa:
        topo = int(cy - ry) - 1
        c = Tela(S, S)
        for x in range(-6, 7):
            for y in range(0, 4):
                c.set(cx + x, topo - y, AMARELO)
        for px_ in (-6, -2, 2, 6):
            for y in range(4, 7):
                c.set(cx + px_, topo - y, AMARELO)
                if y < 6:
                    c.set(cx + px_ + (1 if px_ < 0 else -1), topo - y, AMARELO)
        c.set(cx, topo - 2, (220, 30, 60, 255))
        c.set(cx - 4, topo - 1, (60, 140, 255, 255))
        c.set(cx + 4, topo - 1, (60, 140, 255, 255))
        for x in range(-6, 7):
            c.set(cx + x, topo, AMARELO_ESC)
        c.contornar(PRETO)
        t.colar(c)
    if alpha < 1:
        t.alpha(alpha)
    return t


def slime(pasta, nome='slime', **kw):
    os.makedirs(pasta, exist_ok=True)
    ciclo = [(0.82, 0), (0.92, 1), (1.12, 4), (1.06, 7), (1.0, 8), (1.08, 5), (1.12, 2), (0.85, 0)]
    olhares = {'baixo': (0, 1), 'cima': (0, -1), 'direita': (4, 0), 'esquerda': (-4, 0)}
    for d, ol in olhares.items():
        salvar_tira([slime_quadro(s, h, ol, **kw) for s, h in ciclo], f'{pasta}/andar_{d}.png')
    salvar_tira([slime_quadro(0.75, 0, (0, 0), 'dor', flash=BRANCO, **kw),
                 slime_quadro(1.15, 2, (0, 0), 'dor', **kw),
                 slime_quadro(0.9, 0, (0, 0), 'dor', **kw)], f'{pasta}/dano.png')
    morte = []
    for i, (sq, a) in enumerate([(0.85, 1), (0.7, 1), (0.55, 1), (0.42, 1), (0.36, 0.75), (0.34, 0.5), (0.33, 0.25)]):
        q = slime_quadro(sq, 0, (0, 0), 'x', alpha=a, **kw)
        # respingos
        if i >= 1:
            sp = Tela(S, S)
            cor_s = kw.get('verde', ((60, 196, 70, 255),))[0]
            for ang in range(0, 360, 60):
                r = 12 + i * 3
                x = 32 + math.cos(math.radians(ang + 15)) * r * 1.3
                y = 46 + math.sin(math.radians(ang + 15)) * r * 0.5
                sp.circulo(x, y, max(0.8, 2.4 - i * 0.3), cor_s)
            sp.contornar(CONTORNO)
            sp.alpha(a)
            q.colar(sp)
        morte.append(q)
    salvar_tira(morte, f'{pasta}/morte.png')


# ============================================================== MORCEGO
def morcego_quadro(fase, tipo='normal', flash=None, alpha=1.0):
    t = Tela(S, S)
    cx, cy = 32, 30 + [0, -2, -3, -1][fase % 4]
    sombra(t, 34, 54, 9)
    roxo, roxo_esc, roxo_cla = (128, 60, 170, 255), (66, 26, 96, 255), (180, 120, 220, 255)
    if flash:
        roxo = roxo_esc = roxo_cla = flash
    # asas
    asa = Tela(S, S)
    abertura = [1.0, 0.45, -0.2, 0.45][fase % 4]
    for lado in (-1, 1):
        for k in range(15):
            x = cx + lado * (8 + k)
            topo = cy - 2 - abertura * (k * 0.75) - (2 if k > 10 else 0)
            fundo = cy + 4 - abertura * (k * 0.35) + (math.sin(k * 0.9) * 1.5 if k > 3 else 0)
            for y in range(int(topo), int(fundo) + 1):
                asa.set(x, y, roxo_esc)
        # membrana (dedos)
        for k in (5, 10):
            x = cx + lado * (8 + k)
            asa.set(x, cy - 1 - abertura * k * 0.6, roxo)
    asa.contornar(CONTORNO)
    t.colar(asa)
    m = massa(S, S, cx, cy, 10, 9.5)
    t.colar(pintar(m, roxo, roxo_esc, roxo_cla))
    # orelhas
    o = Tela(S, S)
    for lado in (-1, 1):
        for k in range(4):
            for w in range(3 - k):
                o.set(cx + lado * (4 + w), cy - 9 - k, roxo)
    o.contornar(CONTORNO)
    t.colar(o)
    if tipo == 'normal':
        for lado in (-1, 1):
            t.set(cx + lado * 4 - (1 if lado < 0 else 0), cy - 1, (255, 40, 40, 255))
            t.set(cx + lado * 4 - (1 if lado < 0 else 0) + 1, cy - 1, (255, 40, 40, 255))
            t.set(cx + lado * 4 - (1 if lado < 0 else 0), cy, (160, 0, 0, 255))
            t.set(cx + lado * 4 - (1 if lado < 0 else 0) + 1, cy, (160, 0, 0, 255))
        # presinhas
        t.set(cx - 2, cy + 4, BRANCO)
        t.set(cx + 2, cy + 4, BRANCO)
        t.set(cx - 2, cy + 5, BRANCO)
    elif tipo == 'dor':
        for lado in (-1, 1):
            for dy in range(3):
                t.set(cx + lado * (4 - dy % 2), cy - 2 + dy, PRETO)
    elif tipo == 'x':
        for lado in (-1, 1):
            for k in range(3):
                t.set(cx + lado * 4 - 1 + k, cy - 2 + k, PRETO)
                t.set(cx + lado * 4 + 1 - k, cy - 2 + k, PRETO)
    if alpha < 1:
        t.alpha(alpha)
    return t


def morcego(pasta):
    os.makedirs(pasta, exist_ok=True)
    salvar_tira([morcego_quadro(i) for i in range(4)], f'{pasta}/voar.png')
    salvar_tira([morcego_quadro(0, 'dor', flash=BRANCO), morcego_quadro(1, 'dor'), morcego_quadro(2, 'dor')],
                f'{pasta}/dano.png')
    fr = []
    for i in range(6):
        q = morcego_quadro(2, 'x', alpha=1 - i * 0.15)
        q = q.deslocar(0, i * 3)
        fr.append(q)
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== GOLEM DE PEDRA
def golem_quadro(fase=0, tipo='normal', flash=None, alpha=1.0, olhar=(0, 0), quebra=0, elev=0.0):
    t = Tela(S, S)
    passo = [0, 1, 2, 1, 0, 1, 2, 1][fase % 8]
    inclin = [0, 1, 0, -1, 0, 1, 0, -1][fase % 8]
    cx, cy = 32 + inclin, 32 - passo * 0.5
    sombra(t, 34, 55, 17)
    pedra, pedra_esc, pedra_cla = (132, 128, 140, 255), (72, 68, 84, 255), (178, 176, 188, 255)
    if flash:
        pedra = pedra_esc = pedra_cla = flash
    # pés
    pes = Tela(S, S)
    for lado, alt in ((-1, passo), (1, 2 - passo)):
        pes.elipse(cx + lado * 8, 51 - alt * 0.8, 5, 3.4, pedra_esc)
    pes.contornar(CONTORNO)
    t.colar(pes)
    # corpo poligonal (orb de pedra lapidado)
    m = massa(S, S, cx, cy, 16, 15.5)
    ys, xs = np.mgrid[0:S, 0:S]
    m &= ~((xs + ys) < (cx + cy - 21))  # chanfro cima-esquerda
    m &= ~((xs - ys) > (cx - cy + 20))  # chanfro cima-direita
    t.colar(pintar(m, pedra, pedra_esc, pedra_cla, brilho=not flash))
    # rachaduras
    if not flash:
        for (x0, y0, pts) in [(cx - 9, cy + 4, [(1, 1), (2, 1), (3, 2), (3, 3)]), (cx + 6, cy - 9, [(-1, 1), (-1, 2), (0, 3)]),
                              (cx + 8, cy + 6, [(1, 0), (2, 1), (2, 2)])]:
            t.set(x0, y0, pedra_esc)
            for dx, dy in pts:
                t.set(x0 + dx, y0 + dy, pedra_esc)
        for k in range(quebra):
            t.set(cx - 4 + k * 3, cy + 1 + (k % 2) * 4, CONTORNO)
            t.set(cx - 3 + k * 3, cy + 2 + (k % 2) * 4, CONTORNO)
    # braços
    b = Tela(S, S)
    for lado in (-1, 1):
        b.elipse(cx + lado * (18 - min(0, elev) * 0.25), cy + 4 + (passo if lado < 0 else 2 - passo) + elev * 1.8, 4.2, 5.2, pedra)
    b.contornar(CONTORNO)
    t.colar(b)
    ox, oy = olhar
    if tipo == 'normal' and oy >= 0:
        for lado in (-1, 1):
            x = cx + lado * 5 + ox - (2 if lado < 0 else 0)
            for dx in range(3):
                t.set(x + dx, cy - 2 + oy, (255, 170, 40, 255))
                t.set(x + dx, cy - 1 + oy, (255, 110, 0, 255))
            t.set(x + 1, cy - 3 + oy, (255, 230, 120, 255))
    elif tipo == 'dor':
        for lado in (-1, 1):
            x = cx + lado * 5 - (2 if lado < 0 else 0)
            for dx in range(3):
                t.set(x + dx, cy - 2, (120, 60, 0, 255))
    if alpha < 1:
        t.alpha(alpha)
    return t


def golem(pasta):
    os.makedirs(pasta, exist_ok=True)
    olh = {'baixo': (0, 1), 'cima': (0, -1), 'direita': (3, 0), 'esquerda': (-3, 0)}
    for d, o in olh.items():
        salvar_tira([golem_quadro(i, olhar=o) for i in range(8)], f'{pasta}/andar_{d}.png')
    salvar_tira([golem_quadro(0, 'dor', flash=BRANCO), golem_quadro(1, 'dor'), golem_quadro(0, 'dor')],
                f'{pasta}/dano.png')
    fr = []
    for i in range(7):
        q = golem_quadro(0, 'dor', quebra=min(4, i + 1))
        if i >= 3:
            # desmorona em pedrinhas
            q = Tela(S, S)
            sombra(q, 34, 55, 17 - i)
            for k in range(9):
                ang = k * 40 + i * 7
                r = 6 + (i - 3) * 5 + (k % 3) * 2
                x = 32 + math.cos(math.radians(ang)) * r
                y = 46 + math.sin(math.radians(ang)) * r * 0.45 + (i - 3) * 1.5
                p = Tela(S, S)
                p.circulo(x, y, 3.2 - (k % 2), (132, 128, 140, 255))
                p.contornar(CONTORNO)
                p.alpha(max(0.0, 1 - (i - 3) * 0.22))
                q.colar(p)
        fr.append(q)
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== EFEITOS
def efeitos(pasta):
    os.makedirs(pasta, exist_ok=True)
    # bola de fogo (24x24, 4 quadros, voando para a direita)
    fr = []
    for i in range(4):
        t = Tela(24, 24)
        for k in range(5):
            x = 9 - k * 2.2 + (i % 2) * 0.6
            y = 12 + math.sin(i * 1.7 + k) * 1.2
            t.circulo(x, y, 3.4 - k * 0.55, (255, 120 + k * 10, 0, 230 - k * 35))
        t.circulo(14, 12, 5.6, (255, 90, 20, 255))
        t.circulo(14.6, 11.6, 3.8, (255, 190, 40, 255))
        t.circulo(15.2, 11.2, 1.8, (255, 255, 210, 255))
        t.contornar((90, 20, 0, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/bola_de_fogo.png')
    # explosão (40x40, 6 quadros)
    fr = []
    for i in range(6):
        t = Tela(40, 40)
        r = 5 + i * 3.2
        a = 1.0 if i < 3 else 1 - (i - 2) * 0.24
        t.circulo(20, 20, r, (255, 110, 20, int(255 * a)))
        t.circulo(20 - 1, 20 - 1, r * 0.7, (255, 200, 60, int(255 * a)))
        if i < 3:
            t.circulo(19, 19, r * 0.4, (255, 255, 220, 255))
        for k in range(8):
            ang = math.radians(k * 45 + i * 10)
            t.circulo(20 + math.cos(ang) * (r + 2), 20 + math.sin(ang) * (r + 2), max(0.6, 2.2 - i * 0.3),
                      (255, 160, 40, int(255 * a)))
        if i < 4:
            t.contornar((90, 20, 0, int(255 * a)))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/explosao.png')
    # nova de gelo (96x96, 6 quadros)
    fr = []
    for i in range(6):
        t = Tela(96, 96)
        r = 12 + i * 7
        a = 1 - i * 0.14
        t.anel(48, 48, r, 4, (150, 225, 255, int(230 * a)))
        t.anel(48, 48, r - 4, 2, (255, 255, 255, int(200 * a)))
        for k in range(10):
            ang = math.radians(k * 36 + i * 9)
            x, y = 48 + math.cos(ang) * r, 48 + math.sin(ang) * r
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                t.set(x + dx, y + dy, (220, 245, 255, int(255 * a)))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/nova_gelo.png')
    # impacto (24x24, 4 quadros)
    fr = []
    for i in range(4):
        t = Tela(24, 24)
        r = 3 + i * 2.5
        for k in range(6):
            ang = math.radians(k * 60 + 15)
            x0, y0 = 12 + math.cos(ang) * r * 0.5, 12 + math.sin(ang) * r * 0.5
            x1, y1 = 12 + math.cos(ang) * r * 1.2, 12 + math.sin(ang) * r * 1.2
            t.linha(x0, y0, x1, y1, (255, 255, 255, int(255 * (1 - i * 0.22))))
        if i < 2:
            t.circulo(12, 12, 3 - i, (255, 250, 200, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/impacto.png')
    # poeira (16x16, 4 quadros)
    fr = []
    for i in range(4):
        t = Tela(16, 16)
        for k, (dx, dy) in enumerate([(-3, 0), (2, -1), (0, 2)]):
            t.circulo(8 + dx * (1 + i * 0.3), 10 + dy - i * 0.6, max(0.8, 2.8 - i * 0.6), (225, 215, 190, int(220 * (1 - i * 0.22))))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/poeira.png')
    # moeda (16x16, 6 quadros girando)
    fr = []
    larg = [5, 4, 2.2, 1, 2.2, 4]
    for i, w in enumerate(larg):
        t = Tela(16, 16)
        t.elipse(8, 8, w, 5.4, AMARELO_ESC if w < 2 else (255, 205, 40, 255))
        if w >= 2:
            t.elipse(8 - w * 0.15, 8, w * 0.55, 3.3, (255, 240, 120, 255))
            t.set(8 - w * 0.4, 6, BRANCO)
        t.contornar((90, 60, 0, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/moeda.png')
    # orbe mágico da torre (12x12, 2 quadros)
    fr = []
    for i in range(2):
        t = Tela(12, 12)
        t.circulo(6, 6, 4.2 + i * 0.5, (110, 200, 255, 120))
        t.circulo(6, 6, 2.8, (150, 230, 255, 255))
        t.circulo(5.5, 5.5, 1.2, BRANCO)
        fr.append(t)
    salvar_tira(fr, f'{pasta}/orbe_torre.png')
    # coração de cura (16x16)
    t = Tela(16, 16)
    for y, linha in enumerate(['  xx  xx  ', ' xxxxxxxx ', ' xxxxxxxx ', '  xxxxxx  ', '   xxxx   ', '    xx    ']):
        for x, ch in enumerate(linha):
            if ch == 'x':
                t.set(3 + x, 5 + y, (235, 40, 60, 255))
    t.set(5, 6, BRANCO)
    t.contornar(CONTORNO)


# ============================================================== CONSTRUÇÕES
PEDRA = ((150, 146, 158, 255), (92, 88, 104, 255), (196, 194, 204, 255))


def tijolos(t, x0, y0, x1, y1, base=PEDRA, dano=0, seed=1):
    rng = np.random.RandomState(seed)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            linha = (y - y0) // 5
            off = 4 if linha % 2 else 0
            junta_h = (y - y0) % 5 == 4
            junta_v = (x - x0 + off) % 9 == 8
            if junta_h or junta_v:
                c = base[1]
            else:
                c = base[0]
                if (y - y0) % 5 == 0:
                    c = base[2]
            t.set(x, y, c)
    # sombra lateral direita
    for y in range(y0, y1 + 1):
        t.set(x1, y, base[1])
        t.set(x1 - 1, y, base[1] if y % 2 else t.get(x1 - 1, y))
    # rachaduras
    for k in range(dano):
        x = rng.randint(x0 + 3, x1 - 3)
        y = rng.randint(y0 + 2, y1 - 6)
        for j in range(6):
            t.set(x + (j % 3) - 1, y + j, (40, 36, 48, 255))


def ameias(t, x0, x1, y, base=PEDRA):
    for x in range(x0, x1 + 1):
        bloco = ((x - x0) // 4) % 2 == 0
        if bloco:
            for yy in range(y - 4, y):
                t.set(x, yy, base[0] if (x - x0) % 4 < 3 else base[1])
            t.set(x, y - 4, base[2])


def castelo(pasta):
    os.makedirs(pasta, exist_ok=True)
    W, H = 112, 112
    for estado, dano in (('castelo', 0), ('castelo_danificado', 5)):
        fr = []
        for f in range(4):
            t = Tela(W, H)
            sombra(t, 60, 100, 50, 120)
            c = Tela(W, H)
            # muralha central
            tijolos(c, 22, 52, 90, 98, dano=dano, seed=3)
            ameias(c, 22, 90, 52)
            # torres laterais
            for tx in (10, 80):
                tijolos(c, tx, 34, tx + 22, 98, dano=dano // 2, seed=tx)
                ameias(c, tx, tx + 22, 34)
            # torre central
            tijolos(c, 40, 18, 72, 70, dano=dano, seed=9)
            ameias(c, 40, 72, 18)
            c.contornar(CONTORNO)
            t.colar(c)
            # portão
            p = Tela(W, H)
            for y in range(78, 99):
                for x in range(47, 66):
                    if (x - 56.5) ** 2 / 90 + (y - 84) ** 2 / 60 <= 1 or y >= 84:
                        p.set(x, y, (92, 52, 24, 255) if (x - 47) % 4 else (60, 32, 14, 255))
            for x in range(47, 66):
                p.set(x, 90, (40, 30, 30, 255))
            p.contornar(CONTORNO)
            t.colar(p)
            # janelas
            for (x, y) in ((52, 32), (58, 32), (17, 50), (87, 50)):
                for yy in range(y, y + 6):
                    t.set(x, yy, (30, 24, 40, 255))
                    t.set(x + 1, yy, (30, 24, 40, 255))
                t.set(x, y + 1, (255, 210, 80, 255) if f % 2 == 0 else (230, 170, 60, 255))
            # mastro + bandeira vermelha (o orb!)
            m = Tela(W, H)
            for y in range(1, 14):
                m.set(56, y, (90, 60, 30, 255))
            onda = [0, 1, 0, -1][f]
            for x in range(10):
                o = int(round(math.sin((x + f * 2) * 0.8) * 1.2))
                for y in range(5):
                    m.set(57 + x, 2 + y + o, (230, 20, 20, 255) if y < 4 else (140, 20, 20, 255))
            m.contornar(CONTORNO)
            m.set(56, 0, AMARELO)
            t.colar(m)
            if dano:
                # fumaça
                for k in range(3):
                    t.circulo(30 + k * 25, 30 - ((f + k) % 4) * 3, 3 + (f + k) % 3, (90, 90, 95, 150))
            fr.append(t)
        salvar_tira(fr, f'{pasta}/{estado}.png')

    # muro (32x32 em pixels, 1 bloco)
    for nome, dano in (('muro', 0), ('muro_danificado', 3)):
        t = Tela(32, 36)
        sombra(t, 17, 33, 16, 110)
        c = Tela(32, 36)
        tijolos(c, 2, 9, 29, 32, base=((168, 136, 96, 255), (108, 82, 56, 255), (206, 178, 132, 255)), dano=dano, seed=4)
        ameias(c, 2, 29, 9, base=((168, 136, 96, 255), (108, 82, 56, 255), (206, 178, 132, 255)))
        c.contornar(CONTORNO)
        t.colar(c)
        salvar_tira([t], f'{pasta}/{nome}.png')

    # torre mágica (48x72, 4 quadros - cristal pulsando)
    fr = []
    for f in range(4):
        t = Tela(48, 72)
        sombra(t, 26, 68, 17, 120)
        c = Tela(48, 72)
        tijolos(c, 10, 26, 37, 66, seed=7)
        ameias(c, 8, 39, 26)
        for x in range(8, 40):
            c.set(x, 26, PEDRA[1])
        c.contornar(CONTORNO)
        t.colar(c)
        # porta
        for y in range(54, 67):
            for x in range(20, 28):
                t.set(x, y, (60, 32, 14, 255) if y > 55 or 21 < x < 26 else (30, 20, 20, 255))
        # cristal flutuante
        y = 12 + [0, -1, -2, -1][f]
        g = Tela(48, 72)
        g.circulo(24, y + 1, 8 + (f % 2), (120, 200, 255, 70))
        t.colar(g)
        cr = Tela(48, 72)
        for k in range(8):
            for x in range(-k // 2 - 1, k // 2 + 2):
                cr.set(24 + x, y - 6 + k, (90, 170, 255, 255) if x < 1 else (50, 100, 210, 255))
        for k in range(5):
            for x in range(-(4 - k) // 2 - 1, (4 - k) // 2 + 2):
                cr.set(24 + x, y + 2 + k, (50, 100, 210, 255) if x >= 0 else (90, 170, 255, 255))
        cr.contornar(CONTORNO)
        cr.set(23, y - 3, BRANCO)
        cr.set(22, y - 1, (200, 235, 255, 255))
        t.colar(cr)
        fr.append(t)
    salvar_tira(fr, f'{pasta}/torre.png')





# ============================================================== ESPECTRO (novo: lança maldições)
def espectro_quadro(fase=0, tipo='normal', flash=None, alpha=1.0, carga=0, olhar=0):
    t = Tela(S, S)
    flut = math.sin(fase / 8 * math.tau) * 2
    cx, cy = 32, 28 + flut
    sombra(t, 33, 55, 10 - flut * 0.5, 80)
    manto, manto_esc, manto_cla = (92, 84, 120, 255), (52, 44, 76, 255), (140, 132, 172, 255)
    if flash:
        manto = manto_esc = manto_cla = flash
    m = massa(S, S, cx, cy, 13, 14)
    # cauda esfiapada
    ys, xs = np.mgrid[0:S, 0:S]
    for k in range(5):
        x0 = cx - 11 + k * 5.5
        onda = math.sin(fase / 8 * math.tau + k * 1.3) * 1.8
        comp = 10 + (k % 2) * 4
        m |= ((xs + 0.5 - (x0 + onda)) ** 2 / 9 + (ys + 0.5 - (cy + 10 + comp / 2)) ** 2 / (comp * comp / 4) <= 1) & (ys > cy)
    t.colar(pintar(m, manto, manto_esc, manto_cla, brilho=False))
    # capuz escuro com rosto vazio
    rosto = massa(S, S, cx + olhar, cy + 1, 8, 7.5)
    r = Tela(S, S)
    r.px[rosto] = (18, 12, 28, 255)
    t.colar(r)
    if tipo == 'normal':
        cor = (200, 120, 255, 255) if carga == 0 else (255, 200, 255, 255)
        for lado in (-1, 1):
            t.set(cx + olhar + lado * 3 - (1 if lado < 0 else 0), cy, cor)
            t.set(cx + olhar + lado * 3 - (1 if lado < 0 else 0) + 1, cy, cor)
            t.set(cx + olhar + lado * 3 - (1 if lado < 0 else 0), cy + 1, (120, 50, 180, 255))
    elif tipo in ('dor', 'x'):
        for lado in (-1, 1):
            for k in range(3):
                t.set(cx + lado * 3 - 1 + k, cy - 1 + k, (200, 120, 255, 255))
    # orbe de maldição carregando entre as "mãos"
    if carga:
        g = Tela(S, S)
        r_ = 2 + carga * 1.2
        g.circulo(cx, cy + 12, r_ + 2, (170, 60, 230, 90))
        g.circulo(cx, cy + 12, r_, (190, 90, 255, 255))
        g.circulo(cx - 0.5, cy + 11.5, r_ * 0.45, (255, 220, 255, 255))
        t.colar(g)
    if alpha < 1:
        t.alpha(alpha)
    return t


def espectro(pasta):
    os.makedirs(pasta, exist_ok=True)
    olh = {'baixo': 0, 'cima': 0, 'direita': 2, 'esquerda': -2}
    for d, o in olh.items():
        salvar_tira([espectro_quadro(i, olhar=o, tipo='normal' if d != 'cima' else 'costas') for i in range(8)],
                    f'{pasta}/andar_{d}.png')
    salvar_tira([espectro_quadro(i, carga=c) for i, c in enumerate([1, 2, 3, 4, 4, 2])], f'{pasta}/ataque.png')
    salvar_tira([espectro_quadro(0, 'dor', flash=BRANCO), espectro_quadro(2, 'dor'), espectro_quadro(4, 'dor')],
                f'{pasta}/dano.png')
    fr = []
    for i in range(7):
        q = espectro_quadro(i, 'x', alpha=1 - i * 0.14)
        q = q.deslocar(0, -i * 2)
        fr.append(q)
    salvar_tira(fr, f'{pasta}/morte.png')


# ============================================================== GOLEM: ataque pesado (levanta e esmaga)
def golem_ataque(pasta):
    fr = []
    seq = [(0, 0), (-3, 1), (-6, 2), (-8, 3), (-8, 3), (4, 0), (6, 0), (2, 0)]  # (elevação braços, tremor)
    for i, (elev, tr) in enumerate(seq):
        q = golem_quadro(0, elev=elev)
        if i in (5, 6):
            # impacto no chão: rachaduras + poeira
            for k in range(6):
                a = k * 60
                x = 32 + math.cos(math.radians(a)) * (16 + i * 2)
                y = 52 + math.sin(math.radians(a)) * 4
                q.circulo(x, y, 2.4, (200, 190, 170, 200))
        q = q.deslocar(tr if i % 2 else -tr, 0)
        fr.append(q)
    salvar_tira(fr, f'{pasta}/ataque.png')


# ============================================================== projéteis/efeitos de status
def efeitos_status(pasta):
    # orbe de maldição (16x16, 4 quadros)
    fr = []
    for i in range(4):
        t = Tela(16, 16)
        t.circulo(8, 8, 6 + (i % 2) * 0.6, (160, 60, 230, 110))
        t.circulo(8, 8, 4, (190, 90, 255, 255))
        t.circulo(7.4, 7.4, 1.6, (255, 220, 255, 255))
        for k in range(3):
            a = i * 0.8 + k * 2.1
            t.set(8 + math.cos(a) * 6, 8 + math.sin(a) * 6, (230, 160, 255, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/maldicao.png')
    # gota de sangue (8x8, 4 quadros caindo)
    fr = []
    for i in range(4):
        t = Tela(8, 12)
        y = 1 + i * 2
        t.set(4, y, (220, 30, 40, 255))
        t.set(3, y + 1, (220, 30, 40, 255)); t.set(4, y + 1, (180, 10, 30, 255)); t.set(5, y + 1, (160, 10, 20, 255))
        t.set(4, y + 2, (160, 10, 20, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/sangue.png')
    # gosma de slime (8x8, 4 quadros)
    fr = []
    for i in range(4):
        t = Tela(8, 12)
        y = 1 + i * 2
        t.circulo(4, y + 1, 1.8 - i * 0.2, (90, 220, 90, 230))
        t.set(4, y, (180, 255, 160, 255))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/gosma.png')
    # marcador de pancada do golem (aviso no chão, 48x24, 4 quadros pulsando)
    fr = []
    for i in range(4):
        t = Tela(48, 24)
        t.elipse(24, 12, 20 + i * 0.5, 9 + i * 0.25, (220, 40, 40, 50 + i * 25))
        t.anel(24, 12, 20, 1.5, (255, 80, 60, 200))
        fr.append(t)
    salvar_tira(fr, f'{pasta}/aviso.png')


if __name__ == '__main__':
    base = ROOT
    slime(base + '/inimigos/slime/novo')
    slime(base + '/inimigos/slime_rei', coroa=True,
          verde=((90, 210, 90, 255), (28, 120, 50, 255), (170, 250, 140, 255)))
    morcego(base + '/inimigos/morcego')
    golem(base + '/inimigos/golem')
    efeitos(base + '/efeitos')
    espectro(base + '/inimigos/espectro')
    golem_ataque(base + '/inimigos/golem')
    efeitos_status(base + '/efeitos')
    print('ok')
