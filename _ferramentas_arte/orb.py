"""Gerador de pixel art do Orb Knight, no mesmo estilo do IDLE desenhado à mão.

Tudo é desenhado em quadros de 100x100 (mesmo tamanho dos PNGs do IDLE),
com o orb centrado em (48, 48) e o chão na linha 63/64.
"""
import math
import numpy as np
from PIL import Image

import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '..'))
IDLE = ROOT + '/personagem/sprites/cavaleiro/IDLE/%d.png'

# ---------------------------------------------------------------- paleta
CONTORNO = (14, 4, 10, 255)
PRETO = (0, 0, 0, 255)
BRANCO = (255, 255, 255, 255)
CINZA = (195, 195, 195, 255)
CINZA_ESC = (120, 120, 132, 255)
VERMELHO = (218, 24, 40, 255)
VERMELHO_MEIO = (168, 16, 36, 255)
VERMELHO_ESC = (98, 10, 30, 255)
VERMELHO_CLARO = (255, 96, 80, 255)
ROXO = (103, 8, 176, 255)
ROXO_ESC = (64, 20, 97, 255)
AMARELO = (226, 178, 64, 255)
AMARELO_ESC = (176, 150, 0, 255)
AZUL = (30, 117, 169, 255)
AZUL2 = (29, 112, 162, 255)
SOMBRA1 = (19, 14, 14, 255)
SOMBRA2 = (65, 57, 57, 255)
MARROM = (122, 72, 36, 255)
MARROM_ESC = (74, 40, 20, 255)

CX, CY, R = 48.0, 48.0, 15.6
CHAO = 63


def cor(c, a=None):
    c = tuple(c)
    if a is not None:
        return c[:3] + (a,)
    return c


