"""Ícones v5: peças de equipamento (24x24, cor pela raridade) e nós novos da árvore de Fúria (18x18)."""
import math, os
from PIL import Image
from orb import Tela, CONTORNO, ROOT

ITENS = ROOT + '/UI/arte/itens'
ARV = ROOT + '/UI/arte/icones/arvore'
c4 = lambda c, a=255: (int(c[0]), int(c[1]), int(c[2]), a)
RAR = {'comum': (150, 146, 140), 'raro': (80, 130, 230), 'epico': (160, 90, 230), 'lendario': (240, 170, 50)}


def moldura(t, rar):
    c = RAR[rar]
    for i in range(24):
        for j in (0, 23):
            t.set(i, j, c4(c, 160))
            t.set(j, i, c4(c, 160))


def peitoral(cor, det, rar):
    t = Tela(24, 24)
    m = Tela(24, 24)
    pts = [(5, 5), (9, 4), (12, 6), (15, 4), (19, 5), (18, 12), (16, 20), (8, 20), (6, 12)]
    from humanos import poligono
    poligono(m, pts, c4(cor))
    for y in range(6, 20):
        m.set(12, y, c4(det))
    for x in range(8, 17):
        m.set(x, 13, c4(det))
    m.contornar(CONTORNO)
    t.colar(m)
    moldura(t, rar)
    return t


def bracos(cor, det, rar):
    t = Tela(24, 24)
    m = Tela(24, 24)
    for x0 in (5, 13):
        m.retangulo(x0, 6, x0 + 5, 18, c4(cor))
        for y in (8, 12, 16):
            m.retangulo(x0, y, x0 + 5, y, c4(det))
    m.contornar(CONTORNO)
    t.colar(m)
    moldura(t, rar)
    return t


def cinto(cor, det, rar):
    t = Tela(24, 24)
    m = Tela(24, 24)
    m.retangulo(3, 10, 20, 14, c4(cor))
    m.retangulo(9, 8, 14, 16, c4(det))
    m.retangulo(11, 10, 12, 14, c4(cor))
    for x in (5, 17):
        m.circulo(x, 17, 1.5, c4(det))
    m.contornar(CONTORNO)
    t.colar(m)
    moldura(t, rar)
    return t


def amuleto(cor, gema, rar, coroa=False):
    t = Tela(24, 24)
    m = Tela(24, 24)
    if coroa:
        m.retangulo(5, 12, 18, 17, c4(cor))
        for x in (5, 9, 14, 18):
            m.retangulo(x - 1, 6, x, 12, c4(cor))
        m.circulo(11.5, 14, 2, c4(gema))
    else:
        for a in range(0, 180, 6):
            m.set(12 + math.cos(math.radians(a + 180)) * 7, 9 + math.sin(math.radians(a + 180)) * -6 * -1 - 6, c4(cor))
        m.circulo(12, 15, 4.5, c4(cor))
        m.circulo(12, 15, 3, c4(gema))
        m.set(11, 14, c4((255, 255, 255)))
    m.contornar(CONTORNO)
    t.colar(m)
    moldura(t, rar)
    return t


def anel(cor, gema, rar):
    t = Tela(24, 24)
    m = Tela(24, 24)
    m.anel(12, 14, 6.5, 2.2, c4(cor))
    m.circulo(12, 7.5, 3, c4(gema))
    m.set(11, 7, c4((255, 255, 255)))
    m.contornar(CONTORNO)
    t.colar(m)
    moldura(t, rar)
    return t


def arma(nome, rar):
    img = Image.open(ROOT + '/UI/arte/icones/%s.png' % nome).convert('RGBA').resize((24, 24), Image.NEAREST)
    t = Tela(24, 24)
    t.px[:] = __import__('numpy').array(img)
    moldura(t, rar)
    return t


