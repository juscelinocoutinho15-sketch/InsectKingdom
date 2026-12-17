"""Duas partituras originais em ré menor. Execute com Python e NumPy."""
from pathlib import Path
import wave
import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parents[2] / "audio"
rng = np.random.default_rng(176)
tau = np.pi*2

def sin(x):
    return np.sin(tau*x)

def noise(n, low, high):
    f = np.fft.rfftfreq(n, 1/SR)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    spectrum *= (1-np.exp(-(f/low)**2))*np.exp(-(f/high)**2)
    a = np.fft.irfft(spectrum, n=n)
    return a/a.std()

def voice(kind, note, duration):
    t = np.arange(round(SR*duration))/SR
    p = 440*2**((note-69)/12)*t
    attack, release = .008, .08
    if kind == 'bow':
        attack, release = min(.28, duration*.32), min(.48, duration*.4)
        a = 0
        for detune in [-.004, .0005, .003]:
            q = p*(1+detune)+.028*sin(5.2*t+detune*100)
            a += sum(sin(q*h)*h**-1.45 for h in range(1,8))/2
        a *= .87+.12*sin(.65*t)
    elif kind == 'horn':
        attack, release = .084, .21
        q = p+.06*np.exp(-32*t)+.02*sin(4.5*t)
        a = sum((sin(q*h)+sin(q*h*1.003))*np.exp(-h*t*.17)/h**.95 for h in range(1,9))*.54
        a = np.tanh(a*1.18)
    elif kind == 'reed':
        attack, release = .07, .15
        q = p+.04*sin(4.8*t)*np.minimum(1,t*3)+.12*np.exp(-27*t)
        a = sin(q)+.22*sin(3*q)+.09*sin(4*q)+.046*noise(len(t),1000,3100)
    elif kind == 'bell':
        a = sum(sin(p*k)*np.exp(-t*d)*v for k,d,v in [(1,2,1),(2.003,3,.45),(3.98,6,.17),(6.35,10,.07)])
    elif kind == 'pluck':
        attack = .003
        a = (sin(p)+.4*sin(p*2.005)*np.exp(-5*t)+.26*sin(3*p)+.15*sin(4.12*p))*np.exp(-6*t)
    elif kind == 'bass':
        a = (sin(p)+.43*sin(2*p)+.22*sin(3*p)*np.exp(-3*t))*np.exp(-t*1.55)
    elif kind == 'drum':
        attack = .002
        q = p-.56*np.exp(-44*t)
        a = (sin(q)+.47*sin(q*1.51)+.24*sin(q*2.04))*np.exp(-5.7*t)
        a += .37*noise(len(t),180,1900)*np.exp(-39*t)
    elif kind == 'snare':
        attack = .002
        a = (noise(len(t),500,5400)*.65+sin(p)*np.exp(-17*t))*np.exp(-13*t)
    else:
        a = noise(len(t),4500,10000)*np.exp(-6*t/duration)
    return a*np.clip(t/attack,0,1)*np.clip((duration-t)/release,0,1)

chords = dict(d=[38,50,53,57,64], b=[34,50,53,57,62], c=[36,48,52,55,62],
              g=[31,50,55,58,65], a=[33,49,52,55,64], f=[41,48,53,57,64],
              e=[39,51,55,58,63], s=[33,50,52,57,64])
# O chamado de quatro notas reaparece nos metais do chefe.
theme = [[(0,69,1.5),(1.5,74,.5),(2,77,1),(3,76,.75)],
         [(0,74,2.4),(3,69,.5),(3.5,70,.5)],[(0,72,1),(1,69,1.5),(3,65,.8)],
         [(.5,67,.5),(1,69,1),(2,64,1.6)],[(0,70,1),(1,69,.5),(1.5,67,1),(3,62,.75)],
         [(0,65,1.5),(2,69,1.5)],[(0,70,1.5),(1.5,74,1),(3,72,.8)],
         [(0,69,1.8),(2.5,64,.5),(3,73,.8)]]
bridge = [[(0,77,2),(2,76,.5),(2.5,74,1)],[(0,79,1.5),(2,76,1.5)],
          [(0,77,1),(1,72,1),(2,69,1.5)],[(0,74,2.7)],
          [(0,70,1),(1,74,1),(2,79,1),(3,77,1)],[(0,76,1.5),(2,72,1.5)],
          [(0,74,1),(1,69,1),(2,64,1)],[(0,73,2.5)]]

