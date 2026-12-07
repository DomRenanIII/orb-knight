"""Arte v3: recursos mineráveis, muros que se conectam (estilo Clash of Clans), sapador,
NPCs, altar, névoa de chefe, mancha de essência, ícones de recursos e itens.
Paleta mais adulta: cores saturadas porém profundas (carmesim, verde-musgo, azul-petróleo, ouro velho)."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, ROOT, corpo, olhos, chapeu
from inimigos import massa, pintar, sombra, olho_orb
import construcoes as C
import cenario

OUT = ROOT
def c4(c, a=255):
    return (int(c[0]), int(c[1]), int(c[2]), a)


# paleta adulta
MUSGO = ((52, 120, 70), (24, 66, 48), (98, 170, 92))
MUSGO2 = ((86, 132, 52), (40, 76, 38), (140, 182, 78))
PEDRA = ((128, 124, 140), (72, 68, 88), (176, 172, 188), (48, 44, 60))
FERRO = ((150, 92, 70), (96, 54, 44), (196, 136, 104))  # veio de ferro (ferrugem)
CRISTAL = ((90, 200, 230), (34, 104, 168), (210, 250, 255))
MADEIRA = ((126, 78, 46), (74, 42, 28), (168, 112, 66))
OURO = ((226, 178, 64), (150, 104, 30), (255, 230, 150))


# ============================================================== RECURSOS
def arvore_recurso(var, fase=0, toco=False):
    W, H = 64, 96
    t = Tela(W, H)
    sombra(t, 34, 88, 20, 120)
    tr = Tela(W, H)
    topo = 78 if toco else 52
    for y in range(topo, 89):
        larg = 5 + (2 if y > 82 else 0)
        for x in range(-larg, larg + 1):
            c = MADEIRA[0] if x < larg - 2 else MADEIRA[1]
            if x < -larg + 2:
                c = MADEIRA[2]
            tr.set(32 + x, y, c4(c))
    if toco:
        # topo do toco com anéis
        for x in range(-5, 6):
            tr.set(32 + x, topo, c4((206, 168, 112)))
            tr.set(32 + x, topo + 1, c4((176, 132, 84)))
        tr.set(31, topo, c4((140, 96, 60))); tr.set(33, topo, c4((140, 96, 60)))
    tr.contornar(c4(CONTORNO))
    t.colar(tr)
    if toco:
        return t
    pal = [MUSGO, MUSGO2, ((60, 110, 96), (26, 58, 60), (110, 160, 120))][var % 3]
    bal = [0, 1, 1, 0][fase]
    blobs = [(32, 34, 24, 21), (18, 44, 13, 12), (46, 44, 13, 12), (32, 20, 16, 14), (24, 30, 12, 10), (42, 28, 12, 11)]
    m = np.zeros((H, W), bool)
    for (bx, by, rx, ry) in blobs:
        m |= massa(W, H, bx + bal * (1 if by < 36 else 0.5), by, rx, ry)
    copa = pintar(m, c4(pal[0]), c4(pal[1]), c4(pal[2]))
    rng = np.random.RandomState(var + 7)
    for i in range(55):
        x, y = rng.randint(8, 56), rng.randint(6, 62)
        if m[y, x] and copa.get(x, y)[:3] == tuple(pal[0]):
            copa.set(x, y, c4(pal[1]))
            if m[y - 1, x + 1]:
                copa.set(x + 1, y - 1, c4(pal[2]))
    if var % 3 == 2:
        for (x, y) in [(22, 36), (40, 26), (34, 46), (46, 40)]:
            copa.circulo(x + bal, y, 1.6, c4((200, 30, 50)))
    t.colar(copa)
    return t


def rocha_recurso(tipo='pedra', esgotado=False):
    W, H = 48, 40
    t = Tela(W, H)
    sombra(t, 25, 34, 18, 110)
    if esgotado:
        for (x, y, r) in [(16, 30, 4), (28, 31, 5), (36, 29, 3), (22, 27, 3)]:
            p = Tela(W, H)
            p.circulo(x, y, r, c4(PEDRA[1]))
            p.circulo(x - 1, y - 1, r * 0.6, c4(PEDRA[0]))
            p.contornar(c4(CONTORNO))
            t.colar(p)
        return t
    m = massa(W, H, 24, 22, 17, 12) | massa(W, H, 16, 17, 9, 8) | massa(W, H, 32, 16, 8, 7)
    t.colar(pintar(m, c4(PEDRA[0]), c4(PEDRA[1]), c4(PEDRA[2])))
    if tipo == 'ferro':
        rng = np.random.RandomState(3)
        for i in range(9):
            x, y = rng.randint(10, 38), rng.randint(10, 30)
            if m[y, x]:
                for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
                    if m[y + dy, x + dx]:
                        t.set(x + dx, y + dy, c4(FERRO[0] if (dx + dy) else FERRO[2]))
                t.set(x + 2, y + 1, c4(FERRO[1]))
    else:
        for (x0, y0) in [(14, 20), (30, 24)]:
            for k in range(5):
                t.set(x0 + k // 2, y0 + k, c4(PEDRA[3]))
    # musgo
    for x in range(12, 22):
        if m[11, x]:
            t.set(x, 11, c4(MUSGO[2])); t.set(x, 12, c4(MUSGO[0]))
    return t


def cristal_recurso(fase=0, esgotado=False):
    W, H = 40, 48
    t = Tela(W, H)
    sombra(t, 21, 42, 13, 100)
    base = Tela(W, H)
    base.colar(pintar(massa(W, H, 20, 38, 13, 6), c4(PEDRA[0]), c4(PEDRA[1]), c4(PEDRA[2]), brilho=False))
    t.colar(base)
    if esgotado:
        for (x, h) in [(15, 4), (24, 3)]:
            for k in range(h):
                t.set(x, 34 - k, c4(CRISTAL[1]))
        return t
    pulso = [0, 1, 2, 1][fase % 4]
    C.brilho(t, 20, 22, 14 + pulso, CRISTAL[0], 40 + pulso * 12)
    cr = Tela(W, H)
    for (cx, alt, larg, inc) in [(20, 30, 5, 0), (12, 18, 3.5, -0.25), (28, 22, 4, 0.2)]:
        for k in range(alt):
            w = larg * (1 - (k / alt) ** 1.6)
            x0 = cx + inc * k
            for x in range(int(-w - 0.5), int(w + 1.5)):
                cor = CRISTAL[2] if x < -w * 0.3 else (CRISTAL[0] if x < w * 0.4 else CRISTAL[1])
                cr.set(x0 + x, 36 - k, c4(cor))
    cr.contornar(c4((14, 30, 60)))
    t.colar(cr)
    # cintila
    sx = [17, 22, 11, 28][fase % 4]
    sy = [14, 20, 24, 18][fase % 4]
    for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
        t.set(sx + dx, sy + dy, c4(BRANCO))
    return t


def erva_recurso(fase=0, esgotado=False):
    W, H = 32, 28
    t = Tela(W, H)
    sombra(t, 16, 24, 11, 90)
    if esgotado:
        for x in range(9, 23, 3):
            t.set(x, 23, c4((80, 60, 40))); t.set(x, 22, c4((100, 80, 50)))
        return t
    b = [0, 1, 0, -1][fase] * 0.5
    m = massa(W, H, 11, 17, 7, 6) | massa(W, H, 20, 16, 8, 7) | massa(W, H, 16 + b, 11, 6, 5)
    t.colar(pintar(m, c4(MUSGO2[0]), c4(MUSGO2[1]), c4(MUSGO2[2])))
    for (x, y) in [(9, 13), (19, 9), (23, 15), (14, 17)]:
        t.set(x + b, y, c4((230, 60, 90))); t.set(x + 1 + b, y, c4((255, 140, 160)))
        t.set(x + b, y + 1, c4((170, 30, 60)))
    return t


# ============================================================== MUROS QUE SE CONECTAM (16 variações)
MURO_MAT = {
    'palicada': (MADEIRA, None),
    'muro': (PEDRA[:3], PEDRA[3]),
    'muro_espinhos': (((110, 108, 124), (60, 58, 72), (160, 158, 176)), (44, 42, 56)),
}


def muro_peca(material, mascara, dano=False):
    """mascara: bits N=1, L=2, S=4, O=8 (vizinhos que também são muro)."""
    W, H = 32, 44
    t = Tela(W, H)
    pal = MURO_MAT[material][0]
    junta = MURO_MAT[material][1] or (pal[1][0] - 20, pal[1][1] - 15, pal[1][2] - 10)
    m = Tela(W, H)
    ALT = 14   # altura da face da frente
    base_y = 40  # chão (centro da célula ~ y 28)
    cx = 16
    larg = 7    # meia-largura do pilar/segmento

    def bloco(x0, x1, ytopo, yfundo_topo):
        """face de cima (de ytopo até yfundo_topo) + face da frente (ALT px)."""
        for y in range(ytopo, yfundo_topo + ALT + 1):
            for x in range(x0, x1 + 1):
                frente = y > yfundo_topo
                if material == 'palicada':
                    estaca = (x // 4) % 2
                    c = pal[2] if not frente else (pal[0] if estaca else pal[1])
                    if frente and x % 4 == 0:
                        c = pal[1]
                else:
                    if not frente:
                        c = pal[2] if (x + y) % 7 else pal[0]
                    else:
                        fy = y - yfundo_topo
                        linha = fy // 4
                        off = (linha % 2) * 4
                        if fy % 4 == 0 or (x + off) % 8 == 0:
                            c = junta
                        else:
                            c = pal[0] if fy < ALT - 3 else pal[1]
                m.set(x, y, c4(c))

    topo_c = base_y - ALT - 12  # topo do pilar central
    # braços N e S (vistos de cima, estreitos)
    if mascara & 1:
        bloco(cx - larg, cx + larg, 0, topo_c + 4)
    # braços L e O (segmentos horizontais)
    if mascara & 8:
        bloco(0, cx, topo_c + 2, topo_c + 11)
    if mascara & 2:
        bloco(cx, W - 1, topo_c + 2, topo_c + 11)
    if mascara & 4:
        bloco(cx - larg, cx + larg, topo_c + 6, H - ALT - 1)
    # pilar central (um pouco mais alto)
    bloco(cx - larg - 1, cx + larg + 1, topo_c, topo_c + 9)
    m.contornar(c4(CONTORNO))
    t.colar(m)
    if material == 'palicada':
        # pontas afiadas no pilar
        for x in range(cx - larg, cx + larg + 1, 4):
            t.set(x + 1, topo_c - 1, c4(pal[2])); t.set(x + 2, topo_c - 1, c4(pal[2]))
            t.set(x + 1, topo_c - 2, c4((230, 200, 150)))
            t.set(x + 1, topo_c - 3, c4(CONTORNO))
        # corda
        for x in range(0, W):
            if t.get(x, topo_c + 16)[3] and t.get(x, topo_c + 16)[:3] != CONTORNO[:3]:
                t.set(x, topo_c + 16, c4((196, 168, 110)))
    if material == 'muro_espinhos':
        e = Tela(W, H)
        for x in range(cx - larg, cx + larg + 1, 3):
            for k in range(4):
                e.set(x, topo_c - 1 - k, c4((210, 214, 226) if k < 2 else (120, 124, 140)))
        for y in (topo_c + 14, topo_c + 20):
            for x in (1, 30):
                if t.get(x, y)[3]:
                    for k in range(3):
                        e.set(x - k if x < 16 else x + k, y, c4((210, 214, 226)))
        e.contornar(c4(CONTORNO))
        t.colar(e)
    if dano:
        C.rachaduras(t, [(cx - larg, topo_c + 6, cx + larg, base_y - 4)], seed=mascara, qtd=3)
    return t


def muros():
    pasta = OUT + '/construcoes/muros'
    os.makedirs(pasta, exist_ok=True)
    for mat in MURO_MAT:
        salvar_tira([muro_peca(mat, k) for k in range(16)], f'{pasta}/{mat}.png')
        salvar_tira([muro_peca(mat, k, True) for k in range(16)], f'{pasta}/{mat}_dano.png')


# ============================================================== SAPADOR (quebra-muros, com barril de pólvora)
def sapador_quadro(fase, tipo='normal', flash=None):
    S = 64
    t = Tela(S, S)
    pulo = abs(math.sin(fase / 8 * math.pi * 2)) * 3
    cx, cy = 32, 36 - pulo
    sombra(t, 33, 54, 10, 100)
    pele, pele_esc, pele_cla = (64, 110, 76, 255), (30, 60, 44, 255), (110, 160, 110, 255)
    if flash:
        pele = pele_esc = pele_cla = flash
    t.colar(pintar(massa(S, S, cx, cy, 10, 9.5), pele, pele_esc, pele_cla))
    # orelhas pontudas
    o = Tela(S, S)
    for lado in (-1, 1):
        for k in range(5):
            o.set(cx + lado * (9 + k), cy - 3 - k // 2, pele)
    o.contornar(CONTORNO)
    t.colar(o)
    if tipo == 'normal':
        for lado in (-1, 1):
            t.set(cx + lado * 4, cy - 1, (255, 200, 40, 255)); t.set(cx + lado * 4 - lado, cy - 1, (255, 200, 40, 255))
        for x in range(-3, 4):
            t.set(cx + x, cy + 4, (20, 10, 10, 255))
        t.set(cx - 2, cy + 5, BRANCO); t.set(cx + 2, cy + 5, BRANCO)
    else:
        for lado in (-1, 1):
            for k in range(3):
                t.set(cx + lado * 4 - 1 + k, cy - 2 + k, PRETO)
    # barril nas costas (acima da cabeça)
    b = Tela(S, S)
    by = cy - 18 - pulo * 0.3
    for y in range(int(by), int(by) + 11):
        for x in range(-6, 7):
            c = MADEIRA[0] if x < 3 else MADEIRA[1]
            if x == -6 or x == -5:
                c = MADEIRA[2]
            if y in (int(by) + 2, int(by) + 8):
                c = (70, 70, 84)
            b.set(cx + x, y, c4(c))
    b.contornar(CONTORNO)
    t.colar(b)
    # pavio aceso
    t.set(cx + 2, by - 1, (60, 40, 30, 255)); t.set(cx + 3, by - 2, (60, 40, 30, 255))
    C.chama(t, cx + 4, by - 3, fase, 0.6)
    return t


def sapador():
    pasta = OUT + '/inimigos/sapador'
    os.makedirs(pasta, exist_ok=True)
    fr = [sapador_quadro(i) for i in range(8)]
    for d in ('baixo', 'cima', 'direita', 'esquerda'):
        salvar_tira(fr, f'{pasta}/andar_{d}.png')
    salvar_tira([sapador_quadro(0, 'dor', BRANCO), sapador_quadro(2, 'dor'), sapador_quadro(4, 'dor')], f'{pasta}/dano.png')
    salvar_tira([sapador_quadro(i, 'dor') for i in range(4)], f'{pasta}/morte.png')


# ============================================================== NPCs
def npc_maren(fase):
    """Irmã Maren: guardiã cega do altar. Orb pálido sob um capuz cinza, venda nos olhos, vela na mão."""
    S = 64
    t = Tela(S, S)
    resp = math.sin(fase / 8 * math.tau)
    cx, cy = 32, 34 - resp * 0.6
    sombra(t, 33, 55, 13, 110)
    # manto
    m = massa(S, S, cx, cy + 8, 15, 14) & (np.mgrid[0:S, 0:S][0] < 56)
    t.colar(pintar(m, (88, 84, 96, 255), (46, 42, 56, 255), (130, 126, 140, 255), brilho=False))
    # rosto (orb pálido)
    t.colar(pintar(massa(S, S, cx, cy - 2, 9, 9), (226, 206, 196, 255), (160, 130, 126, 255), (250, 238, 230, 255)))
    # capuz
    cap = Tela(S, S)
    for y in range(int(cy - 14), int(cy + 4)):
        for x in range(-12, 13):
            dx = x / 12
            dy = (y - (cy - 3)) / 11
            if dx * dx + dy * dy <= 1 and not (abs(x) < 8 and y > cy - 9):
                cap.set(cx + x, y, (70, 66, 80, 255) if x < 4 else (46, 42, 56, 255))
    cap.contornar(CONTORNO)
    t.colar(cap)
    # venda
    for x in range(-8, 9):
        t.set(cx + x, cy - 3, (200, 190, 176, 255)); t.set(cx + x, cy - 2, (160, 150, 140, 255))
    t.set(cx - 9, cy - 1, (200, 190, 176, 255)); t.set(cx - 10, cy, (200, 190, 176, 255))
    # vela
    vx, vy = cx + 12, cy + 6
    for y in range(int(vy), int(vy) + 8):
        t.set(vx, y, (236, 226, 200, 255)); t.set(vx + 1, y, (200, 186, 160, 255))
    C.brilho(t, vx, vy - 3, 6 + (fase % 2), (255, 190, 90), 50)
    C.chama(t, vx, vy - 1, fase, 0.5)
    return t


def npc_doran(fase):
    """Doran, o ferreiro: orb queimado, avental de couro, martelo. Metade do rosto é cicatriz."""
    S = 64
    t = Tela(S, S)
    resp = math.sin(fase / 8 * math.tau)
    cx, cy = 32, 32 - resp * 0.6
    sombra(t, 33, 55, 15, 110)
    t.colar(pintar(massa(S, S, cx, cy, 14, 14), (164, 70, 50, 255), (90, 34, 30, 255), (206, 116, 86, 255)))
    # cicatriz de queimadura no lado direito
    rng = np.random.RandomState(2)
    for i in range(30):
        x, y = cx + rng.randint(2, 11), cy + rng.randint(-9, 6)
        if t.get(x, y)[3] and t.get(x, y)[:3] != CONTORNO[:3]:
            t.set(x, y, (120, 50, 50, 255) if i % 2 else (190, 110, 100, 255))
    # olhos (um sério, um leitoso)
    olho_orb(t, cx - 8, cy - 4, pupila=(60, 30, 20, 255))
    for yy in range(6):
        for xx in range(5):
            if t.get(cx + 3 + xx, cy - 4 + yy)[3]:
                pass
    for dx, dy in [(1, 1), (2, 1), (3, 1), (1, 2), (2, 2), (3, 2), (1, 3), (2, 3), (3, 3)]:
        t.set(cx + 3 + dx, cy - 4 + dy, (210, 210, 200, 255))
    for x in range(cx + 3, cx + 9):
        t.set(x, cy - 5, CONTORNO)
    # bigode grosso
    for x in range(-6, 7):
        t.set(cx + x, cy + 4 + (1 if abs(x) > 3 else 0), (60, 40, 30, 255))
        t.set(cx + x, cy + 5 + (1 if abs(x) > 3 else 0), (40, 26, 20, 255))
    # avental
    for y in range(int(cy + 6), int(cy + 15)):
        for x in range(-8, 9):
            if t.get(cx + x, y)[3]:
                t.set(cx + x, y, (96, 64, 40, 255) if x < 5 else (70, 46, 30, 255))
    # martelo
    a = -0.6 + resp * 0.1
    hx, hy = cx + 15, cy + 8
    mt = Tela(S, S)
    mt.linha(hx, hy, hx + math.cos(a - 1.2) * 14, hy + math.sin(a - 1.2) * 14, (110, 70, 40, 255), largura=2)
    ex, ey = hx + math.cos(a - 1.2) * 14, hy + math.sin(a - 1.2) * 14
    mt.retangulo(ex - 4, ey - 3, ex + 4, ey + 2, (90, 92, 104, 255))
    mt.set(ex - 3, ey - 2, (170, 172, 186, 255))
    mt.contornar(CONTORNO)
    t.colar(mt)
    return t


def casca(var=0):
    """Casca de um orb caído (corpo vazio e rachado) — decoração de lore."""
    S = 48
    t = Tela(S, S)
    sombra(t, 25, 38, 15, 100)
    m = massa(S, S, 24, 30, 14, 10)
    t.colar(pintar(m, (116, 108, 112, 255), (66, 58, 64, 255), (156, 148, 150, 255)))
    C.rachaduras(t, [(12, 22, 36, 36)], seed=var + 1, qtd=5)
    for x in range(19, 30):
        t.set(x, 22 + (x % 3 == 0), (36, 30, 36, 255))
    return t


def nota(fase=0):
    S = 24
    t = Tela(S, S)
    sombra(t, 12, 20, 8, 90)
    for y in range(8, 19):
        for x in range(5, 19):
            t.set(x, y, (216, 196, 150, 255) if (x + y) % 9 else (190, 166, 120, 255))
    for y in (11, 13, 15):
        for x in range(7, 17, 1):
            if x % 3:
                t.set(x, y, (90, 60, 40, 255))
    t.contornar(CONTORNO)
    if fase % 2 == 0:
        t.set(18, 6, (255, 230, 150, 255)); t.set(6, 5, (255, 230, 150, 200))
    return t


# ============================================================== ALTAR, NÉVOA, MANCHA
def altar(fase, aceso=True):
    W, H = 48, 72
    t = Tela(W, H)
    sombra(t, 25, 66, 18, 120)
    p = Tela(W, H)
    # degraus
    for y in range(56, 66):
        r = 4 + (y - 56) // 3 * 2
        for x in range(-12 - r // 2, 13 + r // 2):
            p.set(24 + x, y, c4(PEDRA[2] if (y - 56) % 3 == 0 else PEDRA[0]))
    # coluna com runas
    for y in range(30, 56):
        for x in range(-6, 7):
            p.set(24 + x, y, c4(PEDRA[0] if x < 3 else PEDRA[1]))
    # bacia
    for y in range(24, 31):
        w = 12 - (30 - y) // 2
        for x in range(-w, w + 1):
            p.set(24 + x, y, c4(PEDRA[2] if y == 24 else PEDRA[0]))
    p.contornar(c4(CONTORNO))
    t.colar(p)
    for i, ry in enumerate((36, 43, 50)):
        cor = (255, 120, 60) if aceso and (fase // 2) % 3 == i else (120, 60, 50)
        t.set(24, ry, c4(cor)); t.set(23, ry + 1, c4(cor)); t.set(25, ry + 1, c4(cor)); t.set(24, ry + 2, c4(cor))
    if aceso:
        flut = [0, -1, -2, -1][fase % 4]
        C.brilho(t, 24, 14 + flut, 14 + (fase % 2), (255, 110, 60), 55)
        o = corpo(48, 48, 6.5, 6.5)
        t.colar(o, 24 - 48, 14 + flut - 48)
        C.chama(t, 24, 25, fase, 0.9)
        for k in range(3):
            f2 = (fase + k * 2) % 6
            t.set(18 + k * 6, 20 - f2 * 3, c4((255, 180, 100), int(255 * (1 - f2 / 6))))
    else:
        o = corpo(48, 48, 6.5, 6.5, base=(70, 60, 64, 255), escuro=(40, 34, 40, 255))
        t.colar(o, 24 - 48, 16 - 48)
    return t


def nevoa(fase):
    """Parede de névoa de chefe (tileável na vertical)."""
    W, H = 32, 64
    t = Tela(W, H)
    for y in range(H):
        for x in range(W):
            v = math.sin((y + fase * 4) * 0.25 + x * 0.3) + math.sin((y - fase * 3) * 0.17 - x * 0.2)
            a = int(110 + 60 * v)
            if a > 60:
                c = (236, 210, 170) if v > 0.8 else (196, 170, 150)
                t.set(x, y, (c[0], c[1], c[2], max(0, min(220, a))))
    return t


def mancha(fase):
    """Mancha de essência deixada ao morrer (pulsa em vermelho)."""
    W, H = 40, 32
    t = Tela(W, H)
    p = [0, 1, 2, 1][fase % 4]
    t.elipse(20, 22, 13 + p, 5 + p * 0.4, (150, 10, 30, 120))
    t.elipse(20, 22, 8 + p, 3 + p * 0.3, (230, 40, 60, 200))
    for k in range(4):
        f2 = (fase + k * 2) % 6
        t.set(12 + k * 5, 20 - f2 * 2.5, (255, 90, 110, int(255 * (1 - f2 / 6))))
    return t


# ============================================================== ÍCONES
def icones_v3():
    import ui_arte as U
    pasta = OUT + '/UI/arte/icones'
    def salvar(nome, desenho, fundo):
        t = U._fundo_icone(fundo)
        s = Tela(18, 18)
        desenho(s)
        s.contornar(CONTORNO)
        t.colar(s)
        t.imagem().save(f'{pasta}/{nome}.png')

    def madeira(s):
        for k in range(3):
            y = 6 + k * 3
            for x in range(3 + k, 14 - k):
                s.set(x, y, c4(MADEIRA[0])); s.set(x, y + 1, c4(MADEIRA[1]))
            s.set(14 - k, y, c4((206, 168, 112))); s.set(14 - k, y + 1, c4((176, 132, 84)))
    def pedra(s):
        s.colar(pintar(massa(18, 18, 9, 10, 6, 4.5), c4(PEDRA[0]), c4(PEDRA[1]), c4(PEDRA[2])))
    def ferro(s):
        for y in range(7, 13):
            for x in range(4 + (y - 7) // 2, 15 - (y - 7) // 2):
                s.set(x, y, c4((170, 172, 186) if y < 9 else (110, 112, 126)))
        s.set(6, 8, c4(BRANCO))
    def cristal(s):
        for k in range(10):
            w = 3 * (1 - abs(k - 5) / 5.5)
            for x in range(int(-w - 0.5), int(w + 1.5)):
                s.set(9 + x, 4 + k, c4(CRISTAL[2] if x < 0 else CRISTAL[0]))
    def erva(s):
        for k in range(8):
            s.set(9, 14 - k, c4(MUSGO2[0]))
        for (x, y) in [(6, 6), (12, 8), (7, 10), (11, 5)]:
            s.set(x, y, c4(MUSGO2[2])); s.set(x + 1, y, c4(MUSGO2[0])); s.set(x, y + 1, c4(MUSGO2[1]))
        s.set(9, 5, c4((230, 60, 90)))
    def essencia(s):
        s.circulo(9, 9, 5, c4((200, 20, 40)))
        s.circulo(8, 8, 2.5, c4((255, 110, 120)))
        s.set(7, 7, c4(BRANCO))
    def frasco(s):
        for y in range(8, 15):
            for x in range(5, 13):
                if (x - 8.5) ** 2 + (y - 11) ** 2 < 13:
                    s.set(x, y, c4((200, 20, 40) if y > 9 else (255, 110, 120)))
        for y in range(4, 8):
            s.set(8, y, c4((200, 200, 210))); s.set(9, y, c4((200, 200, 210)))
        s.set(8, 3, c4(OURO[0])); s.set(9, 3, c4(OURO[0]))
    def picareta(s):
        s.linha(5, 14, 11, 6, c4(MADEIRA[2]), largura=1.5)
        for k in range(-5, 6):
            s.set(11 + k * 0.8, 5 + abs(k) * 0.45, c4((180, 184, 198)))
    def couraca(s):
        for y in range(4, 15):
            w = 5 if y < 11 else 4
            for x in range(9 - w, 9 + w):
                s.set(x, y, c4((150, 154, 170) if x < 9 else (100, 104, 120)))
        for y in range(5, 14):
            s.set(9, y, c4((70, 74, 90)))
    def manto(s):
        for y in range(4, 15):
            w = 2 + (y - 4) // 2
            for x in range(9 - w, 9 + w):
                s.set(x, y, c4((70, 60, 110) if x < 9 else (46, 38, 80)))
        s.set(9, 7, c4(CRISTAL[0]))
    def runa(s):
        s.circulo(9, 9, 5.5, c4((70, 70, 84)))
        for (x, y) in [(9, 5), (9, 6), (9, 7), (8, 8), (10, 8), (9, 9), (9, 10), (7, 11), (11, 11), (9, 12)]:
            s.set(x, y, c4(CRISTAL[0]))
    def bandagem(s):
        for k in range(10):
            s.set(4 + k, 5 + k, c4((236, 226, 206))); s.set(5 + k, 5 + k, c4((206, 196, 176)))
        s.set(9, 10, c4((200, 30, 40)))
    def estamina(s):
        for k in range(8):
            s.set(9 + (k % 3) - 1, 4 + k, c4((180, 230, 110)))
            s.set(10 + (k % 3) - 1, 4 + k, c4((120, 190, 70)))
    def oleo(s):
        frasco(s)
        for y in range(9, 15):
            for x in range(5, 13):
                if s.get(x, y)[3]:
                    s.set(x, y, c4((240, 140, 40) if y > 10 else (255, 200, 90)))

    for nome, f, fundo in [('madeira', madeira, (70, 50, 36)), ('pedra', pedra, (54, 54, 66)), ('ferro', ferro, (80, 54, 46)),
                           ('cristal', cristal, (30, 60, 90)), ('erva', erva, (40, 70, 40)), ('essencia', essencia, (60, 20, 30)),
                           ('frasco', frasco, (70, 30, 40)), ('picareta', picareta, (60, 54, 48)), ('couraca', couraca, (50, 54, 66)),
                           ('manto', manto, (40, 34, 66)), ('runa', runa, (30, 40, 70)), ('bandagem', bandagem, (70, 60, 50)),
                           ('estamina', estamina, (40, 60, 30)), ('oleo', oleo, (80, 50, 20))]:
        salvar(nome, f, fundo)


def gerar():
    pasta = OUT + '/mapa1/recursos'
    os.makedirs(pasta, exist_ok=True)
    for v in range(3):
        salvar_tira([arvore_recurso(v, f) for f in range(4)], f'{pasta}/arvore{v}.png')
    salvar_tira([arvore_recurso(0, 0, True)], f'{pasta}/toco.png')
    salvar_tira([rocha_recurso('pedra')], f'{pasta}/rocha.png')
    salvar_tira([rocha_recurso('ferro')], f'{pasta}/ferro.png')
    salvar_tira([rocha_recurso('pedra', True)], f'{pasta}/escombro.png')
    salvar_tira([cristal_recurso(f) for f in range(4)], f'{pasta}/cristal.png')
    salvar_tira([cristal_recurso(0, True)], f'{pasta}/cristal_vazio.png')
    salvar_tira([erva_recurso(f) for f in range(4)], f'{pasta}/erva.png')
    salvar_tira([erva_recurso(0, True)], f'{pasta}/erva_vazia.png')
    muros()
    sapador()
    pn = OUT + '/historia/arte'
    os.makedirs(pn, exist_ok=True)
    salvar_tira([npc_maren(f) for f in range(8)], f'{pn}/maren.png')
    salvar_tira([npc_doran(f) for f in range(8)], f'{pn}/doran.png')
    salvar_tira([casca(v) for v in range(3)], f'{pn}/casca.png')
    salvar_tira([nota(f) for f in range(2)], f'{pn}/nota.png')
    salvar_tira([altar(f) for f in range(8)], f'{pn}/altar.png')
    salvar_tira([altar(0, False)], f'{pn}/altar_apagado.png')
    salvar_tira([nevoa(f) for f in range(8)], f'{pn}/nevoa.png')
    salvar_tira([mancha(f) for f in range(6)], f'{pn}/mancha.png')
    icones_v3()


if __name__ == '__main__':
    gerar()
    print('ok')