def gerar_itens():
    os.makedirs(ITENS, exist_ok=True)
    defs = {
        'gibao': peitoral((120, 84, 52), (80, 54, 34), 'comum'),
        'couraca_ferro': peitoral((150, 150, 160), (100, 100, 112), 'raro'),
        'manto_arcano': peitoral((70, 70, 160), (170, 150, 255), 'raro'),
        'cota_malha': peitoral((130, 130, 140), (190, 190, 200), 'epico'),
        'veste_penitente': peitoral((50, 40, 50), (200, 60, 70), 'lendario'),
        'bracos_couro': bracos((120, 84, 52), (80, 54, 34), 'comum'),
        'bracos_ferro': bracos((150, 150, 160), (100, 100, 112), 'raro'),
        'bracos_furia': bracos((80, 30, 110), (190, 120, 255), 'epico'),
        'bracos_runas': bracos((60, 70, 130), (120, 200, 255), 'epico'),
        'cinto_couro': cinto((110, 76, 46), (180, 160, 80), 'comum'),
        'cinto_alquimista': cinto((70, 100, 60), (200, 60, 60), 'raro'),
        'cinto_guerra': cinto((90, 60, 40), (226, 178, 64), 'epico'),
        'amuleto_vida': amuleto((200, 170, 70), (220, 30, 50), 'raro'),
        'coroa_ossian': amuleto((170, 140, 60), (150, 40, 220), 'lendario', coroa=True),
        'lamina_furia': amuleto((60, 30, 80), (190, 110, 255), 'lendario'),
        'anel_ferro': anel((140, 140, 150), (110, 110, 120), 'comum'),
        'anel_sangue': anel((150, 130, 70), (200, 20, 40), 'raro'),
        'anel_sorte': anel((60, 60, 60), (60, 200, 90), 'raro'),
        'anel_rapidez': anel((200, 200, 210), (120, 200, 255), 'raro'),
        'anel_vento': anel((190, 200, 210), (220, 240, 255), 'raro'),
        'anel_brasa': anel((120, 60, 40), (255, 130, 40), 'epico'),
        'anel_vigia': anel((170, 140, 60), (90, 160, 255), 'epico'),
    }
    for i, r in enumerate(['comum', 'raro', 'epico', 'lendario']):
        defs['espada%d' % i] = arma('espada%d' % i, r)
        defs['cajado%d' % i] = arma('cajado%d' % i, r)
    for k, t in defs.items():
        t.imagem().save(f'{ITENS}/{k}.png')


def runa(simbolo):
    t = Tela(18, 18)
    t.circulo(9, 9, 8, c4((40, 14, 60)))
    t.anel(9, 9, 8, 1.2, c4((150, 80, 230)))
    m = Tela(18, 18)
    simbolo(m)
    t.colar(m)
    return t


def gerar_arvore():
    os.makedirs(ARV, exist_ok=True)
    roxo, amar = c4((210, 160, 255)), c4((255, 222, 40))

    def olhos(m):
        m.retangulo(4, 6, 7, 11, c4((10, 4, 10)))
        m.retangulo(11, 6, 14, 11, c4((10, 4, 10)))
        m.retangulo(5, 8, 6, 9, amar)
        m.retangulo(12, 8, 13, 9, amar)

    def ampulheta(m):
        m.linha(5, 4, 13, 4, roxo); m.linha(5, 14, 13, 14, roxo)
        m.linha(5, 4, 13, 14, roxo); m.linha(13, 4, 5, 14, roxo)

    def gota(m):
        m.circulo(9, 11, 3.5, c4((220, 40, 60)))
        m.linha(9, 4, 9, 8, c4((220, 40, 60)), largura=2)

    def presas(m):
        for x in (5, 9, 13):
            m.linha(x, 5, x + 1, 12, c4((240, 240, 250)), largura=1.5)

    def onda(m):
        m.anel(9, 9, 6, 1.4, roxo)
        m.anel(9, 9, 3, 1.2, amar)

    def chama(m):
        m.circulo(9, 11, 4, c4((170, 80, 255)))
        m.linha(9, 3, 9, 9, c4((220, 170, 255)), largura=2.2)

    def escudo(m):
        m.retangulo(5, 4, 13, 10, roxo)
        m.linha(5, 10, 9, 15, roxo, largura=2)
        m.linha(13, 10, 9, 15, roxo, largura=2)

    for nome, f in [('possessao', olhos), ('furia_tempo', ampulheta), ('furia_ganho', chama), ('furia_roubo', presas),
                    ('furia_onda', onda), ('furia_dano', gota), ('inabalavel', escudo)]:
        runa(f).imagem().save(f'{ARV}/{nome}.png')


if __name__ == '__main__':
    gerar_itens()
    gerar_arvore()
    print('ok')
