"""Generate original cartoon cat sounds (no recordings, no network)."""
import math, random, struct, wave
from pathlib import Path
RATE=24000
OUT=Path(__file__).parent
rng=random.Random(817)
def export(name, duration, fn, peak=.72):
    n=int(RATE*duration)
    values=[fn(i/RATE, i/n) for i in range(n)]
    maximum=max(abs(x) for x in values) or 1
    data=bytearray()
    for i,x in enumerate(values):
        fade=min(1,i/(RATE*.018),(n-1-i)/(RATE*.055))
        data.extend(struct.pack('<h',int(max(-1,min(1,x/maximum*peak*fade))*32767)))
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setparams((1,2,RATE,0,'NONE','not compressed'))
        w.writeframes(data)
def voice(name,duration,start,end,arc,formant=1050,peak=.65):
    phase=0.0
    def sample(t,u):
        nonlocal phase
        pitch=start+(end-start)*u+arc*math.sin(math.pi*u)+10*math.sin(2*math.pi*7*t)
        phase+=2*math.pi*pitch/RATE
        center=formant*(1-.42*u)
        # Harmonic formants and slight breath noise for a vowel-like meow.
        harmonic=sum(math.sin(phase*h)*(.12/h+.65*math.exp(-((pitch*h-center)/430)**2)/h+.23*math.exp(-((pitch*h-2200)/600)**2)/h) for h in range(1,12))
        env=math.sin(math.pi*u)**.7
        return env*(harmonic+.025*rng.uniform(-1,1))
    export(name,duration,sample,peak)
voice('meow',.56,470,285,180,1150)
voice('greeting',.48,430,390,230,1250,.55)
voice('pickup',.24,510,470,250,1450,.48)
voice('annoyed',.43,290,175,70,850,.50)
def purr(t,u):
    pulse=(.52+.48*math.sin(2*math.pi*26*t))**2
    breath=.65+.35*math.sin(2*math.pi*1.2*t)
    return pulse*breath*(math.sin(2*math.pi*54*t)+.45*math.sin(2*math.pi*108*t)+.3*rng.uniform(-1,1))
export('purr',1.7,purr,.48)
def land(t,u):
    return math.exp(-t*22)*(math.sin(2*math.pi*(170*t-110*t*t))+.33*math.sin(2*math.pi*245*t)+.14*rng.uniform(-1,1))
export('landing',.24,land,.44)
def snore(t,u):
    inhale=math.sin(math.pi*u)**2
    phase=2*math.pi*(106*t+4*math.sin(t*5))
    return inhale*(.5*math.sin(phase)+.28*math.sin(2*phase)+.1*rng.uniform(-1,1))*(.7+.3*math.sin(2*math.pi*18*t))
export('snore',1.1,snore,.29)
