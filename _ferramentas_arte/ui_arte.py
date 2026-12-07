"""Arte da interface: painel de vida (HUD), retratos, ícones de habilidades/loja/status e o cenário da tela inicial."""
import math, os
import numpy as np
from PIL import Image
from orb import Tela, salvar_tira, CONTORNO, PRETO, BRANCO, AMARELO, ROOT, corpo, olhos, chapeu, espada, cajado, R
from inimigos import massa, pintar
import construcoes as C

OUT = ROOT + '/UI/arte'

MAD = ((92, 58, 36), (58, 34, 22), (130, 86, 52))      # madeira escura
OURO = ((232, 190, 92), (160, 116, 40), (255, 236, 160))
FUNDO = (26, 18, 16)


def c4(c, a=255):
    return (c[0], c[1], c[2], a)


def moldura(t, x0, y0, x1, y1, ouro=True):
    """Moldura de madeira com filete dourado."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            borda = min(x - x0, x1 - x, y - y0, y1 - y)
            if borda == 0:
                c = CONTORNO
            elif borda == 1:
                c = c4(OURO[2] if (y == y0 + 1 or x == x0 + 1) else OURO[1]) if ouro else c4(MAD[2])
            elif borda == 2:
                c = c4(MAD[0])
            elif borda == 3:
                c = c4(MAD[1])
            else:
                continue
            t.set(x, y, c)


def slot(t, x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            borda = min(x - x0, x1 - x, y - y0, y1 - y)
            t.set(x, y, CONTORNO if borda == 0 else c4((40, 26, 24) if y > y0 + 1 else (20, 12, 12)))


def hud():
    os.makedirs(OUT, exist_ok=True)
    W, H = 138, 42
    t = Tela(W, H)
    # placa principal
    for y in range(4, 38):
        for x in range(18, 134):
            t.set(x, y, c4(FUNDO))
    moldura(t, 18, 4, 134, 38)
    # rebites dourados
    for (x, y) in ((22, 8), (130, 8), (22, 34), (130, 34)):
        t.set(x, y, c4(OURO[2]))
    # soquete circular do retrato
    s = Tela(W, H)
    s.circulo(20.5, 21, 19.5, CONTORNO)
    s.circulo(20.5, 21, 18.5, c4(OURO[1]))
    s.circulo(20.5, 21, 17.5, c4(OURO[0]))
    s.circulo(20.5, 21, 16, c4(MAD[1]))
    s.circulo(20.5, 21, 15, c4((44, 30, 26)))
    # brilho no aro
    for a in range(200, 260, 6):
        r = math.radians(a)
        s.set(20.5 + math.cos(r) * 18, 21 + math.sin(r) * 18, c4(OURO[2]))
    t.colar(s)
    # trilhos das barras
    slot(t, 40, 9, 129, 21)   # vida: interno 88x11 (41..128, 10..20)
    slot(t, 40, 25, 129, 31)  # xp: interno 88x5
    # pequenas pontas decorativas
    for (x, y) in ((133, 21), (134, 21), (133, 20), (133, 22)):
        t.set(x, y, c4(OURO[1]))
    t.imagem().save(OUT + '/hud_painel.png')

    # preenchimento da vida (88x11)
    v = Tela(88, 11)
    for y in range(11):
        for x in range(88):
            c = (206, 28, 40)
            if y == 0:
                c = (255, 120, 110)
            elif y == 1:
                c = (240, 70, 70)
            elif y >= 8:
                c = (140, 14, 30)
            if (x + y) % 11 == 0 and 2 <= y <= 4:
                c = (255, 150, 140)
            v.set(x, y, c4(c))
    v.imagem().save(OUT + '/hud_vida.png')
    r = Tela(88, 11)
    for y in range(11):
        for x in range(88):
            r.set(x, y, c4((255, 232, 196) if y < 2 else (236, 200, 150)))
    r.imagem().save(OUT + '/hud_vida_rastro.png')
    x_ = Tela(88, 5)
    for y in range(5):
        for x in range(88):
            c = (120, 200, 255) if y == 0 else ((70, 150, 240) if y < 3 else (40, 90, 190))
            x_.set(x, y, c4(c))
    x_.imagem().save(OUT + '/hud_xp.png')
    # barra do especial (60x5)
    e = Tela(60, 5)
    for y in range(5):
        for x in range(60):
            e.set(x, y, c4((255, 226, 130) if y == 0 else ((236, 180, 60) if y < 3 else (170, 116, 30))))
    e.imagem().save(OUT + '/hud_especial.png')

    # retratos (30x30)
    for classe in ('cavaleiro', 'mago'):
        q = Tela()
        if classe == 'mago':
            q.colar(corpo(50, 64, 19, 19))
            olhos(q, 50, 64, 19, 19)
            chapeu(q, 50, 64 - 19 - 1)
            caixa = (20, 18, 80, 78)
        else:
            q.colar(corpo(50, 62, 22, 22))
            olhos(q, 50, 62, 22, 22)
            caixa = (20, 34, 80, 94)
        img = q.imagem().crop(caixa).resize((30, 30), Image.NEAREST)
        # recorta em círculo
        arr = np.array(img)
        ys, xs = np.mgrid[0:30, 0:30]
        arr[((xs + 0.5 - 15) ** 2 + (ys + 0.5 - 15) ** 2) > 14.6 ** 2] = 0
        Image.fromarray(arr).save(OUT + f'/retrato_{classe}.png')

    # placa de ouro/onda (decorativa)
    p = Tela(84, 22)
    for y in range(2, 20):
        for x in range(2, 82):
            p.set(x, y, c4(FUNDO))
    moldura(p, 2, 2, 81, 19)
    for k in range(4):  # pontas de fita
        for y in range(5 + k, 17 - k):
            p.set(k, y, c4((150, 30, 30)))
            p.set(83 - k, y, c4((150, 30, 30)))
    p.imagem().save(OUT + '/placa.png')


# ---------------------------------------------------------------- ícones 16x16
def _fundo_icone(cor):
    t = Tela(18, 18)
    for y in range(18):
        for x in range(18):
            borda = min(x, 17 - x, y, 17 - y)
            if borda == 0:
                t.set(x, y, CONTORNO)
            elif borda == 1:
                t.set(x, y, c4(OURO[1]))
            else:
                k = 0.75 + 0.25 * (1 - y / 17)
                t.set(x, y, c4((int(cor[0] * k), int(cor[1] * k), int(cor[2] * k))))
    return t


def simbolo(nome, cor=(255, 255, 255)):
    s = Tela(18, 18)
    W = c4(cor)
    if nome == 'espada':
        for k in range(9):
            s.set(4 + k, 13 - k, c4((235, 240, 255)))
            s.set(5 + k, 13 - k, c4((170, 180, 210)))
        for k in range(-2, 3):
            s.set(6 + k, 11 + k, c4(OURO[0]))
        s.set(3, 14, c4(MAD[2])); s.set(4, 14, c4(MAD[2]))
    elif nome == 'escudo':
        for y in range(4, 15):
            w = 5 if y < 10 else 5 - (y - 9)
            for x in range(9 - w, 9 + w):
                s.set(x, y, c4((120, 140, 170) if x < 9 else (80, 96, 130)))
        for y in range(5, 13):
            s.set(8, y, c4(OURO[0]))
        for x in range(5, 12):
            s.set(x, 8, c4(OURO[0]))
    elif nome == 'coracao':
        for y, linha in enumerate(['.xx..xx.', 'xxxxxxxx', 'xxxxxxxx', 'xxxxxxxx', '.xxxxxx.', '..xxxx..', '...xx...']):
            for x, ch in enumerate(linha):
                if ch == 'x':
                    s.set(5 + x, 5 + y, c4((230, 40, 60)))
        s.set(6, 6, c4(BRANCO))
    elif nome == 'bota':
        for y in range(4, 12):
            for x in range(6, 10):
                s.set(x, y, c4(MAD[2]))
        for y in range(11, 14):
            for x in range(6, 13):
                s.set(x, y, c4(MAD[0]))
        for x in range(4, 8):
            s.set(x, 6, c4((230, 230, 255))); s.set(x - 1, 9, c4((230, 230, 255)))
    elif nome == 'chama':
        C.chama(s, 9, 14, 1, 1.4)
    elif nome == 'gelo':
        for k in range(-5, 6):
            s.set(9 + k, 9, c4((200, 240, 255))); s.set(9, 9 + k, c4((200, 240, 255)))
            if abs(k) < 4:
                s.set(9 + k, 9 + k, c4((150, 210, 255))); s.set(9 + k, 9 - k, c4((150, 210, 255)))
    elif nome == 'raio':
        pts = [(11, 3), (10, 4), (9, 5), (8, 6), (7, 7), (8, 8), (9, 8), (10, 8), (9, 9), (8, 10), (7, 11), (6, 12), (5, 13)]
        for x, y in pts:
            s.set(x, y, c4((255, 240, 120))); s.set(x + 1, y, c4((255, 200, 40)))
    elif nome == 'relogio':
        s.anel(9, 9, 6, 1.5, c4((230, 230, 240)))
        s.circulo(9, 9, 4.5, c4((60, 70, 110)))
        for k in range(4):
            s.set(9, 9 - k, c4(BRANCO))
        for k in range(3):
            s.set(9 + k, 9, c4(BRANCO))
    elif nome == 'redemoinho':
        for k in range(40):
            a = k * 0.33
            r = 1 + k * 0.15
            s.set(9 + math.cos(a) * r, 9 + math.sin(a) * r, c4((230, 240, 255)))
    elif nome == 'gota':
        for y in range(4, 14):
            w = 0 if y < 7 else min(3, (y - 6))
            if y > 11:
                w = 13 - y + 1
            for x in range(9 - w, 10 + w):
                s.set(x, y, c4((210, 20, 40)))
        s.set(8, 10, c4((255, 150, 150)))
    elif nome == 'caveira':
        s.circulo(9, 8, 4.5, c4((235, 230, 245)))
        for x in range(6, 13):
            s.set(x, 12, c4((235, 230, 245)))
        s.set(7, 8, c4((60, 20, 80))); s.set(8, 8, c4((60, 20, 80)))
        s.set(10, 8, c4((60, 20, 80))); s.set(11, 8, c4((60, 20, 80)))
        s.set(7, 13, c4((235, 230, 245))); s.set(9, 13, c4((235, 230, 245))); s.set(11, 13, c4((235, 230, 245)))
    elif nome == 'caracol':
        s.anel(10, 8, 4.5, 2, c4((120, 220, 100)))
        s.circulo(10, 8, 1.5, c4((120, 220, 100)))
        for x in range(4, 14):
            s.set(x, 13, c4((90, 180, 80)))
        s.set(4, 11, c4((90, 180, 80))); s.set(4, 12, c4((90, 180, 80)))
    elif nome == 'estrela':
        for k in range(5):
            a = math.radians(-90 + k * 72)
            s.linha(9, 9, 9 + math.cos(a) * 6, 9 + math.sin(a) * 6, c4((255, 230, 90)), largura=2)
    elif nome == 'vampiro':
        for y in range(4, 14):
            w = 0 if y < 7 else min(3, (y - 6))
            if y > 11:
                w = 13 - y + 1
            for x in range(9 - w, 10 + w):
                s.set(x, y, c4((150, 20, 60)))
        s.set(7, 9, BRANCO); s.set(11, 9, BRANCO); s.set(7, 10, BRANCO); s.set(11, 10, BRANCO)
    elif nome == 'mira':
        s.anel(9, 9, 6, 1.2, W)
        s.anel(9, 9, 3, 1, W)
        s.set(9, 9, c4((255, 60, 60)))
    elif nome == 'pocao':
        for y in range(8, 15):
            for x in range(5, 13):
                if (x - 8.5) ** 2 + (y - 11) ** 2 < 14:
                    s.set(x, y, c4((220, 40, 60) if y > 9 else (255, 120, 140)))
        for y in range(4, 8):
            s.set(8, y, c4((200, 220, 230))); s.set(9, y, c4((200, 220, 230)))
        s.set(8, 3, c4(MAD[2])); s.set(9, 3, c4(MAD[2]))
    elif nome == 'amuleto':
        for k in range(8):
            a = math.radians(200 + k * 18)
            s.set(9 + math.cos(a) * 6, 6 + math.sin(a) * 4, c4(OURO[0]))
        s.circulo(9, 11, 3.5, c4(OURO[1]))
        s.circulo(9, 11, 2.3, c4((60, 200, 120)))
        s.set(8, 10, BRANCO)
    elif nome == 'dash':
        for k in range(3):
            for x in range(3 + k * 2, 9 + k * 2):
                s.set(x, 6 + k * 3, c4((200, 230, 255, 120 + k * 60)))
        s.circulo(13, 10, 3, c4((255, 40, 40)))
    elif nome == 'teleporte':
        s.anel(9, 9, 6, 1.5, c4((190, 120, 255)))
        s.circulo(9, 9, 2.5, c4((230, 200, 255)))
    elif nome == 'mais':
        for k in range(-4, 5):
            s.set(9 + k, 9, W); s.set(9 + k, 10, W); s.set(9, 9 + k, W); s.set(10, 9 + k, W)
    elif nome == 'duplo':
        for (x, y) in ((6, 7), (11, 11)):
            s.circulo(x, y, 3, c4((255, 120, 30)))
            s.circulo(x - 0.5, y - 0.5, 1.5, c4((255, 230, 120)))
    elif nome == 'machado':
        s.linha(5, 14, 12, 5, c4(MAD[2]), largura=1.5)
        s.circulo(12, 6, 3.5, c4((200, 205, 220)))
        s.set(13, 5, BRANCO)
    s.contornar(CONTORNO)
    return s


def icone(nome, cor_fundo, cor=(255, 255, 255)):
    t = _fundo_icone(cor_fundo)
    t.colar(simbolo(nome, cor))
    return t


ICONES = {
    # habilidades do cavaleiro
    'lamina1': ('espada', (120, 40, 40)), 'lamina2': ('espada', (150, 40, 40)), 'critico': ('mira', (150, 60, 30)),
    'execucao': ('caveira', (90, 30, 50)), 'pele_ferro': ('escudo', (60, 70, 90)), 'vigor': ('coracao', (90, 40, 50)),
    'regeneracao': ('mais', (40, 100, 60)), 'segundo_folego': ('estrela', (110, 90, 30)),
    'giro_amplo': ('redemoinho', (60, 80, 120)), 'recarga': ('relogio', (60, 60, 100)),
    'investida': ('dash', (70, 70, 110)), 'sede_sangue': ('vampiro', (100, 30, 40)),
    # habilidades do mago
    'chama1': ('chama', (120, 50, 20)), 'chama2': ('chama', (150, 60, 20)), 'explosao': ('estrela', (140, 70, 20)),
    'bola_dupla': ('duplo', (120, 50, 30)), 'nova_ampla': ('gelo', (40, 80, 130)), 'congelamento': ('gelo', (30, 60, 110)),
    'armadura_gelo': ('escudo', (40, 90, 130)), 'mente': ('coracao', (70, 50, 110)), 'passo_arcano': ('teleporte', (60, 40, 100)),
    'canalizacao': ('raio', (80, 60, 120)),
    # loja
    'pocao': ('pocao', (70, 40, 50)), 'amuleto': ('amuleto', (50, 80, 60)), 'botas': ('bota', (70, 60, 40)),
    'machado': ('machado', (80, 60, 50)),
    # status
    'st_lento': ('caracol', (40, 80, 40)), 'st_sangramento': ('gota', (90, 20, 30)), 'st_maldicao': ('caveira', (70, 30, 100)),
    'st_atordoado': ('estrela', (90, 80, 30)),
}


def icones():
    pasta = OUT + '/icones'
    os.makedirs(pasta, exist_ok=True)
    for nome, (simb, fundo) in ICONES.items():
        icone(simb, fundo).imagem().save(f'{pasta}/{nome}.png')


# ---------------------------------------------------------------- armas da loja (ícones grandes 24x24)
ESPADAS = [  # (nome, lâmina, fita, guarda)
    ('espada0', (255, 255, 255, 255), (103, 8, 176, 255), (236, 255, 0, 255)),
    ('espada1', (220, 228, 240, 255), (40, 90, 200, 255), (200, 200, 210, 255)),
    ('espada2', (200, 240, 255, 255), (30, 170, 200, 255), (236, 196, 70, 255)),
    ('espada3', (255, 230, 200, 255), (220, 60, 20, 255), (255, 200, 40, 255)),
]
CAJADOS = [  # (nome, cristal, cristal escuro)
    ('cajado0', (70, 120, 255, 255), (40, 60, 190, 255)),
    ('cajado1', (120, 230, 255, 255), (40, 150, 210, 255)),
    ('cajado2', (255, 140, 40, 255), (200, 60, 20, 255)),
    ('cajado3', (210, 120, 255, 255), (120, 40, 200, 255)),
]


def armas_icones():
    pasta = OUT + '/icones'
    for i, (nome, lam, fita, guarda) in enumerate(ESPADAS):
        t = _fundo_icone((60 + i * 20, 40, 40))
        q = Tela()
        espada(q, 40, 62, -45, comp=16, lamina=lam, roxo=fita, guarda=guarda)
        img = q.imagem().crop((34, 40, 64, 70)).resize((15, 15), Image.NEAREST)
        tt = t.imagem()
        tt.alpha_composite(img, (2, 1))
        tt.save(f'{pasta}/{nome}.png')
    for i, (nome, cr, cr2) in enumerate(CAJADOS):
        t = _fundo_icone((40, 40 + i * 15, 80))
        q = Tela()
        cajado(q, 40, 66, -60, comp=18, cristal=(cr, cr2))
        img = q.imagem().crop((34, 36, 66, 68)).resize((16, 16), Image.NEAREST)
        tt = t.imagem()
        tt.alpha_composite(img, (1, 1))
        tt.save(f'{pasta}/{nome}.png')


# ---------------------------------------------------------------- tela inicial (320x180, em camadas)
def tela_inicial():
    pasta = OUT + '/titulo'
    os.makedirs(pasta, exist_ok=True)
    W, H = 320, 180
    # céu de entardecer em faixas (sem degradê suave, estilo pixel art)
    ceu = Tela(W, H)
    faixas = [(24, 18, 44), (40, 24, 62), (66, 34, 78), (104, 46, 84), (150, 62, 80), (196, 92, 74), (232, 140, 80), (248, 186, 110)]
    for y in range(H):
        k = min(len(faixas) - 1, int((y / 130) ** 1.25 * len(faixas)))
        # pontilhado nas transições
        k2 = min(len(faixas) - 1, int(((y + 3) / 130) ** 1.25 * len(faixas)))
        for x in range(W):
            kk = k2 if (k2 != k and (x + y) % 2 == 0) else k
            ceu.set(x, y, c4(faixas[kk]))
    rng = np.random.RandomState(4)
    for i in range(70):
        x, y = rng.randint(0, W), rng.randint(0, 60)
        ceu.set(x, y, c4((255, 240, 220) if i % 5 else (200, 220, 255)))
    # lua
    lua = Tela(W, H)
    lua.circulo(70, 30, 13, c4((255, 236, 200)))
    lua.circulo(66, 26, 4, c4((240, 214, 180)))
    lua.circulo(76, 36, 3, c4((240, 214, 180)))
    ceu.colar(lua)
    ceu.imagem().save(pasta + '/ceu.png')

    # montanhas distantes
    mont = Tela(W, H)
    for x in range(W):
        h1 = 92 + math.sin(x * 0.021) * 14 + math.sin(x * 0.057 + 1) * 6
        h2 = 108 + math.sin(x * 0.031 + 2) * 10 + math.sin(x * 0.09) * 4
        for y in range(int(h1), H):
            mont.set(x, y, c4((92, 50, 86) if y > h1 + 1 else (130, 72, 104)))
        for y in range(int(h2), H):
            mont.set(x, y, c4((62, 36, 66)))
    mont.imagem().save(pasta + '/montanhas.png')

    # floresta (silhuetas de pinheiros)
    flo = Tela(W, H)
    rng = np.random.RandomState(9)
    for i in range(60):
        x = rng.randint(-10, W + 10)
        base = 132 + rng.randint(-3, 6)
        alt = rng.randint(14, 28)
        for k in range(alt):
            w = (alt - k) * 0.32 + (1 if k % 4 == 0 else 0)
            for xx in range(int(-w), int(w) + 1):
                flo.set(x + xx, base - k, c4((34, 30, 46) if xx < w * 0.3 else (28, 24, 38)))
    for x in range(W):
        for y in range(134, H):
            flo.set(x, y, c4((28, 24, 38)))
    flo.imagem().save(pasta + '/floresta.png')

    # colina da frente com o castelo
    col = Tela(W, H)
    for x in range(W):
        topo = 146 + math.sin(x * 0.018 + 0.5) * 6 - math.exp(-((x - 230) / 70) ** 2) * 14
        for y in range(int(topo), H):
            d = y - topo
            c = (78, 128, 62) if d < 2 else ((58, 102, 52) if d < 14 else (46, 82, 44))
            if (x * 7 + y * 3) % 23 == 0 and d > 3:
                c = (94, 150, 72)
            col.set(x, y, c4(c))
    col.imagem().save(pasta + '/colina.png')
    # castelo animado separado (para a bandeira/tochas mexerem), já recortado
    salvar_tira([C.castelo(f) for f in range(8)], pasta + '/castelo_anim.png')


if __name__ == '__main__':
    hud()
    icones()
    armas_icones()
    tela_inicial()
    print('ok')
