from camadas import *
from simular import mix
import pickle,os
from scipy.signal import lfilter
rng=np.random.default_rng(5); out='/home/claude/dropsgarage041/audio/motor'; os.makedirs(out,exist_ok=True)
res=pickle.load(open('voltas.pkl','rb'))
def grava(n,y,pico=0.9):
    y=y/np.abs(y).max()*pico; wavfile.write(f'{out}/{n}.wav',SR,(np.clip(y,-1,1)*32767).astype(np.int16))
def circ(y,f):       # filtro em círculo (sem degrau na emenda)
    n=len(y); return f(np.concatenate([y,y,y]))[n:2*n]
def fase0(y):        # disparo no mesmo ponto em todas as camadas (não some no meio da mistura)
    k=int(round(FB*len(y)/SR)); ph=np.angle(np.fft.rfft(y)[k]); return np.roll(y,int(round(ph/(2*np.pi)*SR/FB)))
def equaliza(y,grave,brilho):
    F=np.fft.rfft(y); f=np.fft.rfftfreq(len(y),1/SR); h=f/FB
    g=1+(10**(grave/20)-1)*np.exp(-((np.log2(np.maximum(h,.05))-0.3)/1.1)**2); g*=1/(1+(0.22/np.maximum(h,1e-3))**6)
    g*=10**(brilho/20*np.clip(np.log2(np.maximum(h,1)/8)/3,0,1)); return np.fft.irfft(F*g,len(y))
nt={}
info=[]
for k in sorted(res):
    y,nota=res[k]; y=fase0(alvo(y,-18)); r=int(k)
    # COM o pé: grave do escape cheio + um tanto de "rasgado"
    on=equaliza(y,5.0 if r<5000 else 7.0,2.0 if r<5000 else 0.0); on=alvo(on,-15); on=np.tanh(on*2.6)/2.6; on=alvo(on,-17)
    # SEM o pé: abafado, com pipoco solto em alguns disparos
    off=circ(y,lambda z:sosfilt(butter(2,FB*9,fs=SR,output='sos'),z)); off=equaliza(off,3.0,0.0); off=alvo(off,-22)
    if r>=2000:
        c=int(SR/FB); 
        for _ in range(16 if r<6000 else 24):
            p=rng.integers(0,240)*c; L=int(c*rng.uniform(1.2,2.4)); t=np.arange(L)/SR
            e=np.exp(-t*rng.uniform(150,260))*rng.uniform(0.15,0.42); est=lfilter([1],[1,-0.86],rng.normal(0,1,L))*0.32*e
            off[(p+np.arange(L))%N]+=est
    for nome,z in(('on',on),('off',off)):
        wavfile.write(f'{out}/{nome}_{k}.wav',SR,(np.clip(z*2.6,-1,1)*32767).astype(np.int16))
    info.append((k,round(nota*30),round(float(np.abs(on).max()*2.6),2),round(float(np.abs(off).max()*2.6),2)))
print(info)
# partida de verdade (Lotus): arranque + primeira subida
L=ler('fs/113205.wav'); p=L[int(.55*SR):int(3.5*SR)].copy(); f=int(.9*SR); p[-f:]*=np.cos(np.linspace(0,np.pi/2,f)); p[:400]*=np.linspace(0,1,400); grava('partida',np.tanh(p/np.abs(p).max()*1.6))
# pneu cantando: volta de 4 s com emenda de 0,6 s
T=ler('fs/71739.wav'); T=sosfiltfilt(butter(3,320,'high',fs=SR,output='sos'),T); a=int(5.2*SR); n=int(4*SR); cx=int(.6*SR); s=T[a:a+n+cx].copy(); w=np.linspace(0,1,cx); s[:cx]=s[:cx]*np.sqrt(w)+s[n:n+cx]*np.sqrt(1-w); grava('pneu',s[:n],.8)
# estouros do escape
B=ler('fs/105351.wav'); A=ler('fs/797835.wav')
for i,(vel,corta) in enumerate([(1.0,.42),(1.35,.3),(0.8,.5)]):
    m=int(corta*SR*vel); z=np.interp(np.arange(0,m,vel),np.arange(len(B)),B); t=np.arange(len(z))/SR; z=z*np.exp(-t*9); z=np.tanh(z/np.abs(z).max()*1.5); grava('estouro%d'%(i+1),z)
# espirro da turbina: sopro + "tututu" da borboleta fechando
n=int(.75*SR); t=np.arange(n)/SR; r=rng.normal(0,1,n); sop=sosfilt(butter(2,[1500,6500],'band',fs=SR,output='sos'),r); gr=sosfilt(butter(2,[500,1600],'band',fs=SR,output='sos'),r)
fl=np.cumsum(np.interp(t,[0,.75],[31,17]))/SR; flu=(0.5+0.5*np.cos(2*np.pi*fl))**2.2
e=np.minimum(t/.012,1)*np.exp(-t*5.2); z=(sop*(.35+.65*flu)+gr*1.5*flu)*e; z[-2000:]*=np.linspace(1,0,2000); grava('espirro',z,.8)
