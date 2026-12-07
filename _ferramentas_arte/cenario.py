"""Cenário no mesmo estilo: grama, árvores, pedras, flores e arbustos."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, BRANCO, AMARELO, ROOT
from inimigos import massa, pintar, sombra

OUT = ROOT + '/mapa1/novo'

GRAMA = [(58, 118, 64), (48, 102, 58), (70, 134, 70), (40, 88, 52)]


def grama(tam=256, seed=7):
    rng = np.random.RandomState(seed)
    t = Tela(tam, tam)
    base = np.array(GRAMA[0], dtype=np.float32)
    # manchas suaves e tileáveis (soma de senos com período = tam)
    ys, xs = np.mgrid[0:tam, 0:tam].astype(np.float32)
    ruido = np.zeros((tam, tam), np.float32)
    for k in range(6):
        fx, fy = rng.randint(1, 4), rng.randint(1, 4)
        fase = rng.rand() * 6.28
        ruido += np.sin((xs * fx + ys * fy) / tam * 6.283 + fase) / (k + 1)
    ruido = (ruido - ruido.min()) / (ruido.max() - ruido.min())
    nivel = np.digitize(ruido, [0.33, 0.62])  # 3 tons em faixas (pixel art, sem degradê)
    cores = np.array([GRAMA[1], GRAMA[0], GRAMA[2]], np.uint8)
    t.px[:, :, :3] = cores[nivel]
    t.px[:, :, 3] = 255
    # tufinhos de grama "v" (com contorno escuro) espalhados
    for i in range(140):
        x, y = rng.randint(0, tam), rng.randint(0, tam)
        c_esc = (60, 118, 50, 255)
        c_cla = (140, 204, 96, 255)
        for dx, dy, c in [(0, 0, c_esc), (1, -1, c_cla), (2, 0, c_esc), (-1, -1, c_cla), (1, 0, c_esc)]:
            t.px[(y + dy) % tam, (x + dx) % tam] = c
    # pontinhos de flor
    for i in range(26):
        x, y = rng.randint(0, tam), rng.randint(0, tam)
        c = [(255, 255, 255, 255), (255, 230, 90, 255), (255, 150, 190, 255)][i % 3]
        t.px[y % tam, x % tam] = c
        t.px[(y + 1) % tam, x % tam] = (70, 130, 56, 255)
    return t


def arvore(fase, variante=0):
    W, H = 64, 96
    t = Tela(W, H)
    sombra(t, 34, 88, 22, 120)
    tronco = Tela(W, H)
    for y in range(52, 89):
        larg = 4 + (2 if y > 82 else 0) + (1 if y > 86 else 0)
        for x in range(-larg, larg + 1):
            c = (120, 76, 42, 255) if x < larg - 2 else (78, 46, 26, 255)
            if x < -larg + 2:
                c = (150, 100, 58, 255)
            tronco.set(32 + x, y, c)
    # raízes
    for dx in (-8, -7, 7, 8):
        tronco.set(32 + dx, 88, (78, 46, 26, 255))
    tronco.contornar(CONTORNO)
    t.colar(tronco)
    # copa: vários blobs, balançando
    balanco = [0, 1, 1, 0][fase] if variante % 2 == 0 else [0, 0, 1, 1][fase]
    verdes = [((62, 150, 62, 255), (32, 92, 44, 255), (110, 196, 84, 255)),
              ((84, 160, 56, 255), (44, 100, 40, 255), (140, 206, 80, 255))][variante % 2]
    blobs = [(32, 34, 24, 21), (18, 44, 13, 12), (46, 44, 13, 12), (32, 20, 16, 14), (24, 30, 12, 10), (42, 28, 12, 11)]
    m = np.zeros((H, W), bool)
    for (bx, by, rx, ry) in blobs:
        m |= massa(W, H, bx + balanco * (1 if by < 36 else 0.5), by, rx, ry)
    copa = pintar(m, *verdes)
    # folhinhas (textura) dentro da copa
    rng = np.random.RandomState(variante + 3)
    for i in range(40):
        x, y = rng.randint(8, 56), rng.randint(8, 60)
        if m[y, x] and copa.get(x, y)[:3] == verdes[0][:3]:
            copa.set(x, y, verdes[1])
            if m[y - 1, x + 1]:
                copa.set(x + 1, y - 1, verdes[2])
    # frutinhas vermelhas (lembram o orb!)
    if variante == 2:
        for (x, y) in [(22, 36), (40, 26), (34, 46), (46, 40)]:
            copa.circulo(x + balanco, y, 1.6, (230, 30, 30, 255))
            copa.set(x - 1 + balanco, y - 1, BRANCO)
    t.colar(copa)
    return t


def pedra(variante=0):
    W, H = 40, 32
    t = Tela(W, H)
    sombra(t, 22, 27, 15, 110)
    if variante == 0:
        m = massa(W, H, 20, 18, 14, 10)
        m &= ~(np.mgrid[0:H, 0:W][0] < 9)
    else:
        m = massa(W, H, 16, 19, 10, 8) | massa(W, H, 27, 22, 8, 6)
    p = pintar(m, (150, 146, 158, 255), (90, 86, 102, 255), (196, 194, 206, 255))
    # rachadura e musguinho
    p.set(14, 20, (90, 86, 102, 255)); p.set(15, 21, (90, 86, 102, 255)); p.set(15, 22, (90, 86, 102, 255))
    for x in range(10, 16):
        if m[13 if variante == 0 else 12, x]:
            p.set(x, 13 if variante == 0 else 12, (88, 160, 70, 255))
    t.colar(p)
    return t


def flor(fase, cor):
    W, H = 16, 20
    t = Tela(W, H)
    inc = [0, 1, 0, -1][fase]
    caule = Tela(W, H)
    for y in range(9, 19):
        caule.set(8 + (inc if y < 12 else 0), y, (60, 150, 56, 255))
    caule.set(7, 15, (90, 190, 70, 255)); caule.set(6, 14, (90, 190, 70, 255))
    caule.set(9, 16, (90, 190, 70, 255)); caule.set(10, 15, (90, 190, 70, 255))
    caule.contornar(CONTORNO)
    t.colar(caule)
    p = Tela(W, H)
    cx, cy = 8 + inc, 7
    for dx, dy in [(-2, 0), (2, 0), (0, -2), (0, 2), (-1, -1), (1, -1), (-1, 1), (1, 1), (-2, -1), (2, 1)]:
        p.set(cx + dx, cy + dy, cor)
    p.set(cx, cy, AMARELO)
    p.contornar(CONTORNO)
    p.set(cx - 2, cy - 1, BRANCO)
    t.colar(p)
    return t


def arbusto(fase):
    W, H = 40, 28
    t = Tela(W, H)
    sombra(t, 21, 24, 17, 100)
    b = [0, 1, 0, -1][fase] * 0.5
    m = massa(W, H, 14, 16, 10, 8) | massa(W, H, 26, 15, 11, 9) | massa(W, H, 20 + b, 10, 9, 7)
    a = pintar(m, (70, 150, 64, 255), (36, 96, 44, 255), (118, 192, 86, 255))
    for (x, y) in [(12, 14), (25, 11), (19, 18)]:
        a.set(x + b, y, (255, 255, 255, 255))
        a.set(x + 1 + b, y, (255, 220, 240, 255))
    t.colar(a)
    return t


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    grama().imagem().save(OUT + '/grama.png')
    for v in range(3):
        salvar_tira([arvore(f, v) for f in range(4)], OUT + f'/arvore{v}.png')
    for v in range(2):
        salvar_tira([pedra(v)], OUT + f'/pedra{v}.png')
    for i, c in enumerate([(255, 255, 255, 255), (255, 120, 170, 255), (120, 160, 255, 255), (255, 200, 40, 255)]):
        salvar_tira([flor(f, c) for f in range(4)], OUT + f'/flor{i}.png')
    salvar_tira([arbusto(f) for f in range(4)], OUT + '/arbusto.png')
    print('ok')
