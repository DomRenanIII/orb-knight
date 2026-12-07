"""Arte v3 (parte 2): chefes, chão das 4 regiões do modo história, objetos de cenário,
quadros das cinemáticas e a tela inicial no estilo Kingdom (camadas + rio refletindo)."""
import math, os
import numpy as np
from PIL import Image
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, ROOT, corpo, olhos, chapeu, espada
from inimigos import massa, pintar, sombra, slime_quadro, golem_quadro
import construcoes as C
from mundo_arte import c4, PEDRA, MADEIRA, MUSGO, MUSGO2, CRISTAL, OURO, arvore_recurso

ARTE = ROOT + '/historia/arte'


# ============================================================== CHEFES
def mae_podre():
    """A Mãe Podre: uma slime enorme de carne apodrecida, com crânios dentro."""
    pasta = ROOT + '/inimigos/mae_podre'
    os.makedirs(pasta, exist_ok=True)
    pal = ((128, 104, 84, 255), (64, 44, 50, 255), (178, 160, 120, 255))
    def q(sq, h, tipo='normal', flash=None, a=1.0):
        t = slime_quadro(sq, h, (0, 1), tipo, flash=flash, alpha=a, verde=pal)
        if not flash:
            for (x, y) in [(24, 40), (38, 42), (31, 46)]:
                yy = y - h
                t.circulo(x, yy, 2.4, (226, 216, 196, int(255 * a)))
                t.set(x - 1, yy, (40, 20, 20, int(255 * a))); t.set(x + 1, yy, (40, 20, 20, int(255 * a)))
            for k in range(5):  # bolhas de pus
                t.set(18 + k * 6, 34 + (k % 2) * 3 - h, (200, 210, 90, int(255 * a)))
        return t
    ciclo = [(0.82, 0), (0.92, 1), (1.12, 4), (1.06, 7), (1.0, 8), (1.08, 5), (1.12, 2), (0.85, 0)]
    for d in ('baixo', 'cima', 'direita', 'esquerda'):
        salvar_tira([q(s, h) for s, h in ciclo], f'{pasta}/andar_{d}.png')
    salvar_tira([q(0.7, 0), q(0.6, 0), q(0.55, 0), q(1.3, 6), q(1.2, 10), q(0.6, 0)], f'{pasta}/ataque.png')
    salvar_tira([q(0.75, 0, 'dor', BRANCO), q(1.15, 2, 'dor'), q(0.9, 0, 'dor')], f'{pasta}/dano.png')
    salvar_tira([q(0.8 - i * 0.07, 0, 'x', a=1 - i * 0.1) for i in range(8)], f'{pasta}/morte.png')


def _recolor(img, mapa):
    a = np.array(img.convert('RGBA')).astype(int)
    out = a.copy()
    for (orig, novo) in mapa:
        m = (np.abs(a[:, :, :3] - np.array(orig)).sum(axis=2) < 18) & (a[:, :, 3] > 0)
        out[m, :3] = novo
    return Image.fromarray(out.astype('uint8'))


def guardiao():
    """O Guardião Juramentado: golem de basalto acorrentado, runas vermelhas no peito."""
    pasta = ROOT + '/inimigos/guardiao'
    os.makedirs(pasta, exist_ok=True)
    mapa = [((132, 128, 140), (64, 58, 70)), ((72, 68, 84), (34, 28, 40)), ((178, 176, 188), (104, 96, 112)),
            ((255, 170, 40), (255, 40, 40)), ((255, 110, 0), (170, 0, 20)), ((255, 230, 120), (255, 160, 140))]
    for nome in ('andar_baixo', 'andar_cima', 'andar_direita', 'andar_esquerda', 'ataque', 'dano', 'morte'):
        img = Image.open(f'{ROOT}/inimigos/golem/{nome}.png')
        img = _recolor(img, mapa)
        arr = np.array(img)
        n = arr.shape[1] // 64
        for i in range(n):
            # runas e correntes por cima de cada quadro
            ox = i * 64
            for (x, y) in [(30, 36), (31, 37), (32, 36), (31, 35), (31, 38), (27, 41), (35, 41)]:
                if arr[y, ox + x, 3] > 0:
                    arr[y, ox + x] = (255, 50 + (i * 30) % 80, 40, 255)
            for k in range(10):
                x, y = ox + 14 + k * 3, 44 + (k % 2)
                if 0 <= y < 64 and arr[y, x, 3] > 0:
                    arr[y, x] = (150, 150, 160, 255) if k % 2 else (90, 90, 100, 255)
        Image.fromarray(arr).save(f'{pasta}/{nome}.png')


