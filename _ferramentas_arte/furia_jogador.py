"""Forma sombria (Possessão) do Orb: mesmas animações, olhos negros com o centro amarelo."""
import orb
orb.POSSUIDO[0] = True
import jogador as J

J.ARMA.clear()
J.cavaleiro(J.OUT + '/cavaleiro_furia')
J.mago(J.OUT + '/mago_furia')
J.salvar_tira(J.rolar('cavaleiro'), J.OUT + '/cavaleiro_furia/rolar.png')
J.salvar_tira(J.rolar('mago'), J.OUT + '/mago_furia/rolar.png')
J.salvar_tira(J.canalizar(), J.OUT + '/mago_furia/canalizar.png')
print('ok')