def compose(boss):
    beat = 60/(144 if boss else 96)
    parts = ['dbfcgdba','dbfcgdba','bcfdgcsa','dedebgsa','bcfdgcsa','dbfcgdba'] if boss else ['dbfcgdba','dbfcgdba','bcfdgcsa','dbfcgdba']
    mix = np.zeros((round(beat*32*len(parts)*SR),2))
    cache = {}
    def play(at, kind, pitch, length, gain, pan=0):
        key = (kind,pitch,length)
        if key not in cache:
            cache[key] = voice(kind,pitch,length*beat)
        sound = cache[key][:,None]*gain*rng.uniform(.93,1.04)*np.sqrt([1-pan,1+pan])
        start = round((at*beat+rng.uniform(-.006,.006))*SR)%len(mix)
        n = min(len(sound),len(mix)-start)
        mix[start:start+n] += sound[:n]
        mix[:len(sound)-n] += sound[n:]
    for part, progression in enumerate(parts):
        for j, name in enumerate(progression):
            bar = (8*part+j)*4
            bass,*ch = chords[name]
            for i,n in enumerate(ch):
                play(bar-.09,'bow',n,4.4,.058 if boss else .069,[-.6,.5,-.32,.72][i])
            play(bar,'bass',bass,2.2,.32)
            play(bar+2.5,'bass',bass+(0 if boss else 7),1.45,.23)
            if boss:
                for k in ([0,1.5,2,3.5] if j%2==0 else [0,.75,2.5,3]):
                    play(bar+k,'drum',35 if k in [0,2] else 43,1.65,.45 if k==0 else .29)
                for k in [1,3]:
                    play(bar+k,'snare',50,.83,.19,.16)
                if j in [3,7]:
                    for k in range(4):
                        play(bar+3+k*.25,'drum',48-k*3,.95,.16+.04*k,-.42+k*.23)
                for k,i in enumerate([0,0,1,0,2,0,1,2] if j%2==0 else [0,1,0,2,1,0,2,1]):
                    play(bar+k*.5,'bow',ch[i]-(12 if i==0 else 0),.49,.195 if k%3==0 else .125,-.34)
                    if part!=3:
                        play(bar+k*.5,'air',0,.43,.046 if k%2 else .027,.53)
                if part in [1,4,5]:
                    for k in [0,1.5,3]:
                        play(bar+k,'horn',bass+12,1.05,.16,-.2)
                if j%4==0:
                    play(bar,'air',0,4.6,.145,-.32)
            else:
                for k,i in enumerate([0,2,3,1,2,0,3,2]):
                    if k in [2,5] or (part==0 and k%2):
                        continue
                    play(bar+k*.5,'pluck',ch[i]+12,1.3,.12+.035*(k==0),-.37)
                for k in [0,1.5,3]:
                    play(bar+k,'drum',38 if k==0 else 48,1.1,.20 if k==0 else .105,.2)
                if part!=0:
                    for k in [0.5,1.25,1.75,2.5,3.5]:
                        play(bar+k,'air',0,.48,.048,.52)
                if j%2:
                    for k in range(3):
                        play(bar+2.5+k*.5,'bell',ch[k]+24,3,.049,.58)
            if part==3 and boss:
                play(bar,'horn',bass+12,3.6,.29)
                play(bar+2,'horn',ch[1],1.7,.2)
            elif part or boss or j>=4:
                for k,n,d in (bridge if part in [2,4] else theme)[j]:
                    if boss:
                        play(bar+k,'horn',n-12,d+.29,.275,.07)
                        if part in [1,2,5]:
                            play(bar+k,'bow',n,d+.28,.108,.41)
                    else:
                        play(bar+k,'reed' if part in [1,2] else 'bell',n,d+.38 if part in [1,2] else 3,.156,.13)
    finalizar(mix,beat,'coroa_de_ferro' if boss else 'sob_as_raizes',.19 if boss else .16)

