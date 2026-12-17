"""Síntese dos efeitos da minhoca. Execute com Python e NumPy."""
from pathlib import Path
import wave
import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parents[2] / "audio"
rng = np.random.default_rng(8245)


def tempo(d):
    return np.arange(round(SR*d))/SR


def ruido(t, baixo, alto):
    f = np.fft.rfftfreq(len(t), 1/SR)
    banda = np.exp(-(f/alto)**2) - np.exp(-(f/baixo)**2)
    a = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*banda, n=len(t))
    return a/a.std()


def curva(t, frequencia):
    p = np.cumsum(frequencia)*2*np.pi/SR
    return np.sin(p)+.29*np.sin(2*p)+.11*np.sin(3*p)


def sopro(t, inicio, largura):
    return np.exp(-((t-inicio)/largura)**2)


def terra(t, quantidade):
    a = .32*ruido(t, 60, 250)+.13*ruido(t, 340, 1700)
    for _ in range(quantidade):
        u = tempo(rng.uniform(.014, .072))
        f = rng.uniform(360, 1850)
        pedra = curva(u, f*(1-.28*u/u[-1]))+.75*ruido(u, f, f*3)
        pedra *= np.maximum(0, np.sin(np.pi*u/u[-1]))**.45*np.exp(-4*u/u[-1])
        i = rng.integers(len(t))
        a[(i+np.arange(len(u)))%len(t)] += pedra*rng.uniform(.24, .85)
    return a


def salvar(nome, a, loop=False):
    assert np.isfinite(a).all() and np.max(np.abs(a))>0
    a = np.tanh(a)
    a -= a.mean()
    if not loop:
        a[:96] *= np.linspace(0, 1, 96)
        a[-800:] *= np.linspace(1, 0, 800)
    a *= .82/np.max(np.abs(a))
    print(nome, len(a)/SR, round(10*np.log10(np.mean(a*a)), 1), "dB RMS")
    with wave.open(str(OUT/("minhoca_"+nome+".wav")), "wb") as arquivo:
        arquivo.setparams((1, 2, SR, 0, "NONE", ""))
        arquivo.writeframes((a*32767).astype("<i2").tobytes())


# Ruído periódico com torrões distribuídos dos dois lados da emenda.
t = tempo(2.4)
fase = 2*np.pi*t/2.4
pulso = (.5+.5*np.cos(10*fase+.43*np.sin(3*fase)))**2
salvar("tunel", (.28+.77*pulso)*terra(t, 154)+.11*ruido(t, 50, 132), True)

t = tempo(.42)
salvar("romper", terra(t, 44)*(1.8*np.exp(-9*t)+.52*sopro(t,.16,.062))
       + .96*curva(t, 76+160*np.exp(-39*t))*np.exp(-15*t)
       + .24*ruido(t, 900, 4800)*np.exp(-26*t))

t = tempo(.32)
salvar("enrolar", (.28*ruido(t, 230, 1750)+.18*terra(t, 14))*sopro(t,.13,.095)
       + .39*curva(t, 160+306*sopro(t,.19,.105)+11*np.sin(t*108))*sopro(t,.17,.078))

t = tempo(.19)
salvar("aperto", .63*curva(t, 320-198*sopro(t,.11,.058))*sopro(t,.07,.051)
       + .31*ruido(t, 150, 880)*sopro(t,.074,.061)
       + .18*ruido(t, 920, 3800)*sopro(t,.024,.012))

t = tempo(.49)
salvar("enterrar", terra(t, 37)*(.8*sopro(t,.15,.085)+.55*sopro(t,.29,.1))
       + .35*curva(t, 68+155*np.exp(-7*t))*sopro(t,.23,.12))

t = tempo(.68)
salvar("queda", .46*curva(t, 98+334*sopro(t,.09,.16)+13*np.sin(98*t))*sopro(t,.16,.136)
       + .13*ruido(t, 375, 1700)*sopro(t,.16,.14)
       + terra(t, 40)*sopro(t,.44,.092)
       + .78*curva(t, 75+83*sopro(t,.39,.055))*sopro(t,.43,.048))
