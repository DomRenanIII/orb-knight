"""Gera todas as animações do Orb (cavaleiro e mago) em tiras horizontais 100x100.
Versão 2: mais quadros (animações mais fluidas), sombra oval centralizada e chapéu cinza estilo Gandalf."""
import math, os
from orb import *

OUT = ROOT + '/personagem/orb'
ARMA = {}  # paleta da arma atual (tier)
DIRS = ['baixo', 'cima', 'direita', 'esquerda']
N_ANDAR = 12
N_IDLE = 12


def suave(x):
    return x * x * (3 - 2 * x)


def pulo(u):
    """Ciclo de pulo contínuo (u em [0,1)): retorna (altura, rx, ry)."""
    no_ar = 0.14 <= u < 0.94
    if no_ar:
        s = (u - 0.14) / 0.8
        h = 9.0 * 4 * s * (1 - s)
        v = 1 - 2 * s  # velocidade vertical (+ subindo)
        estica = 0.075 * abs(v) ** 1.3
        ry = R * (1 + estica)
        rx = R / math.sqrt(1 + estica)
    else:
        h = 0.0
        g = (u - 0.94) / 0.2 if u >= 0.94 else (u + 0.06) / 0.2  # 0..1 no tempo de chão
        amass = math.sin(g * math.pi) * 0.13
        ry = R * (1 - amass)
        rx = R * (1 + amass * 0.8)
    return h, rx, ry


def base_corpo(altura, rx, ry):
    cy = CHAO + 0.5 - ry - altura
    return CX, cy, rx, ry


def quadro(direcao, altura=0, rx=R, ry=R, olho='aberto', classe='cavaleiro', arma_ang=None,
           arma_mao=None, arma_atras=False, flash=None, brilho='p', fase=0, sombra_k=None,
           rastro=None, intensidade=0, chapeu_balanco=0, sem_arma=False, alpha=1.0, extra=None):
    t = Tela()
    if sombra_k is None:
        sombra_k = max(0.55, 1.0 - altura * 0.045) * (rx / R) ** 0.5
    sombra_chao(t, largura=sombra_k)
    cx, cy, rx, ry = base_corpo(altura, rx, ry)
    if arma_mao is None:
        arma_mao = {'baixo': (cx - 20, cy + 1), 'cima': (cx + 20, cy + 1),
                    'direita': (cx + 13, cy + 8), 'esquerda': (cx - 13, cy + 8)}[direcao]
    if arma_ang is None:
        if classe == 'cavaleiro':
            arma_ang = {'baixo': -90, 'cima': -90, 'direita': -50, 'esquerda': -130}[direcao]
        else:
            arma_ang = {'baixo': -92, 'cima': -88, 'direita': -80, 'esquerda': -100}[direcao]

    def desenhar_arma(tt):
        if sem_arma:
            return
        hx, hy = arma_mao
        if classe == 'cavaleiro':
            espada(tt, hx, hy, arma_ang, comp=14, brilho_fase=fase, **ARMA)
        else:
            cajado(tt, hx, hy, arma_ang, comp=20, brilho=fase, intensidade=intensidade, **ARMA)

    if rastro is not None:
        t.colar(rastro)
    if arma_atras:
        desenhar_arma(t)
    t.colar(corpo(cx, cy, rx, ry, flash=flash, brilho=brilho))
    olhos(t, cx, cy, rx, ry, tipo=olho, direcao=direcao)
    if classe == 'mago':
        chapeu(t, int(round(cx)), int(round(cy - ry)) - 1, inclina=-1 if direcao == 'direita' else 1,
               direcao=direcao, balanço=chapeu_balanco)
    if not arma_atras:
        desenhar_arma(t)
    if extra is not None:
        t.colar(extra)
    if alpha < 1.0:
        t.alpha(alpha)
    return t


