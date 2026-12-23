from camadas import *
from simular import mix
import pickle
from scipy.signal import butter,sosfilt,sosfiltfilt
rng=np.random.default_rng(8); A='/home/claude/dropsgarage041/audio/motor/'
D=14.56; NN=int(D*SR); L=np.zeros(NN); Rr=np.zeros(NN)
sr,m=wavfile.read('mus.wav'); m=m[:NN].astype(float)/32768
def le(f): s,x=wavfile.read(f); return x.astype(float)/32768
res=pickle.load(open('voltas.pkl','rb')); nt={k:v[1] for k,v in res.items()}
ON={k:le(A+f'on_{k}.wav') for k in res}; OF={k:le(A+f'off_{k}.wav') for k in res}
def poe(x,t,g=1.0,pan=0.0):
    i=int(t*SR); x=np.asarray(x); 
    if np.isscalar(pan): pan=np.full(len(x),pan)
    a=max(0,-i); b=min(len(x),NN-i)
    if b<=a: return
    s=x[a:b]*g; p=(np.clip(pan[a:b],-1,1)+1)*np.pi/4; L[i+a:i+b]+=s*np.cos(p)*1.25; Rr[i+a:i+b]+=s*np.sin(p)*1.25
def env(n,a,r): e=np.ones(n); a=int(a*SR); r=int(r*SR); e[:a]=np.linspace(0,1,a); e[-r:]*=np.linspace(1,0,r); return e
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,a,o=2): return sosfilt(butter(o,a,fs=SR,output='sos'),x)
def ruido(t): return rng.normal(0,1,int(t*SR))
def ronco(rp,gas=1.0): return mix(np.asarray(rp,float),1,ON if gas>.5 else OF,nt)
def rampa(*p):
    ts=[a for a,_ in p]; n=int(ts[-1]*SR); return np.interp(np.arange(n)/SR,ts,[b for _,b in p])