class Tela:
    """Camada RGBA simples com utilitários de pixel art."""

    def __init__(self, w=100, h=100):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), dtype=np.uint8)

    def set(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y, x] = c

    def setf(self, x, y, c):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y, x] = c

    def get(self, x, y):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            return tuple(self.px[y, x])
        return (0, 0, 0, 0)

    def mask(self):
        return self.px[:, :, 3] > 0

    def contornar(self, c=CONTORNO, diagonal=False):
        """Adiciona contorno de 1px por fora do que já foi desenhado."""
        m = self.mask()
        viz = np.zeros_like(m)
        viz[1:, :] |= m[:-1, :]
        viz[:-1, :] |= m[1:, :]
        viz[:, 1:] |= m[:, :-1]
        viz[:, :-1] |= m[:, 1:]
        if diagonal:
            viz[1:, 1:] |= m[:-1, :-1]
            viz[:-1, :-1] |= m[1:, 1:]
            viz[1:, :-1] |= m[:-1, 1:]
            viz[:-1, 1:] |= m[1:, :-1]
        borda = viz & ~m
        self.px[borda] = c
        return self

    def colar(self, outra, dx=0, dy=0):
        """alpha composite simples (pixel art: alpha 0 ou cheio, com suporte a semi)."""
        src = outra.px
        h, w = src.shape[:2]
        for_y0, for_x0 = max(0, dy), max(0, dx)
        y1, x1 = min(self.h, dy + h), min(self.w, dx + w)
        if y1 <= for_y0 or x1 <= for_x0:
            return self
        s = src[for_y0 - dy:y1 - dy, for_x0 - dx:x1 - dx].astype(np.float32)
        d = self.px[for_y0:y1, for_x0:x1].astype(np.float32)
        a = s[:, :, 3:4] / 255.0
        out_a = a + d[:, :, 3:4] / 255.0 * (1 - a)
        rgb = (s[:, :, :3] * a + d[:, :, :3] * (d[:, :, 3:4] / 255.0) * (1 - a))
        rgb = np.where(out_a > 0, rgb / np.maximum(out_a, 1e-6), 0)
        res = np.concatenate([rgb, out_a * 255.0], axis=2)
        self.px[for_y0:y1, for_x0:x1] = np.clip(np.round(res), 0, 255).astype(np.uint8)
        return self

    def flip_h(self):
        t = Tela(self.w, self.h)
        t.px = self.px[:, ::-1].copy()
        return t

    def deslocar(self, dx, dy):
        t = Tela(self.w, self.h)
        t.colar(self, dx, dy)
        return t

    def alpha(self, fator):
        self.px[:, :, 3] = (self.px[:, :, 3].astype(np.float32) * fator).astype(np.uint8)
        return self

    def tingir(self, c, forca=1.0):
        m = self.mask()
        base = self.px[:, :, :3].astype(np.float32)
        alvo = np.array(c[:3], dtype=np.float32)
        self.px[:, :, :3] = np.where(m[:, :, None], base * (1 - forca) + alvo * forca, base).astype(np.uint8)
        return self

    def imagem(self):
        return Image.fromarray(self.px, 'RGBA')

    @staticmethod
    def de_arquivo(path):
        im = Image.open(path).convert('RGBA')
        t = Tela(im.width, im.height)
        t.px = np.array(im)
        return t

    # ---------------------------------------------------- primitivas
    def elipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry - 2), int(cy + ry + 3)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.set(x, y, c)

    def circulo(self, cx, cy, r, c):
        self.elipse(cx, cy, r, r, c)

    def anel(self, cx, cy, r, espessura, c):
        for y in range(int(cy - r - 2), int(cy + r + 3)):
            for x in range(int(cx - r - 2), int(cx + r + 3)):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if r - espessura <= d <= r:
                    self.set(x, y, c)

    def linha(self, x0, y0, x1, y1, c, largura=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            if largura <= 1:
                self.setf(x, y, c)
            else:
                rr = largura / 2.0
                for yy in range(int(y - rr - 1), int(y + rr + 2)):
                    for xx in range(int(x - rr - 1), int(x + rr + 2)):
                        if math.hypot(xx + 0.5 - x, yy + 0.5 - y) <= rr:
                            self.set(xx, yy, c)

    def retangulo(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, c)


# ---------------------------------------------------------------- referências extraídas do IDLE
def _extrair():
    f1 = np.array(Image.open(IDLE % 1).convert('RGBA'))
    f2 = np.array(Image.open(IDLE % 2).convert('RGBA'))

    def pega(arr, x0, y0, x1, y1, filtro=None):
        out = []
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                p = tuple(int(v) for v in arr[y, x])
                if p[3] == 0:
                    continue
                if filtro and not filtro(p):
                    continue
                out.append((x, y, p))
        return out

    branco_cinza = lambda p: p[:3] in ((255, 255, 255), (195, 195, 195))
    brilho_p = [(x - 48, y - 48, p) for x, y, p in pega(f1, 33, 36, 46, 44, branco_cinza)]
    brilho_g = [(x - 48, y - 46, p) for x, y, p in pega(f2, 33, 33, 46, 42, branco_cinza)]
    # olho esquerdo / direito (com a sombrinha vermelho-escura de baixo)
    olho_e = [(x - 48, y - 48, p) for x, y, p in pega(f1, 38, 45, 43, 52) if p[:3] != (255, 0, 0)]
    olho_d = [(x - 48, y - 48, p) for x, y, p in pega(f1, 52, 45, 57, 52) if p[:3] != (255, 0, 0)]
    return brilho_p, brilho_g, olho_e, olho_d


BRILHO_P, BRILHO_G, OLHO_E, OLHO_D = _extrair()


# ---------------------------------------------------------------- corpo do orb
def corpo(cx=CX, cy=CY, rx=R, ry=R, base=VERMELHO, escuro=VERMELHO_ESC, brilho='p',
          flash=None, sem_brilho=False):
    """Desenha o orb com contorno, sombreamento em crescente e brilho, igual ao IDLE."""
    t = Tela()
    m = np.zeros((100, 100), dtype=bool)
    ys, xs = np.mgrid[0:100, 0:100]
    m = (((xs + 0.5 - cx) / rx) ** 2 + ((ys + 0.5 - cy) / ry) ** 2) <= 1.0
    viz = np.zeros_like(m)
    viz[1:, :] |= ~m[:-1, :]
    viz[:-1, :] |= ~m[1:, :]
    viz[:, 1:] |= ~m[:, :-1]
    viz[:, :-1] |= ~m[:, 1:]
    contorno = m & viz
    interior = m & ~contorno
    ox, oy = -3.5 * rx / R, -2.5 * ry / R
    rs_x, rs_y = rx * 1.074, ry * 1.074
    sombra = interior & ((((xs + 0.5 - cx - ox) / rs_x) ** 2 + ((ys + 0.5 - cy - oy) / rs_y) ** 2) > 1.0)
    t.px[interior] = base
    meio = interior & ((((xs + 0.5 - cx - ox * 0.6) / (rs_x * 0.93)) ** 2 + ((ys + 0.5 - cy - oy * 0.6) / (rs_y * 0.93)) ** 2) > 1.0)
    if base == VERMELHO:
        t.px[meio] = VERMELHO_MEIO
    t.px[sombra] = escuro
    t.px[contorno] = CONTORNO
    if not sem_brilho:
        pts = BRILHO_P if brilho == 'p' else BRILHO_G
        sx, sy = rx / R, ry / R
        for dx, dy, p in pts:
            x = int(round(cx + dx * sx))
            y = int(round(cy + dy * sy))
            if 0 <= x < 100 and 0 <= y < 100 and interior[y, x]:
                t.px[y, x] = p
    if flash is not None:
        t.px[m] = flash
        t.px[contorno] = CONTORNO
    return t


POSSUIDO = [False]  # forma sombria (Possessão): olhos negros com o centro amarelo brilhando
AMARELO_FURIA = (255, 222, 20, 255)
AMARELO_NUCLEO = (255, 250, 170, 255)


def _carimbo(t, stamp, ox, oy):
    """Carimba o olho; na Possessão troca branco por preto e a íris/pupila por amarelo."""
    if not POSSUIDO[0]:
        for dx, dy, p in stamp:
            t.set(ox + dx, oy + dy, p)
        return
    xs = [d[0] for d in stamp]
    ys = [d[1] for d in stamp]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    for dx, dy, p in stamp:
        borda = dx in (x0, x1) or dy in (y0, y1)
        if p[:3] in ((255, 255, 255), (195, 195, 195)):
            c = (8, 4, 8, 255)
        elif p[:3] == (0, 0, 0):
            c = (8, 4, 8, 255) if borda else AMARELO_NUCLEO
        elif p[:3] in ((29, 112, 162), (30, 117, 169)):
            c = AMARELO_FURIA
        else:
            c = p
        t.set(ox + dx, oy + dy, c)


def olhos(t, cx=CX, cy=CY, rx=R, ry=R, olhar=0, tipo='aberto', direcao='baixo', dy_extra=0):
    """Carimba os olhos copiados do IDLE. olhar desloca horizontalmente (virar o corpo)."""
    sx, sy = rx / R, ry / R
    if direcao == 'cima':
        return t
    pares = []
    if direcao == 'baixo':
        pares = [(OLHO_E, 0), (OLHO_D, 0)]
    elif direcao == 'direita':
        pares = [(OLHO_E, 5), (OLHO_D, 3)]
    elif direcao == 'esquerda':
        pares = [(OLHO_E, -3), (OLHO_D, -5)]
    for stamp, desl in pares:
        # posição do olho escalonada junto com o corpo
        xs = [d[0] for d in stamp]
        ys = [d[1] for d in stamp]
        ex0, ey0 = min(xs), min(ys)
        ex, ey = cx + (ex0 + olhar + desl) * sx, cy + ey0 * sy + dy_extra
        ex, ey = int(round(ex)), int(round(ey))
        if tipo == 'aberto':
            _carimbo(t, stamp, ex - ex0, ey - ey0)
            # pálpebra pesada + sobrancelha inclinada: olhar mais sério/adulto
            esq = stamp is OLHO_E
            for k in range(1, 5):
                t.set(ex + k, ey + 1, VERMELHO_ESC)
            for k in range(6):
                yy = ey - 1 + ((k // 3) if esq else ((5 - k) // 3))
                t.set(ex + k, yy, CONTORNO)
        elif tipo == 'fechado':
            # piscada: igual ao frame 4 do IDLE (traço preto)
            for dx in range(1, 5):
                t.set(ex + dx, ey + 3, PRETO)
                t.set(ex + dx, ey + 2, PRETO if dx in (2, 3) else VERMELHO_ESC)
        elif tipo == 'dor':  # > <
            esq = stamp is OLHO_E
            pts = [(1, 1), (2, 2), (3, 3), (2, 4), (1, 5)] if esq else [(4, 1), (3, 2), (2, 3), (3, 4), (4, 5)]
            for dx, dy in pts:
                t.set(ex + dx, ey + dy, PRETO)
        elif tipo == 'x':
            for k in range(5):
                t.set(ex + k, ey + 1 + k, PRETO)
                t.set(ex + 4 - k, ey + 1 + k, PRETO)
        elif tipo == 'bravo':
            _carimbo(t, stamp, ex - ex0, ey - ey0)
            esq = stamp is OLHO_E
            for k in range(6):
                yy = ey - 1 + (k // 2 if esq else (5 - k) // 2)
                t.set(ex + k, yy, CONTORNO)
    return t


def sombra_chao(t, cx=CX, largura=1.0, chao=CHAO):
    """Sombra oval e centralizada embaixo do orb (encolhe quando ele pula).
    Feita em duas camadas de transparência, sem degradê, para manter o pixel art."""
    rx = 13.0 * largura
    ry = max(1.6, 3.4 * largura)
    s = Tela(t.w, t.h)
    s.elipse(cx + 0.5, chao + 0.5, rx, ry, (24, 16, 20, 70))
    s2 = Tela(t.w, t.h)
    s2.elipse(cx + 0.5, chao + 0.5, rx * 0.72, ry * 0.62, (24, 16, 20, 60))
    s.colar(s2)
    t.colar(s)
    return t


# ---------------------------------------------------------------- armas
def mao(t, x, y, c=VERMELHO_ESC):
    """Mãozinha (bolinha escura com contorno), igual à do IDLE."""
    m = Tela()
    for dy, linha in enumerate([' xxx ', 'xxxxx', 'xxxxx', ' xxx ']):
        for dx, ch in enumerate(linha):
            if ch == 'x':
                m.set(x - 2 + dx, y - 1 + dy, c)
    m.contornar(PRETO)
    t.colar(m)
    return t


def espada(t, hx, hy, ang, comp=14, brilho_fase=0, com_mao=True, roxo=ROXO, lamina=BRANCO, guarda=AMARELO, roxo2=None):
    """Espada do cavaleiro: lâmina branca com fita roxa, guarda amarela e a mão.
    ang em graus (0 = direita, -90 = cima)."""
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    px, py = -dy, dx
    lam = Tela()
    # lâmina (3px de largura)
    for i in range(int(comp * 2) + 1):
        s = 3 + i * 0.5
        bx, by = hx + dx * s, hy + dy * s
        for w in (-1, 0, 1):
            x, y = bx + px * w, by + py * w
            ponta = s > comp + 1.2
            if ponta and w != 0:
                continue
            lam.setf(x + 0.5, y + 0.5, lamina)
    # fita roxa enrolada (listras diagonais, como no IDLE)
    k = 0
    s0 = 4.0
    while s0 < comp - 0.5:
        c = roxo if (k + brilho_fase) % 2 == 0 else (roxo2 or tuple(int(v * 0.6) for v in roxo[:3]) + (255,))
        for w in (-1, 0, 1):
            x, y = hx + dx * (s0 + w * 0.9) + px * w, hy + dy * (s0 + w * 0.9) + py * w
            lam.setf(x + 0.5, y + 0.5, c)
        s0 += 3.0
        k += 1
    # guarda (taça amarela sobre a mão)
    g = Tela()
    for w in range(-3, 4):
        x, y = hx + dx * 1.2 + px * w, hy + dy * 1.2 + py * w
        g.setf(x + 0.5, y + 0.5, guarda)
    for w in range(-1, 2):
        x, y = hx + dx * 2.2 + px * w, hy + dy * 2.2 + py * w
        g.setf(x + 0.5, y + 0.5, guarda)
    g.contornar(PRETO)
    t.colar(lam)
    t.colar(g)
    if com_mao:
        mao(t, hx, hy + 1)
    return t


def cajado(t, hx, hy, ang=-90, comp=22, brilho=0, com_mao=True, intensidade=0, cristal=None):
    """Cajado do mago: bastão de madeira com cristal azul-violeta na ponta."""
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    px, py = -dy, dx
    b = Tela()
    for i in range(-8, int(comp * 2)):
        s = i * 0.5
        for w in (0, 1):
            x, y = hx + dx * s + px * (w - 0.5), hy + dy * s + py * (w - 0.5)
            b.setf(x + 0.5, y + 0.5, MARROM if w == 0 else MARROM_ESC)
    # anel dourado perto do topo
    for w in (-1, 0, 1, 2):
        x, y = hx + dx * (comp - 2) + px * (w - 0.5), hy + dy * (comp - 2) + py * (w - 0.5)
        b.setf(x + 0.5, y + 0.5, AMARELO)
    b.contornar(PRETO)
    t.colar(b)
    # cristal
    gx, gy = hx + dx * (comp + 2.5), hy + dy * (comp + 2.5)
    cr = Tela()
    raio = 3.2 + intensidade * 0.6
    c1, c2 = cristal or ((70, 120, 255, 255), (40, 60, 190, 255))
    if intensidade > 0:
        brilho_t = Tela()
        brilho_t.circulo(gx, gy, raio + 2 + intensidade, (c1[0], c1[1], c1[2], 90))
        t.colar(brilho_t)
    cr.circulo(gx, gy, raio, c1)
    cr.circulo(gx + 0.6, gy + 0.6, raio * 0.55, c2)
    cr.contornar(PRETO)
    cr.set(gx - 1.2, gy - 1.2, BRANCO)
    if brilho % 2 == 0:
        cr.set(gx - 0.2, gy - 1.6, (190, 230, 255, 255))
    t.colar(cr)
    if com_mao:
        mao(t, hx, hy + 1)
    return t


CHAPEU = ((132, 132, 140, 255), (86, 86, 96, 255), (172, 172, 180, 255))


def chapeu(t, cx, topo, inclina=0, direcao='baixo', balanço=0):
    """Chapéu cinza estilo Gandalf: aba larga e mole, cone alto com a ponta caída para o lado. Sem enfeites."""
    base, escuro, claro = CHAPEU
    lado = 1 if inclina >= 0 else -1
    m = Tela()
    aba_y = topo + 3
    # aba larga, caída nas pontas
    for x in range(-19, 20):
        queda = int(round((abs(x) / 19.0) ** 2.2 * 3))
        esp = 2 if abs(x) < 15 else 1
        for y in range(esp + (1 if abs(x) < 9 else 0)):
            m.set(cx + x, aba_y + queda + y - 1, base)
    # cone alto que afina, curvando e caindo para o lado
    altura = 20
    pontos = []
    for k in range(altura):
        y = aba_y - 1 - k
        meia = max(0.6, 8.5 * (1 - k / altura) ** 0.9)
        curva = (k / altura) ** 2.4 * (7 + balanço) * lado
        pontos.append((y, meia, curva))
        for x in range(int(-meia - 0.5), int(meia + 1.5)):
            m.set(cx + x + curva, y, base)
    # ponta caída (desce um pouquinho)
    _, _, cfim = pontos[-1]
    for k in range(4):
        m.set(cx + cfim + lado * (1 + k), aba_y - altura + k * 0.6, base)
    m.contornar(PRETO)
    # sombreamento: lado direito do cone e parte de baixo da aba mais escuros, luz em cima-esquerda
    px = m.px
    for (y, meia, curva) in pontos:
        for x in range(int(meia * 0.35), int(meia + 1.5)):
            xx, yy = int(cx + x + curva), int(y)
            if 0 <= xx < 100 and 0 <= yy < 100 and tuple(px[yy, xx]) == base:
                px[yy, xx] = escuro
        xl = int(cx - meia * 0.55 + curva)
        if 0 <= xl < 100 and 0 <= int(y) < 100 and tuple(px[int(y), xl]) == base and meia > 2:
            px[int(y), xl] = claro
    for x in range(-19, 20):
        queda = int(round((abs(x) / 19.0) ** 2.2 * 3))
        yy = aba_y + queda + (1 if abs(x) < 15 else 0) + (1 if abs(x) < 9 else 0) - 1
        xx = cx + x
        if 0 <= yy < 100 and tuple(px[yy, xx]) == base:
            px[yy, xx] = escuro
    for x in range(-16, -6):
        yy = aba_y - 1 + int(round((abs(x) / 19.0) ** 2.2 * 3))
        if tuple(px[yy, cx + x]) == base:
            px[yy, cx + x] = claro
    t.colar(m)
    return t


def salvar_tira(frames, caminho):
    """Salva uma lista de Tela como tira horizontal."""
    w, hh = frames[0].w, frames[0].h
    out = Image.new('RGBA', (w * len(frames), hh), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f.imagem(), (i * w, 0))
    out.save(caminho)
    return out