def rastro_golpe(cx, cy, a0, a1, r0=19, r1=34, forca=1.0):
    t = Tela()
    if a1 < a0:
        a0, a1 = a1, a0
    for y in range(100):
        for x in range(100):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d < r0 or d > r1:
                continue
            ang = math.degrees(math.atan2(dy, dx))
            while ang < a0:
                ang += 360
            while ang > a0 + 360:
                ang -= 360
            if ang > a1:
                continue
            u = (ang - a0) / max(1, (a1 - a0))
            espessura = r0 + (r1 - r0) * (1 - 0.55 * (1 - u))
            if d > espessura:
                continue
            if d > espessura - 2.2:
                c = (255, 255, 255, int(255 * forca))
            elif d > espessura - 5:
                c = (255, 244, 214, int(240 * forca * (0.5 + 0.5 * u)))
            else:
                c = (255, 226, 160, int(150 * forca * u))
            if c[3] > 10:
                t.set(x, y, c)
    return t


ARCO = {'baixo': (200, -20), 'cima': (200, 340), 'direita': (-100, 100), 'esquerda': (280, 80)}


# ------------------------------------------------------------------ comum
def idle(classe):
    fr = []
    for i in range(N_IDLE):
        u = i / N_IDLE
        resp = math.sin(u * math.tau)  # respiração
        rx = R * (1 - 0.025 * resp)
        ry = R * (1 + 0.035 * resp)
        alt = max(0.0, resp) * 1.2
        olho = 'fechado' if i in (8,) else 'aberto'
        cx, cy, _, _ = base_corpo(alt, rx, ry)
        if classe == 'cavaleiro':
            mao = (cx - rx - 4, cy + 2 - resp * 0.8)
            ang = -90 + math.sin(u * math.tau + 0.6) * 3
        else:
            mao = (cx - rx - 4, cy + 3 - resp * 0.8)
            ang = -92 + math.sin(u * math.tau + 0.6) * 2.5
        fr.append(quadro('baixo', alt, rx, ry, olho=olho, classe=classe, arma_ang=ang, arma_mao=mao,
                         fase=i // 3, brilho='g' if resp > 0.7 else 'p', chapeu_balanco=resp * 0.8))
    return fr


def andar(classe, d):
    fr = []
    for i in range(N_ANDAR):
        u = i / N_ANDAR
        h, rx, ry = pulo(u)
        cx, cy, _, _ = base_corpo(h, rx, ry)
        bal = math.sin(u * math.tau)
        atraso = math.sin(u * math.tau - 0.9)  # a mão vem um pouco atrasada (follow-through)
        if classe == 'cavaleiro':
            ang = {'baixo': -90, 'cima': -90, 'direita': -50, 'esquerda': -130}[d] + atraso * 7
            if d == 'baixo':
                mao = (cx - rx - 4, cy + 2 + atraso * 1.5)
            elif d == 'cima':
                mao = (cx + rx + 4, cy + 2 + atraso * 1.5)
            elif d == 'direita':
                mao = (cx + rx - 2, cy + ry * 0.62 + atraso)
            else:
                mao = (cx - rx + 2, cy + ry * 0.62 + atraso)
        else:
            ang = {'baixo': -92, 'cima': -88, 'direita': -75, 'esquerda': -105}[d] + atraso * 6
            if d == 'baixo':
                mao = (cx - rx - 4, cy + 3 + atraso * 1.5)
            elif d == 'cima':
                mao = (cx + rx + 4, cy + 3 + atraso * 1.5)
            elif d == 'direita':
                mao = (cx + rx - 4, cy + ry * 0.45 + atraso)
            else:
                mao = (cx - rx + 4, cy + ry * 0.45 + atraso)
        chb = -atraso * 2.2 + (2.5 if d in ('direita', 'esquerda') else 0)
        fr.append(quadro(d, h, rx, ry, classe=classe, arma_ang=ang, arma_mao=mao, fase=i // 3,
                         brilho='g' if h >= 6 else 'p', chapeu_balanco=chb))
    return fr


def dano_morte(classe):
    dano = []
    seq = [(17.2, 14.0, 'dor', BRANCO, 0), (16.4, 14.8, 'dor', None, 1), (14.8, 16.4, 'dor', None, 3),
           (15.2, 16.0, 'dor', None, 1), (15.8, 15.4, 'aberto', None, 0)]
    for rx, ry, olho, fl, alt in seq:
        dano.append(quadro('baixo', alt, rx, ry, olho=olho, flash=fl and (255, 255, 255, 255), classe=classe))
    morte = []
    n = 10
    for i in range(n):
        p = i / (n - 1)
        q = suave(min(1.0, p * 1.5))
        rx = R + 6.4 * q
        ry = R - 8.2 * q
        olho = 'dor' if i == 0 else 'x'
        a = 1.0 if p < 0.65 else 1 - (p - 0.65) / 0.35 * 0.8
        cx, cy, _, _ = base_corpo(0, rx, ry)
        if classe == 'cavaleiro':
            ang = -90 - 85 * q
            mao = (cx - 20 - 5 * q, cy + 1 + (CHAO - 4 - cy) * q)
        else:
            ang = -92 - 85 * q
            mao = (cx - 18 - 6 * q, cy + 2 + (CHAO - 4 - cy) * q)
        morte.append(quadro('baixo', 0, rx, ry, olho=olho, classe=classe, arma_ang=ang, arma_mao=mao,
                            alpha=a, chapeu_balanco=q * 4))
    return dano, morte


# ------------------------------------------------------------------ cavaleiro
def cavaleiro(pasta=OUT + '/cavaleiro'):
    os.makedirs(pasta, exist_ok=True)
    salvar_tira(idle('cavaleiro'), pasta + '/idle.png')
    for d in DIRS:
        salvar_tira(andar('cavaleiro', d), pasta + '/andar_%s.png' % d)
    # ataque: 9 quadros (antecipação 2, golpe 4, finalização 3)
    for d in DIRS:
        a_ini, a_fim = ARCO[d]
        passos = [  # (progresso, rx, ry, forca rastro, olho)
            (-0.08, 16.2, 15.0, 0, 'bravo'),
            (-0.16, 16.9, 14.4, 0, 'bravo'),
            (0.12, 15.8, 15.6, 0.6, 'bravo'),
            (0.42, 15.0, 16.3, 0.95, 'bravo'),
            (0.72, 14.8, 16.5, 1.0, 'bravo'),
            (0.94, 15.1, 16.1, 0.9, 'bravo'),
            (1.04, 15.6, 15.6, 0.55, 'bravo'),
            (1.02, 15.9, 15.3, 0.25, 'aberto'),
            (0.98, 15.7, 15.5, 0.0, 'aberto'),
        ]
        fr = []
        for i, (p, rx, ry, forca, olho) in enumerate(passos):
            cx, cy, _, _ = base_corpo(0, rx, ry)
            ang = a_ini + (a_fim - a_ini) * p
            hx = cx + math.cos(math.radians(ang)) * 17.5
            hy = cy + math.sin(math.radians(ang)) * 17.5
            rastro = None
            if forca > 0:
                fim = a_ini + (a_fim - a_ini) * min(p, 1.0)
                ini = a_ini + (a_fim - a_ini) * max(0.0, min(p, 1.0) - 0.65)
                rastro = rastro_golpe(cx, cy, ini, fim, forca=forca)
            fr.append(quadro(d, 0, rx, ry, olho=olho, arma_ang=ang, arma_mao=(hx, hy), rastro=rastro,
                             arma_atras=(d == 'cima'), fase=i // 2))
        salvar_tira(fr, pasta + '/ataque_%s.png' % d)
    # especial: giro (14 quadros)
    fr = []
    n = 14
    for i in range(n):
        p = i / (n - 1)
        giro = suave(p) * 720
        amass = math.sin(p * math.pi)
        rx, ry = R + 1.4 * amass, R - 1.2 * amass
        cx, cy, _, _ = base_corpo(0, rx, ry)
        ang = 180 + giro
        hx = cx + math.cos(math.radians(ang)) * 17.5
        hy = cy + math.sin(math.radians(ang)) * 17.5
        forca = math.sin(p * math.pi) ** 0.6
        rastro = rastro_golpe(cx, cy, ang - 40 - 150 * forca, ang, forca=forca) if forca > 0.08 else None
        atras = 200 < (ang % 360) < 340
        fr.append(quadro('baixo', 0, rx, ry, olho='bravo', arma_ang=ang, arma_mao=(hx, hy), rastro=rastro,
                         arma_atras=atras, fase=i // 2))
    salvar_tira(fr, pasta + '/especial.png')
    dano, morte = dano_morte('cavaleiro')
    salvar_tira(dano, pasta + '/dano.png')
    salvar_tira(morte, pasta + '/morte.png')


# ------------------------------------------------------------------ mago
def mago(pasta=OUT + '/mago'):
    os.makedirs(pasta, exist_ok=True)
    salvar_tira(idle('mago'), pasta + '/idle.png')
    for d in DIRS:
        salvar_tira(andar('mago', d), pasta + '/andar_%s.png' % d)
    alvo = {'baixo': 118, 'cima': -80, 'direita': 0, 'esquerda': 180}
    base_ang = {'baixo': -92, 'cima': -88, 'direita': -75, 'esquerda': -105}
    for d in DIRS:
        fr = []
        passos = [  # (fração, intensidade, rx, ry)
            (0.0, 0, 16.0, 15.2), (0.12, 1, 15.6, 15.6), (0.35, 1, 15.2, 16.1), (0.62, 2, 14.9, 16.4),
            (0.9, 3, 15.0, 16.2), (1.0, 3, 16.8, 14.6), (1.0, 2, 16.2, 15.0), (0.85, 1, 15.8, 15.4),
            (0.55, 0, 15.6, 15.6),
        ]
        for i, (p, inten, rx, ry) in enumerate(passos):
            cx, cy, _, _ = base_corpo(0, rx, ry)
            dif = (alvo[d] - base_ang[d] + 180) % 360 - 180
            if d == 'baixo':
                dif = alvo[d] - 360 - base_ang[d]
            ang = base_ang[d] + dif * suave(p)
            if d == 'baixo':
                mao = (cx - rx - 3 + 3 * p, cy + 5 + 4 * p)
            elif d == 'cima':
                mao = (cx + rx + 3, cy + 2 - 3 * p)
            elif d == 'direita':
                mao = (cx + rx - 3, cy + 5)
            else:
                mao = (cx - rx + 3, cy + 5)
            fr.append(quadro(d, 0, rx, ry, olho='bravo' if inten else 'aberto', classe='mago', arma_ang=ang,
                             arma_mao=mao, intensidade=inten, fase=i, chapeu_balanco=(16.0 - rx) * 2))
        salvar_tira(fr, pasta + '/ataque_%s.png' % d)
    # especial: ergue o cajado, carrega e solta (14 quadros)
    fr = []
    n = 14
    for i in range(n):
        p = i / (n - 1)
        if p < 0.5:
            k = suave(p / 0.5)
            alt, rx, ry = 4 * k, R - 1.2 * k, R + 1.4 * k
            inten = 1 + int(k * 2.5)
        elif p < 0.62:
            alt, rx, ry, inten = 0, R + 1.8, R - 1.6, 3
        else:
            k = (p - 0.62) / 0.38
            alt, rx, ry, inten = 0, R + 1.8 * (1 - k), R - 1.6 * (1 - k), max(0, int(2 - k * 2.5))
        cx, cy, _, _ = base_corpo(alt, rx, ry)
        fr.append(quadro('baixo', alt, rx, ry, olho='bravo', classe='mago', arma_ang=-90,
                         arma_mao=(cx - rx - 3, cy + 1 - alt * 0.5), intensidade=inten, fase=i,
                         chapeu_balanco=alt * 0.5))
    salvar_tira(fr, pasta + '/especial.png')
    dano, morte = dano_morte('mago')
    salvar_tira(dano, pasta + '/dano.png')
    salvar_tira(morte, pasta + '/morte.png')





# ------------------------------------------------------------------ v3: rolamento e canalização
def rolar(classe):
    """Rolamento de esquiva (10 quadros): o orb gira pra frente, os olhos dão a volta."""
    fr = []
    n = 10
    for i in range(n):
        p = i / n
        fase = p * math.tau
        h = math.sin(p * math.pi) * 5
        amass = 0.08 * math.sin(p * math.pi * 2) ** 2
        rx, ry = R * (1 + amass), R * (1 - amass)
        cx, cy, _, _ = base_corpo(h, rx, ry)
        t = Tela()
        sombra_chao(t, largura=1.0 - h * 0.04)
        # rastros de velocidade atrás
        for k in range(3):
            y = cy - 6 + k * 6
            for x in range(int(cx - rx - 14 + k * 2), int(cx - rx - 3)):
                t.set(x, y, (255, 240, 220, 90 + k * 30))
        t.colar(corpo(cx, cy, rx, ry, brilho='p'))
        visivel = math.cos(fase)
        if visivel > -0.2:
            olhos(t, cx, cy, rx, ry, tipo='aberto', direcao='direita', dy_extra=math.sin(fase) * ry * 0.5)
        if classe == 'mago':
            # o chapéu fica preso na cabeça, girando junto
            if math.cos(fase) > -0.3:
                chapeu(t, int(round(cx + math.sin(fase) * 4)), int(round(cy - ry)) - 1 + int(abs(math.sin(fase)) * 4), inclina=-1, direcao='direita', balanço=3)
        fr.append(t)
    return fr


def canalizar():
    """Mago extraindo recursos com magia (6 quadros, em loop)."""
    fr = []
    for i in range(6):
        pulso = math.sin(i / 6 * math.tau)
        rx, ry = R - 0.5 * pulso, R + 0.6 * pulso
        cx, cy, _, _ = base_corpo(1 + pulso, rx, ry)
        fr.append(quadro('baixo', 1 + pulso, rx, ry, olho='bravo', classe='mago', arma_ang=-30,
                         arma_mao=(cx + rx - 2, cy + 6), intensidade=2 + (i % 2), fase=i, chapeu_balanco=pulso))
    return fr


def gerar_v3():
    from ui_arte import ESPADAS, CAJADOS
    for i in range(4):
        sufixo = '' if i == 0 else '_%d' % i
        ARMA.clear()
        if i:
            ARMA.update(lamina=ESPADAS[i][1], roxo=ESPADAS[i][2], guarda=ESPADAS[i][3])
        salvar_tira(rolar('cavaleiro'), OUT + '/cavaleiro' + sufixo + '/rolar.png')
        ARMA.clear()
        if i:
            ARMA.update(cristal=(CAJADOS[i][1], CAJADOS[i][2]))
        salvar_tira(rolar('mago'), OUT + '/mago' + sufixo + '/rolar.png')
        salvar_tira(canalizar(), OUT + '/mago' + sufixo + '/canalizar.png')


if __name__ == '__main__':
    from ui_arte import ESPADAS, CAJADOS
    for i, (nome, lam, fita, guarda) in enumerate(ESPADAS):
        ARMA.clear()
        if i:
            ARMA.update(lamina=lam, roxo=fita, guarda=guarda)
        cavaleiro(OUT + '/cavaleiro' + ('' if i == 0 else '_%d' % i))
    for i, (nome, c1, c2) in enumerate(CAJADOS):
        ARMA.clear()
        if i:
            ARMA.update(cristal=(c1, c2))
        mago(OUT + '/mago' + ('' if i == 0 else '_%d' % i))
    gerar_v3()
    print('ok')