def finalizar(mix,beat,name,nivel):
    # Reflexões em estéreo com caudas circulares para a emenda do loop.
    room = np.zeros_like(mix)
    for i in range(2):
        t = np.arange(SR*2)/SR
        impulse = rng.normal(size=len(t))*np.exp(-4*t)*np.clip((t-.026)*100,0,1)
        impulse /= np.linalg.norm(impulse)
        room[:,i] = np.fft.irfft(np.fft.rfft(mix[:,i])*np.fft.rfft(impulse,n=len(mix)))
    mix += room*.25+np.roll(mix[:,::-1],round(SR*beat*.75),axis=0)*.115
    mix = .9*np.tanh((mix-mix.mean(axis=0))*nivel/mix.std())
    print(name,len(mix)/SR,20*np.log10(mix.std()),np.max(abs(mix)))
    with wave.open(str(OUT/(name+'.wav')),'wb') as out:
        out.setparams((2,2,SR,0,'NONE',''))
        out.writeframes((mix*32767).astype('<i2').tobytes())

def combate():
    # Seis frases em 4/4. Acentos 3+3+2 sobre o pulso dos tambores.
    beat = 60/128
    mix = np.zeros((round(48*4*beat*SR),2))
    cache = {}
    sorte = np.random.default_rng(917)
    def tocar(k,tipo,n,d,v,pan=0):
        chave = (tipo,n,d)
        if chave not in cache:
            cache[chave] = voice(tipo,n,d*beat)
        a = cache[chave][:,None]*v*sorte.uniform(.94,1.04)*np.sqrt([1-pan,1+pan])
        pos = round(((bar+k)*beat+sorte.uniform(-.004,.004))*SR)%len(mix)
        corte = min(len(a),len(mix)-pos)
        mix[pos:pos+corte] += a[:corte]
        mix[:len(a)-corte] += a[corte:]
    # Motivo ascendente e resposta curta dos sopros.
    chamada = [
        [(0,62,.7),(.75,65,.6),(1.5,69,1.2),(3,74,.8)],
        [(0,72,.65),(.75,70,.65),(1.5,69,.8),(2.5,65,1.2)],
        [(.5,67,.5),(1,69,.5),(1.5,72,1.1),(3,76,.75)],
        [(0,77,1.4),(1.5,76,.6),(2.25,74,1.3)],
        [(0,67,.6),(.75,70,.6),(1.5,74,.8),(2.5,77,1.)],
        [(0,76,.7),(.75,74,.65),(1.5,69,1.7)],
        [(0,70,1.),(1.5,65,.7),(2.25,62,.7),(3,65,.7)],
        [(0,64,1.),(1.5,61,1.),(3,69,.45),(3.5,73,.45)]]
    for bloco,prog in enumerate(['dbcdgdba','dbcdgdba','bcfdgcsa','ddbbggsa','bcfdgcsa','dbcdgdba']):
        for j,letra in enumerate(prog):
            bar = 32*bloco+4*j
            grave,*ac = chords[letra]
            for k in (0,1.5,3):
                tocar(k,'drum',36 if k==0 else 43,1.35,.43 if k==0 else .29)
                tocar(k,'bass',grave+(7 if k==3 and j%2 else 0),1.05,.29)
            for k in (1,3):
                tocar(k,'snare',53,.72,.145,.19)
            for i in range(8):
                forte = i in (0,3,6)
                nota = ac[([0,2,1,0,2,3,1,2] if j%2 else [0,1,2,0,3,2,1,2])[i]]
                tocar(i*.5,'bow',nota,.48,.2 if forte else .118,-.36)
                tocar(i*.5+.02,'air',0,.42,.041 if i%2 else .019,.49)
                if i%2 or bloco in (1,5):
                    tocar(i*.5,'pluck',nota+12,.73,.094,.42)
            if j%4==3:
                for i in range(4):
                    tocar(3+.25*i,'drum',52-i*3,.74,.12+i*.04,.45-.25*i)
            if j==0:
                tocar(0,'air',0,3.6,.11,-.28)
            if bloco in (1,2,4,5):
                for i,n in enumerate(ac[:3]):
                    tocar(0,'bow',n,4.1,.064,(i-1)*.63)
            if bloco==3 or (bloco==0 and j<4):
                for k in (0,1.5):
                    tocar(k,'horn',grave+12,.96,.17)
                for k in (2.5,3.25):
                    tocar(k,'bell',ac[2]+12,1.9,.075,.23)
            else:
                for k,n,d in (bridge if bloco in (2,4) else chamada)[j]:
                    tocar(k,'reed',n,d+.15,.18,.08)
                    if bloco in (4,5):
                        tocar(k,'horn',n-12,d+.15,.149,-.13)
    finalizar(mix,beat,'pulso_da_colonia',.18)

if __name__ == '__main__':
    compose(False)
    compose(True)
    combate()