def bispo_quadro(fase, modo='idle', carga=0.0, flash=None, alpha=1.0, quebra=0.0):
    W = H = 96
    t = Tela(W, H)
    flut = math.sin(fase / 8 * math.tau) * 3
    cx, cy = 48, 46 + flut
    sombra(t, 49, 88, 16 - flut * 0.4, 110)
    # halo de eclipse (anel dourado com coroa de luz)
    if quebra < 1.0:
        h = Tela(W, H)
        raio = 30 + carga * 4
        for a in range(0, 360, 3):
            r = math.radians(a + fase * 6)
            comp = 3 + (math.sin(a * 0.2 + fase) + 1) * 3 + carga * 6
            for k in range(int(comp)):
                x = cx + math.cos(r) * (raio + k)
                y = cy - 4 + math.sin(r) * (raio + k)
                h.set(x, y, (255, 200 - k * 12, 80, int(200 * (1 - k / comp) * (1 - quebra))))
        h.anel(cx, cy - 4, raio, 3, (255, 220, 120, int(255 * (1 - quebra))))
        h.anel(cx, cy - 4, raio - 3, 2, (120, 60, 20, int(255 * (1 - quebra))))
        t.colar(h)
    # manto em tentáculos
    m = Tela(W, H)
    for k in range(7):
        x0 = cx - 18 + k * 6
        onda = math.sin(fase / 8 * math.tau + k) * 3
        comp = 22 + (k % 3) * 6
        for j in range(comp):
            w = 4 * (1 - j / comp)
            for x in range(int(-w), int(w) + 1):
                m.set(x0 + x + onda * (j / comp), cy + 8 + j, (36, 18, 32, 255) if x < 1 else (22, 10, 20, 255))
    m.contornar(CONTORNO)
    t.colar(m)
    # corpo: orb negro com borda carmesim
    base, esc, cla = (44, 22, 40, 255), (20, 8, 18, 255), (110, 40, 70, 255)
    if flash:
        base = esc = cla = flash
    t.colar(corpo(cx, cy, 17, 17, base=base, escuro=esc))
    # luz de borda carmesim
    for a in range(-40, 60, 4):
        r = math.radians(a)
        t.set(cx + math.cos(r) * 15.5, cy + math.sin(r) * 15.5, (220, 30, 60, 255))
    # mitra
    mi = Tela(W, H)
    for k in range(18):
        w = 9 - k * 0.38
        for x in range(int(-w), int(w) + 1):
            mi.set(cx + x, cy - 15 - k, (226, 214, 190, 255) if x < 2 else (176, 160, 136, 255))
    for k in range(18):
        mi.set(cx, cy - 15 - k, OURO[0] + (255,))
    for x in range(-9, 10):
        mi.set(cx + x, cy - 15, (200, 150, 50, 255))
    mi.contornar(CONTORNO)
    t.colar(mi)
    # olho único
    if modo != 'morte' or quebra < 0.5:
        ab = 3 if not flash else 1
        for x in range(-4, 5):
            for y in range(-ab + abs(x) // 3, ab - abs(x) // 3 + 1):
                t.set(cx + x, cy + y, (255, 230, 220, 255))
        t.circulo(cx, cy, 1.8, (200, 0, 40, 255))
        t.set(cx, cy, PRETO)
    if carga > 0:
        g = Tela(W, H)
        g.circulo(cx, cy + 26, 5 + carga * 5, (140, 0, 60, 120))
        g.circulo(cx, cy + 26, 3 + carga * 3, (255, 60, 120, 255))
        t.colar(g)
    if alpha < 1:
        t.alpha(alpha)
    return t


def bispo():
    pasta = ROOT + '/inimigos/bispo'
    os.makedirs(pasta, exist_ok=True)
    fr = [bispo_quadro(i) for i in range(8)]
    for d in ('baixo', 'cima', 'direita', 'esquerda'):
        salvar_tira(fr, f'{pasta}/andar_{d}.png')
    salvar_tira([bispo_quadro(i, carga=c) for i, c in enumerate([0.2, 0.5, 0.8, 1.0, 1.0, 0.7, 0.3, 0.0])], f'{pasta}/ataque.png')
    salvar_tira([bispo_quadro(0, flash=BRANCO), bispo_quadro(1), bispo_quadro(2)], f'{pasta}/dano.png')
    salvar_tira([bispo_quadro(i, 'morte', quebra=i / 11, alpha=1 - max(0, i - 6) / 6) for i in range(12)], f'{pasta}/morte.png')


# ============================================================== CHÃO DAS REGIÕES (256x256, tileável)
def _ruido(tam, seed, oitavas=5):
    rng = np.random.RandomState(seed)
    ys, xs = np.mgrid[0:tam, 0:tam].astype(np.float32)
    r = np.zeros((tam, tam), np.float32)
    for k in range(oitavas):
        fx, fy = rng.randint(1, 5), rng.randint(1, 5)
        r += np.sin((xs * fx + ys * fy) / tam * 6.283 + rng.rand() * 6.28) / (k + 1)
        r += np.sin((xs * fy - ys * fx) / tam * 6.283 + rng.rand() * 6.28) / (k + 1.5)
    return (r - r.min()) / (r.max() - r.min())


def chao(nome, tons, detalhes, seed):
    tam = 256
    t = Tela(tam, tam)
    n = _ruido(tam, seed)
    nivel = np.digitize(n, [0.3, 0.5, 0.72])
    cores = np.array([tons[0], tons[1], tons[2], tons[3]], np.uint8)
    t.px[:, :, :3] = cores[nivel]
    t.px[:, :, 3] = 255
    rng = np.random.RandomState(seed + 1)
    detalhes(t, rng, tam)
    t.imagem().save(f'{ARTE}/chao_{nome}.png')


def _tufos(t, rng, tam, qtd, c1, c2):
    for i in range(qtd):
        x, y = rng.randint(0, tam), rng.randint(0, tam)
        for dx, dy, c in [(0, 0, c1), (1, -1, c2), (2, 0, c1), (-1, -1, c2)]:
            t.px[(y + dy) % tam, (x + dx) % tam] = c


def chaos():
    def vila(t, rng, tam):
        _tufos(t, rng, tam, 120, (78, 74, 54, 255), (118, 108, 72, 255))
        for i in range(40):  # pedrinhas e cinza
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            t.px[y, x] = (140, 132, 126, 255)
            t.px[(y + 1) % tam, x] = (70, 64, 62, 255)
        for i in range(12):  # manchas de cinza clara
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            for k in range(6):
                t.px[(y + rng.randint(-2, 3)) % tam, (x + k) % tam] = (128, 120, 116, 255)
    chao('vila', [(64, 58, 56), (78, 70, 64), (92, 84, 72), (104, 96, 80)], vila, 11)

    def bosque(t, rng, tam):
        _tufos(t, rng, tam, 200, (30, 70, 48, 255), (70, 130, 76, 255))
        for i in range(50):  # folhas caídas vermelhas/ocres
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            c = [(150, 50, 40, 255), (170, 110, 40, 255), (110, 40, 40, 255)][i % 3]
            t.px[y, x] = c
            t.px[y, (x + 1) % tam] = c
        for i in range(8):  # raízes
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            for k in range(14):
                x += rng.choice([-1, 0, 1]); y += 1
                t.px[y % tam, x % tam] = (60, 40, 30, 255)
    chao('bosque', [(22, 52, 40), (30, 64, 46), (40, 78, 52), (52, 92, 58)], bosque, 23)

    def minas(t, rng, tam):
        for y in range(0, tam, 32):  # lajes
            for x in range(tam):
                t.px[y, x] = (30, 28, 36, 255)
        for y in range(tam):
            for x in range(((y // 32) % 2) * 16, tam, 32):
                t.px[y, x] = (30, 28, 36, 255)
        for i in range(70):
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            t.px[y, x] = (110, 104, 120, 255)
        for i in range(10):  # brilhos de cristal no chão
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            t.px[y, x] = (120, 220, 240, 255)
    chao('minas', [(50, 46, 58), (58, 54, 66), (66, 62, 76), (76, 72, 86)], minas, 37)

    def catedral(t, rng, tam):
        for y in range(tam):
            for x in range(tam):
                ladrilho = ((x // 32) + (y // 32)) % 2
                if x % 32 == 0 or y % 32 == 0:
                    t.px[y, x] = (24, 14, 20, 255)
                elif ladrilho:
                    c = t.px[y, x].astype(int)
                    t.px[y, x] = (min(255, c[0] + 30), c[1] + 6, c[2] + 10, 255)
        for i in range(30):  # veios do mármore
            x, y = rng.randint(0, tam), rng.randint(0, tam)
            for k in range(10):
                x += rng.choice([0, 1]); y += rng.choice([0, 1])
                t.px[y % tam, x % tam] = (150, 120, 120, 255)
    chao('catedral', [(48, 30, 38), (56, 34, 44), (64, 40, 50), (74, 46, 56)], catedral, 41)


# ============================================================== OBJETOS DE CENÁRIO
def casa_ruina():
    W, H = 96, 88
    t = Tela(W, H)
    sombra(t, 50, 82, 40, 120)
    c = Tela(W, H)
    C.parede(c, 10, 40, 86, 80, C.PEDRA_Q, seed=5)
    C.sombra_lateral(c, 10, 40, 86, 80, C.PEDRA_Q, 3)
    # parede quebrada no topo (irregular)
    rng = np.random.RandomState(4)
    for x in range(10, 87):
        corte = 40 + int(abs(math.sin(x * 0.17)) * 8 + rng.randint(0, 3))
        for y in range(40, corte):
            c.set(x, y, (0, 0, 0, 0))
    # vigas do telhado queimado
    for (x0, x1) in [(14, 50), (40, 82)]:
        c.linha(x0, 34, x1, 26 + (x1 - x0) * 0.1, c4((40, 26, 20)), largura=3)
    # porta arrombada e janela
    for y in range(58, 81):
        for x in range(42, 56):
            c.set(x, y, c4((20, 14, 16)))
    for y in range(52, 60):
        for x in range(64, 74):
            c.set(x, y, c4((26, 18, 22)))
    c.contornar(c4(CONTORNO))
    t.colar(c)
    C.hera(t, 20, 46, 26, 3)
    C.musgo(t, 10, 86, 70, 80, 2, 30)
    return t


def forca():
    W, H = 56, 96
    t = Tela(W, H)
    sombra(t, 28, 90, 22, 120)
    m = Tela(W, H)
    for y in range(12, 90):
        for x in range(10, 15):
            m.set(x, y, c4(MADEIRA[0] if x < 13 else MADEIRA[1]))
    for x in range(10, 46):
        for y in range(12, 17):
            m.set(x, y, c4(MADEIRA[0] if y < 15 else MADEIRA[1]))
    m.linha(14, 30, 28, 16, c4(MADEIRA[1]), largura=2)
    # plataforma
    for y in range(80, 90):
        for x in range(4, 52):
            m.set(x, y, c4(MADEIRA[2] if y == 80 else MADEIRA[0] if (x // 6) % 2 else MADEIRA[1]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    # corda com laço vazio balançando de leve
    for y in range(17, 44):
        t.set(40, y, c4((190, 160, 110)))
    t.anel(40, 49, 5, 1.5, c4((190, 160, 110)))
    return t


def tumulo(var):
    W, H = 32, 40
    t = Tela(W, H)
    sombra(t, 16, 36, 11, 100)
    m = Tela(W, H)
    if var == 0:
        for y in range(10, 36):
            w = 8 if y > 16 else int(8 - (16 - y) * 0.8)
            for x in range(-w, w + 1):
                m.set(16 + x, y, c4(PEDRA[0] if x < 4 else PEDRA[1]))
    else:
        for y in range(8, 36):
            for x in range(-2, 3):
                m.set(16 + x, y, c4(MADEIRA[0]))
        for x in range(-8, 9):
            for y in range(14, 18):
                m.set(16 + x, y, c4(MADEIRA[0]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    # terra remexida
    t.elipse(16, 36, 10, 3, c4((60, 46, 38)))
    return t


def arvore_morta(com_corda=False):
    W, H = 64, 104
    t = Tela(W, H)
    sombra(t, 34, 98, 18, 120)
    m = Tela(W, H)
    def galho(x, y, ang, comp, larg):
        for k in range(int(comp)):
            xx = x + math.cos(ang) * k
            yy = y + math.sin(ang) * k
            w = larg * (1 - k / comp)
            for d in range(int(-w), int(w) + 1):
                m.set(xx + d * 0.7, yy, c4((58, 44, 42) if d < 1 else (36, 26, 28)))
        return x + math.cos(ang) * comp, y + math.sin(ang) * comp
    topo = galho(32, 98, -math.pi / 2, 56, 4)
    a1 = galho(32, 60, -2.4, 22, 2)
    a2 = galho(32, 52, -0.6, 26, 2)
    galho(topo[0], topo[1], -2.0, 14, 1.4)
    galho(topo[0], topo[1], -1.0, 16, 1.4)
    galho(a1[0], a1[1], -1.9, 10, 1)
    galho(a2[0], a2[1], -1.2, 10, 1)
    m.contornar(c4(CONTORNO))
    t.colar(m)
    if com_corda:
        x0, y0 = int(a2[0] - 6), int(a2[1] + 4)
        for y in range(y0, y0 + 26):
            t.set(x0, y, c4((190, 160, 110)))
        t.anel(x0, y0 + 30, 4, 1.4, c4((190, 160, 110)))
    return t


def trilho():
    W, H = 32, 24
    t = Tela(W, H)
    for x in range(0, 32, 8):
        for y in range(4, 20):
            for k in range(4):
                t.set(x + k, y, c4(MADEIRA[1] if k == 3 else MADEIRA[0]))
    for y in (7, 16):
        for x in range(32):
            t.set(x, y, c4((150, 150, 164))); t.set(x, y + 1, c4((80, 80, 94)))
    return t


def carrinho():
    W, H = 48, 40
    t = Tela(W, H)
    sombra(t, 24, 35, 18, 110)
    m = Tela(W, H)
    for y in range(12, 30):
        w = 18 - (y - 12) // 4
        for x in range(-w, w + 1):
            m.set(24 + x, y, c4((90, 92, 104) if x < 8 else (56, 58, 70)))
    for x in range(-18, 19):
        m.set(24 + x, 12, c4((150, 152, 166)))
    for wx in (14, 34):
        m.circulo(wx, 31, 4, c4((40, 40, 50)))
    # minério dentro
    for (x, y) in [(18, 10), (24, 9), (30, 10), (21, 8)]:
        m.circulo(x, y, 2.6, c4((150, 92, 70)))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    return t


def viga():
    W, H = 64, 80
    t = Tela(W, H)
    m = Tela(W, H)
    for x0 in (8, 50):
        for y in range(14, 76):
            for x in range(x0, x0 + 6):
                m.set(x, y, c4(MADEIRA[0] if x < x0 + 4 else MADEIRA[1]))
    for y in range(10, 18):
        for x in range(4, 60):
            m.set(x, y, c4(MADEIRA[0] if y < 15 else MADEIRA[1]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    # lanterna
    t.retangulo(30, 18, 34, 24, c4((60, 50, 40)))
    C.brilho(t, 32, 22, 8, (255, 180, 80), 60)
    t.retangulo(31, 19, 33, 23, c4((255, 210, 110)))
    return t


def pilar():
    W, H = 48, 112
    t = Tela(W, H)
    sombra(t, 24, 106, 18, 120)
    m = Tela(W, H)
    for y in range(14, 104):
        for x in range(12, 37):
            u = (x - 12) / 24
            c = (110, 92, 100) if u < 0.25 else ((86, 70, 80) if u < 0.7 else (56, 44, 54))
            if (x - 12) % 6 == 0:
                c = (46, 36, 44)
            m.set(x, y, c4(c))
    for (y0, y1) in [(8, 14), (100, 106)]:
        for y in range(y0, y1):
            for x in range(8, 41):
                m.set(x, y, c4((130, 110, 118) if y == y0 else (90, 74, 84)))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    C.rachaduras(t, [(14, 30, 34, 90)], seed=7, qtd=3)
    return t


def candelabro(f):
    W, H = 24, 56
    t = Tela(W, H)
    sombra(t, 12, 52, 7, 100)
    m = Tela(W, H)
    for y in range(18, 52):
        m.set(12, y, c4(OURO[1])); m.set(11, y, c4(OURO[0]))
    for x in range(4, 21):
        m.set(x, 18, c4(OURO[0]))
    for x in (5, 12, 19):
        for y in range(12, 18):
            m.set(x, y, c4((236, 226, 200)))
    m.retangulo(8, 50, 16, 52, c4(OURO[1]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    for i, x in enumerate((5, 12, 19)):
        C.brilho(t, x, 8, 4, (255, 180, 80), 40)
        C.chama(t, x, 11, f + i, 0.5)
    return t


def estatua():
    """Estátua de um orb rezando, com o rosto arrancado."""
    W, H = 56, 96
    t = Tela(W, H)
    sombra(t, 28, 90, 20, 120)
    base = Tela(W, H)
    for y in range(70, 90):
        for x in range(8, 49):
            base.set(x, y, c4(PEDRA[2] if y == 70 else PEDRA[0] if x < 40 else PEDRA[1]))
    base.contornar(c4(CONTORNO))
    t.colar(base)
    o = corpo(48, 48, 18, 18, base=(150, 146, 156, 255), escuro=(90, 86, 100, 255))
    t.colar(o, 28 - 48, 50 - 48)
    C.rachaduras(t, [(16, 40, 40, 60)], seed=3, qtd=4)
    # rosto arrancado
    for x in range(20, 36):
        for y in range(44, 52):
            if (x - 28) ** 2 / 64 + (y - 48) ** 2 / 16 < 1:
                t.set(x, y, c4((40, 34, 44)))
    # mãos rezando
    t.circulo(28, 64, 3.5, c4((150, 146, 156)))
    return t


def ossos():
    W, H = 32, 16
    t = Tela(W, H)
    m = Tela(W, H)
    m.linha(4, 10, 16, 6, c4((226, 216, 196)), largura=2)
    m.linha(14, 12, 26, 9, c4((206, 196, 176)), largura=2)
    m.circulo(24, 6, 3.4, c4((226, 216, 196)))
    m.set(23, 6, c4((40, 30, 30))); m.set(25, 6, c4((40, 30, 30)))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    return t


def tapete():
    W, H = 32, 32
    t = Tela(W, H)
    for y in range(H):
        for x in range(W):
            borda = x < 3 or x > 28
            c = (120, 14, 30) if not borda else (200, 150, 50)
            if not borda and (x + y) % 8 == 0:
                c = (150, 24, 40)
            t.set(x, y, c4(c))
    return t


def fogueira(f):
    W, H = 40, 40
    t = Tela(W, H)
    C.brilho(t, 20, 26, 16 + (f % 2) * 2, (255, 140, 60), 50)
    m = Tela(W, H)
    m.linha(8, 34, 30, 28, c4(MADEIRA[1]), largura=3)
    m.linha(10, 28, 32, 34, c4(MADEIRA[0]), largura=3)
    for (x, y) in [(6, 35), (14, 37), (26, 37), (34, 35)]:
        m.circulo(x, y, 2.4, c4(PEDRA[0]))
    m.contornar(c4(CONTORNO))
    t.colar(m)
    C.chama(t, 20, 30, f, 2.0)
    C.chama(t, 15, 31, f + 1, 1.1)
    C.chama(t, 25, 31, f + 2, 1.2)
    for k in range(3):
        f2 = (f + k * 2) % 6
        t.set(16 + k * 5 + math.sin(f2) * 2, 18 - f2 * 3, c4((255, 200, 120), int(255 * (1 - f2 / 6))))
    return t


def objetos():
    os.makedirs(ARTE, exist_ok=True)
    salvar_tira([casa_ruina()], f'{ARTE}/casa_ruina.png')
    salvar_tira([forca()], f'{ARTE}/forca.png')
    salvar_tira([tumulo(0), tumulo(1)], f'{ARTE}/tumulo.png')
    salvar_tira([arvore_morta()], f'{ARTE}/arvore_morta.png')
    salvar_tira([arvore_morta(True)], f'{ARTE}/arvore_forca.png')
    salvar_tira([trilho()], f'{ARTE}/trilho.png')
    salvar_tira([carrinho()], f'{ARTE}/carrinho.png')
    salvar_tira([viga()], f'{ARTE}/viga.png')
    salvar_tira([pilar()], f'{ARTE}/pilar.png')
    salvar_tira([candelabro(f) for f in range(4)], f'{ARTE}/candelabro.png')
    salvar_tira([estatua()], f'{ARTE}/estatua.png')
    salvar_tira([ossos()], f'{ARTE}/ossos.png')
    salvar_tira([tapete()], f'{ARTE}/tapete.png')
    salvar_tira([fogueira(f) for f in range(6)], f'{ARTE}/fogueira.png')


# ============================================================== CINEMÁTICAS (320x180)
W, H = 320, 180


def ceu(t, faixas, ate=180, pont=True):
    for y in range(ate):
        k = min(len(faixas) - 1, int(y / ate * len(faixas)))
        k2 = min(len(faixas) - 1, int((y + 3) / ate * len(faixas)))
        for x in range(W):
            kk = k2 if (k2 != k and pont and (x + y) % 2 == 0) else k
            t.set(x, y, c4(faixas[kk]))


def silhueta(t, base, amp, freq, cor, seed=0, picos=False):
    rng = np.random.RandomState(seed)
    fase = rng.rand() * 6
    for x in range(W):
        h = base + math.sin(x * freq + fase) * amp + math.sin(x * freq * 2.7 + fase) * amp * 0.35
        if picos:
            h -= abs(math.sin(x * 0.21 + fase)) * amp * 0.8 * (rng.rand() > 0.3)
        for y in range(int(h), H):
            t.set(x, y, c4(cor))


def pinheiros(t, base, qtd, cor, seed, alt=(14, 30), luz=None):
    rng = np.random.RandomState(seed)
    for i in range(qtd):
        x = rng.randint(-10, W + 10)
        b = base + rng.randint(-3, 5)
        a = rng.randint(*alt)
        for k in range(a):
            w = (a - k) * 0.33 + (1 if k % 4 == 0 else 0)
            for xx in range(int(-w), int(w) + 1):
                c = cor
                if luz and xx > w * 0.4:
                    c = luz
                t.set(x + xx, b - k, c4(c))
        for y in range(b, H):
            t.set(x, y, c4(cor))


def brilho_grande(t, x, y, r, cor, forca=60):
    for k in range(4, 0, -1):
        g = Tela(W, H)
        g.circulo(x, y, r * k / 2, (cor[0], cor[1], cor[2], int(forca / k)))
        t.colar(g)


def castelo_silueta(t, x, y, escala=1.0, cor=(20, 10, 20), janelas=True):
    m = Tela(W, H)
    def ret(x0, y0, x1, y1):
        m.retangulo(x + x0 * escala, y + y0 * escala, x + x1 * escala, y + y1 * escala, c4(cor))
    ret(-30, -20, 30, 0); ret(-40, -36, -26, 0); ret(26, -36, 40, 0); ret(-12, -52, 12, -20)
    for (cx, w, h) in [(-33, 9, 16), (33, 9, 16), (0, 14, 22)]:
        for k in range(int(h * escala)):
            ww = w * escala * (1 - k / (h * escala))
            for xx in range(int(-ww), int(ww) + 1):
                m.set(x + cx * escala + xx, y + (-36 if cx else -52) * escala - k, c4(cor))
    t.colar(m)
    if janelas:
        for (jx, jy) in [(-35, -28), (33, -28), (-4, -44), (4, -44), (-20, -12), (18, -12)]:
            t.set(x + jx * escala, y + jy * escala, c4((255, 200, 90)))
            t.set(x + jx * escala, y + jy * escala + 1, c4((255, 160, 60)))


def orbs_caindo(t, n, seed, cor=(255, 220, 160)):
    rng = np.random.RandomState(seed)
    for i in range(n):
        x, y = rng.randint(20, 300), rng.randint(10, 120)
        comp = rng.randint(10, 30)
        for k in range(comp):
            a = int(200 * (1 - k / comp))
            t.set(x - k * 0.6, y - k, (cor[0], cor[1] - k * 3, cor[2] - k * 4, a))
        g = Tela(W, H)
        g.circulo(x, y, 2.2, c4(cor))
        t.colar(g)
        brilho_grande(t, x, y, 4, cor, 40)


def cinematicas():
    pasta = ARTE + '/cinematica'
    os.makedirs(pasta, exist_ok=True)
    # 1. os deuses-orbe no céu
    t = Tela(W, H)
    ceu(t, [(16, 22, 52), (28, 30, 74), (60, 44, 96), (120, 70, 110), (210, 120, 110), (250, 190, 140)])
    rng = np.random.RandomState(1)
    for i in range(80):
        t.set(rng.randint(0, W), rng.randint(0, 90), c4((255, 245, 230)))
    for i, (x, y, r) in enumerate([(80, 50, 9), (160, 34, 13), (240, 56, 8), (120, 80, 5), (205, 92, 6)]):
        brilho_grande(t, x, y, r * 2, (255, 220, 150), 70)
        g = Tela(W, H)
        g.colar(corpo(48, 48, r, r, base=(255, 236, 190, 255), escuro=(230, 170, 110, 255)), x - 48, y - 48)
        t.colar(g)
    silhueta(t, 140, 6, 0.03, (40, 28, 52), 2)
    silhueta(t, 152, 4, 0.05, (24, 16, 32), 3)
    t.imagem().save(f'{pasta}/01_deuses.png')
    # 2. a queda
    t = Tela(W, H)
    ceu(t, [(8, 8, 20), (18, 12, 32), (40, 18, 40), (90, 30, 40), (160, 50, 40)])
    orbs_caindo(t, 14, 5)
    silhueta(t, 128, 10, 0.02, (30, 16, 30), 4, True)
    castelo_silueta(t, 160, 150, 1.0, (14, 8, 14))
    silhueta(t, 160, 4, 0.04, (10, 6, 12), 6)
    for k in range(6):  # impactos em chamas no horizonte
        x = 30 + k * 52
        C.chama(t, x, 136, k, 2.0)
    t.imagem().save(f'{pasta}/02_queda.png')
    # 3. o bispo devora a luz
    t = Tela(W, H)
    ceu(t, [(4, 2, 8), (14, 4, 14), (30, 6, 20), (50, 8, 24)])
    for k in range(9):  # fios de luz sendo sugados
        a = k / 9 * math.tau
        for j in range(140):
            r = 150 - j
            x = 160 + math.cos(a + j * 0.02) * r
            y = 78 + math.sin(a + j * 0.02) * r * 0.6
            t.set(x, y, (255, 210 - j, 140 - j // 2, min(255, 60 + j)))
    b = bispo_quadro(3, carga=1.0).imagem().resize((192, 192), Image.NEAREST)
    img = t.imagem()
    img.alpha_composite(b, (64, -8))
    t = Tela(W, H)
    t.px = np.array(img)
    silhueta(t, 160, 3, 0.05, (6, 2, 8), 8)
    t.imagem().save(f'{pasta}/03_bispo.png')
    # 4. o reino apodrece
    t = Tela(W, H)
    ceu(t, [(30, 10, 18), (60, 16, 24), (110, 26, 30), (150, 44, 36), (90, 30, 30)])
    brilho_grande(t, 240, 46, 22, (220, 30, 40), 90)
    t.circulo(240, 46, 16, c4((200, 40, 40)))
    t.circulo(234, 42, 4, c4((170, 30, 34)))
    silhueta(t, 118, 8, 0.025, (40, 14, 20), 9)
    img = t.imagem()
    for (arq, x, y) in [('forca', 40, 70), ('arvore_forca', 220, 60), ('casa_ruina', 110, 80)]:
        im = Image.open(f'{ARTE}/{arq}.png')
        sil = np.array(im)
        sil[sil[:, :, 3] > 0, :3] = (16, 6, 10)
        img.alpha_composite(Image.fromarray(sil), (x, y))
    t = Tela(W, H)
    t.px = np.array(img)
    silhueta(t, 166, 3, 0.05, (12, 4, 8), 10)
    for i in range(7):  # corvos
        x, y = 60 + i * 30 + (i % 2) * 9, 30 + (i * 13) % 40
        for d in (-3, -2, -1, 1, 2, 3):
            t.set(x + d, y - abs(d) // 2 + (1 if abs(d) == 3 else 0), c4((10, 4, 8)))
        t.set(x, y, c4((10, 4, 8)))
    t.imagem().save(f'{pasta}/04_ruina.png')
    # 5. o despertar no altar
    t = Tela(W, H)
    ceu(t, [(6, 4, 8), (10, 6, 10), (14, 8, 12)])
    brilho_grande(t, 160, 96, 46, (255, 100, 50), 70)
    img = t.imagem()
    a = Image.open(f'{ARTE}/altar.png').crop((0, 0, 48, 72)).resize((96, 144), Image.NEAREST)
    img.alpha_composite(a, (112, 12))
    t = Tela(W, H)
    t.px = np.array(img)
    o = Tela()
    o.colar(corpo(48, 48, 12, 12))
    olhos(o, 48, 48, 12, 12, tipo='fechado')
    img = t.imagem()
    img.alpha_composite(o.imagem().resize((150, 150), Image.NEAREST), (-6, 52))
    img.save(f'{pasta}/05_despertar.png')
    # 6. final: devorar o eclipse
    t = Tela(W, H)
    ceu(t, [(0, 0, 0), (12, 0, 6), (30, 0, 12)])
    for k in range(3):
        t.anel(160, 80, 50 + k * 8, 2, (255, 200 - k * 50, 80, 220 - k * 60))
    brilho_grande(t, 160, 80, 40, (200, 20, 60), 80)
    o = Tela()
    o.colar(corpo(48, 48, 14, 14, base=(60, 0, 20, 255), escuro=(20, 0, 8, 255)))
    olhos(o, 48, 48, 14, 14, tipo='bravo')
    img = t.imagem()
    img.alpha_composite(o.imagem().resize((200, 200), Image.NEAREST), (60, -20))
    img.save(f'{pasta}/06_final_eclipse.png')
    # 7. final: quebrar-se (amanhecer)
    t = Tela(W, H)
    ceu(t, [(60, 90, 140), (120, 140, 170), (220, 170, 150), (255, 210, 150), (255, 236, 190)])
    brilho_grande(t, 160, 140, 40, (255, 230, 170), 90)
    silhueta(t, 140, 8, 0.02, (90, 110, 90), 11)
    silhueta(t, 156, 5, 0.04, (60, 90, 60), 12)
    rng = np.random.RandomState(13)
    for i in range(40):  # fragmentos subindo
        x, y = rng.randint(20, 300), rng.randint(20, 140)
        t.set(x, y, c4((255, 120, 110))); t.set(x, y + 1, c4((200, 40, 60), 160))
    t.imagem().save(f'{pasta}/07_final_amanhecer.png')


# ============================================================== TELA INICIAL (estilo Kingdom)
def titulo():
    pasta = ROOT + '/UI/arte/titulo2'
    os.makedirs(pasta, exist_ok=True)
    # céu fixo
    t = Tela(W, H)
    ceu(t, [(14, 18, 44), (24, 26, 64), (50, 36, 90), (96, 48, 104), (168, 66, 98), (226, 104, 84), (250, 160, 96), (255, 206, 132)], ate=118)
    rng = np.random.RandomState(2)
    for i in range(90):
        x, y = rng.randint(0, W), rng.randint(0, 60)
        t.set(x, y, c4((255, 246, 230) if i % 4 else (190, 210, 255)))
    t.imagem().save(f'{pasta}/ceu.png')
    # lua carmesim com halo (separada para pulsar)
    lua = Tela(64, 64)
    for k in range(4, 0, -1):
        g = Tela(64, 64)
        g.circulo(32, 32, 10 + k * 5, (255, 120, 100, int(40 / k)))
        lua.colar(g)
    lua.circulo(32, 32, 12, c4((255, 214, 190)))
    lua.circulo(28, 28, 3, c4((240, 186, 166)))
    lua.circulo(37, 36, 2.4, c4((240, 186, 166)))
    lua.imagem().save(f'{pasta}/lua.png')
    # nuvens tileáveis (largura 320)
    n = Tela(W, 60)
    for i in range(9):
        x0 = i * 36 + rng.randint(0, 20)
        y0 = rng.randint(14, 44)
        for k in range(5):
            g = Tela(W, 60)
            for dx in (0, W, -W):
                g.elipse(x0 + k * 7 + dx, y0 - (k % 2) * 3, 10 + rng.randint(0, 6), 4 + rng.randint(0, 3), (255, 170, 150, 60))
            n.colar(g)
    n.imagem().save(f'{pasta}/nuvens.png')
    # montanhas tileáveis
    m = Tela(W, H)
    for x in range(W):
        h1 = 92 + math.sin(x / W * math.tau * 2) * 12 + math.sin(x / W * math.tau * 5 + 1) * 5
        h2 = 104 + math.sin(x / W * math.tau * 3 + 2) * 8 + math.sin(x / W * math.tau * 7) * 3
        for y in range(int(h1), H):
            m.set(x, y, c4((86, 44, 86) if y > h1 + 1 else (160, 86, 110)))
        for y in range(int(h2), H):
            m.set(x, y, c4((58, 30, 66) if y > h2 + 1 else (110, 58, 90)))
    m.imagem().save(f'{pasta}/montanhas.png')
    # castelo distante na colina (camada fixa)
    c = Tela(W, H)
    for x in range(W):
        h = 112 - math.exp(-((x - 236) / 46) ** 2) * 14
        for y in range(int(h), 124):
            c.set(x, y, c4((40, 22, 50)))
    castelo_silueta(c, 236, 99, 0.72, (30, 16, 40))
    c.imagem().save(f'{pasta}/castelo.png')
    # florestas tileáveis (2 camadas, com luz de borda quente)
    for nome, base, cor, luz, seed, alt in [('floresta1', 118, (30, 22, 46), (70, 40, 70), 3, (10, 24)),
                                             ('floresta2', 124, (16, 12, 26), (110, 50, 60), 7, (16, 34))]:
        f = Tela(W, H)
        rng2 = np.random.RandomState(seed)
        for i in range(46):
            x = rng2.randint(0, W)
            b = base + rng2.randint(-2, 3)
            a = rng2.randint(*alt)
            for dx in (0, W, -W):
                for k in range(a):
                    w = (a - k) * 0.32 + (1 if k % 4 == 0 else 0)
                    for xx in range(int(-w), int(w) + 1):
                        f.set(x + dx + xx, b - k, c4(luz if xx > w * 0.5 and k > 2 else cor))
        for x in range(W):
            for y in range(base, 124):
                f.set(x, y, c4(cor))
        f.imagem().save(f'{pasta}/{nome}.png')
    # margem do rio (primeiro plano) com juncos, fixa
    mg = Tela(W, H)
    for x in range(W):
        topo = 116 + math.sin(x * 0.05) * 2
        for y in range(int(topo), 124):
            mg.set(x, y, c4((26, 40, 34) if y < 120 else (14, 20, 20)))
    for i in range(60):
        x = rng.randint(0, W)
        hh = rng.randint(4, 10)
        for k in range(hh):
            mg.set(x + (k // 4), 118 - k, c4((40, 70, 46) if k < hh - 1 else (120, 100, 60)))
    mg.imagem().save(f'{pasta}/margem.png')


if __name__ == '__main__':
    mae_podre()
    guardiao()
    bispo()
    chaos()
    objetos()
    cinematicas()
    titulo()
    print('ok')
