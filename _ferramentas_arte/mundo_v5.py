"""Objetos v5 do mundo: bancadas de craft (forja, alquimia, bancada), barracas de comerciante,
tendas, caixotes, barris, toras, poço, lampião, cerca e cogumelos — para os vilarejos e acampamentos."""
import math, os
import numpy as np
from orb import Tela, salvar_tira, CONTORNO, ROOT
from humanos import poligono, sombrear, brilho
import construcoes as C

ARTE = ROOT + '/historia/arte/v5'
c4 = lambda c, a=255: (int(c[0]), int(c[1]), int(c[2]), a)
MAD = ((132, 90, 54), (92, 60, 36), (170, 122, 78))
PED = ((120, 116, 124), (78, 74, 84), (160, 158, 166))
FER = ((96, 96, 108), (60, 60, 70), (150, 150, 165))


def sombra(t, x, y, w):
    s = Tela(t.w, t.h)
    s.elipse(x, y, w, w * 0.22, (6, 4, 6, 110))
    t.colar(s)


def caixa(t, x0, y0, x1, y1, pal, tabuas=True):
    m = Tela(t.w, t.h)
    m.retangulo(x0, y0, x1, y1, c4(pal[0]))
    m.retangulo(x0, y0, x1, y0 + 1, c4(pal[2]))
    if tabuas:
        for y in range(y0 + 4, y1, 4):
            m.retangulo(x0, y, x1, y, c4(pal[1]))
    sombrear(m, 1, 0.7, 2)
    m.contornar(CONTORNO)
    t.colar(m)


def bigorna(f):
    W, H = 56, 48
    t = Tela(W, H)
    sombra(t, 28, 44, 24)
    # forja de pedra com fogo ao fundo
    caixa(t, 30, 14, 52, 42, PED, tabuas=False)
    m = Tela(W, H)
    m.retangulo(34, 22, 48, 32, c4((20, 10, 8)))
    m.contornar(CONTORNO)
    t.colar(m)
    brilho(t, 41, 28, 7 + (f % 2), (255, 120, 40), 90)
    C.chama(t, 41, 31, f, 1.1)
    # bigorna
    m = Tela(W, H)
    poligono(m, [(4, 26), (26, 26), (22, 31), (8, 31)], c4(FER[0]))
    m.retangulo(11, 31, 19, 38, c4(FER[1]))
    m.retangulo(7, 38, 23, 42, c4(FER[1]))
    m.retangulo(2, 26, 6, 27, c4(FER[0]))
    m.retangulo(6, 25, 25, 25, c4(FER[2]))
    m.contornar(CONTORNO)
    t.colar(m)
    # martelo apoiado e brasa na bigorna
    t.linha(16, 24, 24, 16, c4(MAD[1]))
    t.retangulo(22, 13, 27, 16, c4(FER[1]))
    if f % 2 == 0:
        t.set(12, 24, c4((255, 200, 80)))
    return t


def alquimia(f):
    W, H = 56, 44
    t = Tela(W, H)
    sombra(t, 28, 41, 24)
    caixa(t, 4, 22, 52, 26, MAD)
    for x in (7, 48):
        caixa(t, x, 26, x + 2, 40, MAD, tabuas=False)
    # frascos borbulhando
    for i, (x, cor, h) in enumerate([(12, (200, 40, 60), 9), (22, (90, 200, 90), 12), (32, (90, 140, 255), 8), (42, (200, 120, 255), 10)]):
        m = Tela(W, H)
        m.retangulo(x - 1, 22 - h - 3, x + 1, 22 - h, c4((190, 200, 210), 200))
        m.elipse(x, 22 - h * 0.45, 3.5, h * 0.45, c4(cor, 220))
        m.contornar(CONTORNO)
        t.colar(m)
        if (f + i) % 2 == 0:
            t.set(x + (f % 3) - 1, 22 - h - 5 - (f % 3), c4((230, 240, 255), 200))
        brilho(t, x, 22 - h * 0.4, 3, cor, 50)
    # caldeirãozinho com vela
    t.retangulo(2, 14, 4, 21, c4((230, 220, 200)))
    t.set(3, 13, c4((255, 200, 80)))
    brilho(t, 3, 12, 3, (255, 190, 80), 80)
    return t


def bancada(f):
    W, H = 56, 44
    t = Tela(W, H)
    sombra(t, 28, 41, 24)
    caixa(t, 3, 20, 53, 25, MAD)
    for x in (6, 47):
        caixa(t, x, 25, x + 3, 40, MAD, tabuas=False)
    # ferramentas: serra, martelo, tábuas, couro
    t.linha(10, 19, 22, 15, c4(FER[2]))
    for k in range(6):
        t.set(11 + k * 2, 19 - k * 0.6 + 1, c4(FER[1]))
    t.retangulo(28, 14, 40, 19, c4((150, 104, 60)))
    t.retangulo(28, 14, 40, 14, c4(MAD[2]))
    t.elipse(46, 17, 5, 2.5, c4((140, 90, 60)))
    t.linha(42, 12, 50, 18, c4(MAD[1]))
    return t