# 1-2) silêncio, vento, chave e o motor pega junto com o farol (1,97 s); sobe o giro até a batida
poe(lp(ruido(3.0),420)*env(int(3*SR),.8,.6),0,.10)
poe(le(A+'partida.wav')*env(int(len(le(A+'partida.wav'))),.01,.5),1.40,.85)
g=ronco(rampa((0,1500),(.25,2600),(.62,5600),(.70,5900))); poe(g*env(len(g),.25,.05),2.40,.55)
n=int(.95*SR); r=ruido(.95)[:n]; t=np.linspace(0,1,n); poe(sum(bp(r,f,f*1.9)*np.clip(1-abs(t*4-i),0,1) for i,f in enumerate([400,900,2000,4200,7000]))*t**2,2.12,.55)
# 3) passa rasgando: distância e efeito doppler de verdade
T=1.73; tt=np.arange(int(T*SR))/SR; x=-17+10.7*tt+5*tt**2; d=np.sqrt((9-x)**2+2.4**2+.4); vr=np.gradient(d,1/SR); dop=343/(343+vr)
rp=np.interp(tt,[0,.78,.86,1.73],[4200,6900,4900,6700])*dop; g=ronco(rp)*np.clip(3.6/d,0,1.35)**1.05; poe(g*env(len(g),.01,.03),3.07,1.0,np.clip((x-9)/9,-.7,.8))
w=bp(ruido(T),250,2600)[:len(tt)]*np.clip(2.6/d,0,1)**2; poe(w,3.07,.55,np.clip((x-9)/6,-.8,.8)); poe(le(A+'estouro2.wav'),3.07+.80,.35,-.2)
# 4) colado na roda
rp=rampa((0,4700),(1.0,6900),(1.05,6900)); g=ronco(rp); poe(g*env(len(g),.01,.02),4.80,.85,.15); poe(lp(ruido(1.05),1500)*env(int(1.05*SR),.02,.03),4.80,.30,-.2); poe(le(A+'espirro.wav'),5.74,.75,.25); poe(le(A+'estouro1.wav'),5.80,.45,.2)
# 5) pistola: gatilho + leque de ar
s=ruido(1.62); s=bp(s,2400,9500)*.8+bp(s,900,1500)*.25; t=np.arange(len(s))/SR; s*=(1+.12*np.sin(2*np.pi*23*t))*env(len(s),.05,.12)*(0.75+.25*np.cos(2*np.pi*t/1.7)); poe(s,5.90,.34,np.interp(t,[0,.85,1.6],[.35,-.25,.3]))
# 6) roda voa, encaixa e a chave de impacto aperta
n=int(.5*SR); t=np.linspace(0,1,n); poe(bp(ruido(.5),300,2400)[:n]*np.sin(t*np.pi)**2*t,7.60,.75,np.linspace(.8,0,n))
def tum(f0,f1,dur,q): t=np.arange(int(dur*SR))/SR; return np.sin(2*np.pi*(f1*t+(f0-f1)*q*(1-np.exp(-t/q))))*np.exp(-t*3.2/dur)*np.minimum(t/.002,1)
poe(tum(190,70,.28,.03)+bp(ruido(.28),1200,5200)*np.exp(-np.arange(int(.28*SR))/SR*38)*.5,8.08,.85)
im=le('fs/466716.wav'); e=np.sqrt(sosfiltfilt(butter(2,12,fs=SR,output='sos'),im**2).clip(0)); k=int(np.argmax(e>.35*e.max())); im=im[k:k+int(.44*SR)]; poe(im/np.abs(im).max()*env(len(im),.005,.06),8.15,.55,.1)
# 7) solta o ar e soca no chão
a=le('suspensao.wav'); a=a[:int(1.0*SR)]; poe(a/np.abs(a).max()*env(len(a),.02,.35),8.68,.55,-.1); poe(tum(130,42,.55,.05),9.17,.95); poe(tum(120,38,.6,.05),9.47,1.0)
rs=le('raspada.wav'); rs=rs[int(.4*SR):int(.75*SR)]; poe(rs/np.abs(rs).max()*env(len(rs),.01,.15),9.46,.28); g=ronco(rampa((0,1000),(.7,950)),0); poe(g*env(len(g),.2,.05),9.6,.6)
# 8) o rolê: três motores
for (c,p,of) in [(1.0,0,0),(1.13,-.6,.07),(.88,.6,.13)]:
    rp=rampa((0,4300*c),(1.05,6500*c)); g=ronco(rp); poe(g*env(len(g),.02,.02),10.31+of*0,.6 if p==0 else .32,p)
poe(le(A+'espirro.wav'),11.30,.7,-.3)
# 9) impacto da logo e da frase
poe(tum(150,34,1.6,.09),11.36,1.15); poe(bp(ruido(1.8),700,8000)*np.exp(-np.arange(int(1.8*SR))/SR*3.4),11.36,.32); poe(le(A+'estouro3.wav'),11.36,.5)
poe(tum(140,40,.8,.06),13.08,.7); poe(le(A+'estouro1.wav'),13.08,.3)
fx=np.stack([L,Rr],1); fx=np.tanh(fx*.62)/.62*.62
mus=m*1.05; fi=np.ones(NN); k=int(.35*SR); fi[:k]=np.linspace(0,1,k); k=int(.55*SR); fi[-k:]=np.cos(np.linspace(0,np.pi/2,k))
y=(mus+fx*.78)*fi[:,None]; y=np.tanh(y*1.05); y/=np.abs(y).max()/.97
wavfile.write('/tmp/filme/trilha.wav',SR,(y*32767).astype(np.int16))
def rms(z,a,b): return round(float(np.sqrt((z[int(a*SR):int(b*SR)]**2).mean())),3)
for a,b in zip([0,1.55,3.07,4.8,5.85,7.56,8.6,10.31,11.36],[1.55,3.07,4.8,5.85,7.56,8.6,10.31,11.36,14.5]): print('%.2f musica %.3f sons %.3f'%(a,rms(mus,a,b),rms(fx*.78,a,b)))
