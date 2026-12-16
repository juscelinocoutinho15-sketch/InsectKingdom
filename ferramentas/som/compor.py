"""Partitura e síntese originais para Insect Kingdom. Requer NumPy."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[2] / "audio"
OUT.mkdir(exist_ok=True)
SR = 32000
TAU = 2*np.pi
rng = np.random.default_rng(2721)

def tempo(s):
    return np.arange(round(SR*s))/SR

def salvar(nome, a, pico=0.83):
    a = a - a.mean(axis=0)
    a *= pico/np.abs(a).max()
    print(nome, round(len(a)/SR, 3), round(20*np.log10(np.mean(a*a)**.5), 1), "dB RMS")
    with wave.open(str(OUT/(nome+".wav")), "wb") as f:
        f.setparams((1 if a.ndim==1 else 2, 2, SR, 0, "NONE", ""))
        f.writeframes((a*32767).astype("<i2").tobytes())

def env(t, ataque, cauda):
    return np.clip(t/ataque,0,1)**1.4*np.clip((t[-1]-t)/cauda,0,1)**1.6

def ruido(t, baixo, alto):
    freq = np.fft.rfftfreq(len(t),1/SR)
    banda = (1-np.exp(-(freq/baixo)**2))*np.exp(-(freq/alto)**2)
    z = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*banda,n=len(t))
    return z/z.std()

def seno(x):
    return np.sin(TAU*x)

# Luz de Âmbar. 48 compassos em 6/8, semínima pontuada a 72 bpm.
u = 60/72/3
mix = np.zeros((round(48*6*u*SR),2))

def colocar(seg, onda, pan):
    pos = round(seg*SR)%len(mix)
    voz = onda[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])
    n = min(len(mix)-pos,len(voz))
    mix[pos:pos+n] += voz[:n]
    if n<len(voz):
        mix[:len(voz)-n] += voz[n:]

def nota(pos,n,vol,tipo,dur=1,pan=0):
    f = 440*2**((n-69)/12)
    t = tempo(dur*u + dict(vidro=2.1,corda=1.4,baixo=.32,madeira=.7,flauta=.32)[tipo])
    p = f*t
    if tipo=="vidro":
        voz = (seno(p)*np.exp(-2.25*t)+0.36*seno(2.004*p)*np.exp(-4*t)
               +0.19*seno(3.99*p)*np.exp(-7*t)+.075*seno(5.42*p)*np.exp(-14*t))
        voz *= env(t,.006,.4)
    elif tipo=="corda":
        voz = sum((seno(p*h*1.002+.017*seno(t*4.3))+seno(p*h*.998))/(h**1.9) for h in range(1,5))
        voz *= env(t,.55,1.35)*(.87+.12*seno(t*.45))
    elif tipo=="baixo":
        voz = (seno(p)+.49*seno(p*2)*np.exp(-t*3)+.19*seno(p*3))*np.exp(-t*2.2)*env(t,.016,.25)
    elif tipo=="madeira":
        voz = (seno(p)+.35*seno(2.01*p)*np.exp(-11*t)+.23*seno(4.03*p)*np.exp(-18*t))
        voz *= np.exp(-6.3*t)*env(t,.004,.16)
    else:
        sopro = p+.033*seno(4.7*t)*np.minimum(1,t*2)-.09*(1-np.exp(-38*t))
        voz = (seno(sopro)+.16*seno(2*sopro)+.08*seno(3*sopro)+.027*ruido(t,850,2900))
        voz *= env(t,.094,.29)*(.9+.065*seno(4.7*t))
    colocar(pos*u+rng.uniform(-.008,.008),voz*vol*rng.uniform(.92,1.04),pan)

acordes = {
    "d":(38,53,57,60,64), "b":(34,53,57,62,65), "f":(41,53,57,60,67),
    "c":(36,52,55,62,64), "g":(31,53,58,62,69), "a":(33,52,55,61,64),
    "e":(40,55,58,62,67), "s":(33,52,57,62,64)}
tema = [
    [(0,69,2),(2,72,1),(3,74,2),(5,76,1)],[(0,77,3),(4,74,1)],
    [(0,72,1.5),(1.5,69,1),(3,67,2)],[(1,64,1),(2,67,1),(3,72,2)],
    [(0,70,2),(2,69,1),(3,67,2)],[(0,65,3),(4,69,1),(5,72,1)],
    [(0,74,3),(3,72,1),(4,70,1)],[(0,69,3),(4,64,1),(5,61,1)]]
ponte = [
    [(0,77,2),(2,76,1),(3,74,2)],[(0,72,3),(3,69,1.5),(5,65,1)],
    [(0,67,3),(4,70,2)],[(0,69,4)],[(0,65,1),(1,67,1),(2,69,1),(3,70,2)],
    [(0,72,2),(2,76,1),(3,79,2)],[(0,77,3),(3,76,1),(4,74,1)],[(0,73,3)]]
for bloco,prog in enumerate(["dbfcgdba","dbfcgdba","bfgdgcsa","dbfcgdba","bfgdgcsa","dbfcgdba"]):
    for j,letra in enumerate(prog):
        pos = 6*(bloco*8+j)
        baixo,*ac = acordes[letra]
        for k,n in enumerate(ac):
            nota(pos-.38+k*.055,n,.048,"corda",6,(-.56,.35,-.28,.61)[k])
        nota(pos,baixo,.36,"baixo",3.5)
        if j!=7:
            nota(pos+3.5,baixo+7,.16,"baixo",1.6)
        for k,idx in enumerate(([0,2,3,1,2,3] if j%2==0 else [1,3,2,0,3,2])):
            if k==3 or (bloco in (0,5) and k in (1,4)):
                continue
            nota(pos+k,ac[idx]+(12 if bloco==4 else 0),.125,"madeira",1,-.38)
        if bloco!=0 or j>=4:
            for inicio,n,d in (ponte if bloco in (2,4) else tema)[j]:
                if bloco==5 and j>5:
                    continue
                nota(pos+inicio,n,.166 if bloco in (2,3) else .19,
                     "flauta" if bloco in (2,3) else "vidro",d,.12)
        if bloco in (0,3,4) and j%2==0:
            for k in range(3):
                nota(pos+3+k*.75,ac[k+1]+12,.086,"vidro",1,.52)
        if bloco in (1,2,3,4):
            for k in (0,2,3,5):
                t=tempo(.15)
                colocar((pos+k)*u,ruido(t,3300,7500)*env(t,.019,.13)*.015,.32)
            t=tempo(.32)
            colocar(pos*u,seno(65*t+1.3*(1-np.exp(-t*50)))*env(t,.004,.25)*np.exp(-10*t)*.19,0)
            colocar((pos+3)*u,(ruido(t,420,1900)*.028+.08*seno(286*t))*np.exp(-25*t)*env(t,.003,.12),-.27)

# Reflexões circulares para preservar a cauda no encontro entre fim e início.
dry = mix.copy()
for dt,ganho in [(.041,.14),(.079,.095),(.41667,.11),(.83333,.05)]:
    mix += ganho*np.roll(dry[:,::-1],round(dt*SR),axis=0)
for i in range(2):
    t=tempo(2.6)
    ir=ruido(t,150,4600)*np.exp(-t*2.6)*env(t,.041,.46)
    ir*=.15/np.linalg.norm(ir)
    mix[:,i]+=np.fft.irfft(np.fft.rfft(dry[:,i])*np.fft.rfft(ir,len(mix)),len(mix))
salvar("luz_de_ambar",np.tanh(mix*1.45),.76)

def efeito(nome,dur,eventos):
    out=np.zeros(round(SR*dur))
    for inicio,volume,onda in eventos:
        inicio=round(SR*inicio)
        n=min(len(out)-inicio,len(onda))
        out[inicio:inicio+n]+=onda[:n]*volume
    salvar(nome,out*env(tempo(dur),.002,.025))

def toque(f,d=.18,queda=0):
    t=tempo(d)
    p=f*t+queda*.024*(1-np.exp(-t/.024))
    return (seno(p)+.32*seno(2.16*p)+.14*seno(4.31*p))*np.exp(-5*t/d)*env(t,.002,.02)

def ar(d,l,h,pico=.3):
    t=tempo(d)
    return ruido(t,l,h)*env(t,d*pico,d*(1-pico))

for i in range(3):
    efeito("passo"+str(i),.24,[(0,.42,ar(.095,170,960)),(.012,.6,toque(116+9*i,.14,110)),
        (.018,.19,toque(460+i*62,.076)),(.047,.15,ar(.13,1500,3900))])
for nome,d,lo,hi in [("golpe",.25,360,2300),("varrida",.38,670,4200),("estocada",.28,125,1750),
                       ("esquiva",.34,740,4700),("investida",.47,160,2600)]:
    t=tempo(d)
    onda=ar(d,lo,hi,.31)+.46*seno((580 if nome=="esquiva" else 265)*t-110*t*t/d)*env(t,d*.32,d*.68)
    efeito(nome,d+.12,[(0,.8,onda),(.062,.42,ar(d,70,700)),(.015,.22,toque(820,d*.65,220))])
for nome,notas in [("fechar",[660,480,170]),("abrir",[205,460,730]),("chifre",[850,1140,915]),
                    ("bloqueio",[490,740,1230]),("painel",[1046,1568])]:
    efeito(nome,.65,[(i*(.095 if nome=="chifre" else .044),1,toque(f,.31 if nome=="painel" else .155)) for i,f in enumerate(notas)]
           +[(0,.13,ar(.18,560,2400))])
efeito("acerto",.35,[(0,1,toque(97,.26,200)),(.004,.55,ar(.12,500,2900)),(.019,.47,toque(285,.16))])
efeito("impacto",1.32,[(0,1.25,toque(52,.94,220)),(.005,.86,ar(.42,31,570,.06)),
    (.045,.37,ar(.92,90,1400,.12))]+[(.08+i*.044,.2/(1+i*.12),toque(rng.uniform(280,890),.13)) for i in range(12)])
t=tempo(1.2)
efeito("carga",1.2,[(0,1,(seno(147*t+78*t*t)+.43*seno(221*t+117*t*t)+.21*ruido(t,340,1600))*env(t,1.1,.11))])
efeito("pronto",.7,[(0,1,toque(880,.52)),(.08,.75,toque(1320,.58))])
t=tempo(.18)
efeito("bolha",.18,[(0,1,seno(490*t+2150*t*t)*env(t,.008,.17)*np.exp(-17*t))])
efeito("mel",.42,[(0,1,toque(320,.25,-190)),(.085,.45,toque(435,.31,-280))])