def barraca(variante):
    W, H = 88, 76
    t = Tela(W, H)
    sombra(t, 44, 72, 38)
    cores = [((170, 40, 40), (230, 210, 180)), ((50, 90, 140), (220, 200, 140)), ((80, 50, 110), (210, 180, 90))][variante]
    # balcão com mercadorias
    caixa(t, 8, 44, 80, 68, MAD)
    for i in range(7):
        x = 14 + i * 9
        cor = [(200, 40, 50), (90, 200, 90), (230, 200, 90), (150, 150, 160), (120, 80, 200), (200, 120, 60), (230, 230, 230)][i]
        m = Tela(W, H)
        m.circulo(x, 41, 3.2, c4(cor))
        m.contornar(CONTORNO)
        t.colar(m)
    # postes e toldo listrado
    for x in (8, 78):
        caixa(t, x, 16, x + 2, 44, MAD, tabuas=False)
    m = Tela(W, H)
    for x in range(2, 86):
        listra = cores[0] if (x // 8) % 2 == 0 else cores[1]
        for y in range(8, 20):
            m.set(x, y + abs(x - 44) * 0.06, c4(listra))
        if x % 8 < 5:
            m.set(x, 20 + abs(x - 44) * 0.06, c4(listra))
            m.set(x, 21 + abs(x - 44) * 0.06, c4(listra))
    sombrear(m, 1, 0.8, 3)
    m.contornar(CONTORNO)
    t.colar(m)
    # lampião pendurado
    t.linha(70, 21, 70, 27, c4((60, 60, 60)))
    t.retangulo(68, 27, 72, 32, c4((230, 180, 80)))
    brilho(t, 70, 29, 6, (255, 190, 90), 90)
    return t


def tenda(variante):
    W, H = 72, 60
    t = Tela(W, H)
    sombra(t, 36, 56, 30)
    cor = [(140, 120, 84), (100, 90, 70)][variante]
    m = Tela(W, H)
    poligono(m, [(36, 8), (66, 54), (6, 54)], c4(cor))
    poligono(m, [(36, 20), (46, 54), (26, 54)], c4((24, 16, 12)))
    for y in range(12, 54, 6):
        for x in range(int(36 - (y - 8) * 0.62), int(36 + (y - 8) * 0.62)):
            if (x + y) % 9 == 0:
                m.set(x, y, c4(tuple(int(v * 0.75) for v in cor)))
    sombrear(m, 1, 0.7, 6)
    m.contornar(CONTORNO)
    t.colar(m)
    t.linha(36, 8, 36, 2, c4(MAD[1]))
    t.set(36, 1, c4((200, 40, 40)))
    return t


def caixotes():
    t = Tela(40, 36)
    sombra(t, 20, 33, 17)
    caixa(t, 3, 14, 21, 32, MAD)
    caixa(t, 19, 18, 37, 32, MAD)
    caixa(t, 9, 2, 27, 15, MAD)
    for (x0, y0) in [(3, 14), (19, 18), (9, 2)]:
        t.linha(x0 + 1, y0 + 1, x0 + 17, y0 + 13, c4(MAD[1]))
    return t


def barril():
    t = Tela(24, 32)
    sombra(t, 12, 29, 10)
    m = Tela(24, 32)
    m.elipse(12, 17, 9, 12, c4(MAD[0]))
    for y in (9, 25):
        m.retangulo(3, y, 21, y + 1, c4(FER[0]))
    m.elipse(12, 6, 8, 2.5, c4(MAD[2]))
    sombrear(m, 1, 0.7, 3)
    m.contornar(CONTORNO)
    t.colar(m)
    return t


def toras():
    t = Tela(56, 36)
    sombra(t, 28, 33, 24)
    for (x, y) in [(6, 28), (22, 28), (38, 28), (14, 18), (30, 18), (22, 8)]:
        m = Tela(56, 36)
        m.retangulo(x - 4, y - 5, x + 12, y + 5, c4(MAD[0]))
        m.elipse(x - 4, y, 5, 5, c4((200, 160, 110)))
        m.anel(x - 4, y, 3.5, 1, c4((150, 110, 70)))
        m.contornar(CONTORNO)
        t.colar(m)
    return t


def poco():
    t = Tela(48, 52)
    sombra(t, 24, 48, 20)
    m = Tela(48, 52)
    m.elipse(24, 36, 18, 10, c4(PED[0]))
    m.elipse(24, 33, 14, 6, c4((10, 14, 24)))
    for a in range(0, 360, 30):
        m.set(24 + math.cos(math.radians(a)) * 16, 36 + math.sin(math.radians(a)) * 8, c4(PED[1]))
    m.contornar(CONTORNO)
    t.colar(m)
    for x in (8, 39):
        caixa(t, x, 8, x + 2, 34, MAD, tabuas=False)
    m = Tela(48, 52)
    poligono(m, [(4, 10), (44, 10), (38, 2), (10, 2)], c4((120, 50, 40)))
    m.contornar(CONTORNO)
    t.colar(m)
    t.linha(24, 10, 24, 26, c4((180, 160, 120)))
    t.retangulo(21, 26, 27, 30, c4(MAD[1]))
    return t


def lampiao(f):
    t = Tela(16, 52)
    sombra(t, 8, 49, 5)
    caixa(t, 7, 12, 9, 48, FER, tabuas=False)
    t.linha(9, 12, 13, 12, c4(FER[1]))
    t.retangulo(11, 12, 15, 18, c4((240, 190, 90) if f % 2 else (255, 210, 120)))
    brilho(t, 13, 15, 6 + f % 2, (255, 190, 90), 100)
    return t


def cerca():
    t = Tela(56, 28)
    for x in range(3, 56, 11):
        caixa(t, x, 6, x + 3, 26, MAD, tabuas=False)
    for y in (11, 19):
        caixa(t, 1, y, 54, y + 2, MAD, tabuas=False)
    return t


def cogumelos():
    t = Tela(20, 16)
    for (x, y, r, cor) in [(6, 10, 4, (180, 40, 50)), (13, 12, 3, (200, 140, 60)), (16, 8, 2.5, (150, 80, 200))]:
        m = Tela(20, 16)
        m.retangulo(x - 1, y, x + 1, y + 4, c4((230, 220, 200)))
        m.elipse(x, y, r, r * 0.7, c4(cor))
        m.set(x - 1, y - 1, c4((255, 240, 240)))
        m.contornar(CONTORNO)
        t.colar(m)
    return t


def placa():
    t = Tela(32, 40)
    sombra(t, 16, 37, 8)
    caixa(t, 15, 12, 17, 36, MAD, tabuas=False)
    caixa(t, 3, 6, 29, 16, MAD)
    for x in range(7, 26, 3):
        t.set(x, 11, c4((60, 40, 26)))
    return t


def estrada():
    """Faixa de terra batida tileável na horizontal (64x48), com pedrinhas e marcas de roda."""
    W, H = 64, 48
    t = Tela(W, H)
    rng = np.random.RandomState(5)
    for y in range(H):
        borda = min(y, H - 1 - y)
        for x in range(W):
            if borda < 3 and (x * 7 + y * 3) % 5 < borda + 1:
                continue
            k = 0.9 + rng.rand() * 0.15
            base = (104, 84, 62) if borda > 4 else (84, 70, 54)
            t.set(x, y, c4(tuple(int(v * k) for v in base), 255 if borda > 2 else 200))
    for y in (16, 31):
        for x in range(W):
            t.set(x, y, c4((76, 60, 44)))
    for i in range(14):
        x, y = rng.randint(0, W), rng.randint(5, H - 5)
        t.set(x, y, c4((140, 130, 120)))
        t.set(x + 1, y, c4((110, 100, 92)))
    return t


def gerar():
    os.makedirs(ARTE, exist_ok=True)
    salvar_tira([bigorna(f) for f in range(6)], f'{ARTE}/bigorna.png')
    salvar_tira([alquimia(f) for f in range(6)], f'{ARTE}/alquimia.png')
    salvar_tira([bancada(0)], f'{ARTE}/bancada.png')
    salvar_tira([barraca(i) for i in range(3)], f'{ARTE}/barraca.png')
    salvar_tira([tenda(i) for i in range(2)], f'{ARTE}/tenda.png')
    salvar_tira([caixotes()], f'{ARTE}/caixotes.png')
    salvar_tira([barril()], f'{ARTE}/barril.png')
    salvar_tira([toras()], f'{ARTE}/toras.png')
    salvar_tira([poco()], f'{ARTE}/poco.png')
    salvar_tira([lampiao(f) for f in range(2)], f'{ARTE}/lampiao.png')
    salvar_tira([cerca()], f'{ARTE}/cerca.png')
    salvar_tira([cogumelos()], f'{ARTE}/cogumelos.png')
    salvar_tira([placa()], f'{ARTE}/placa.png')
    estrada().imagem().save(f'{ARTE}/estrada.png')


if __name__ == '__main__':
    gerar()
    print('ok')
