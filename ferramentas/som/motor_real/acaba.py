"""dá corpo de escape: satura um tico (cria os médios que caixa pequena toca) e puxa o timbre pro alvo, sem mexer na fase"""
import pickle,numpy as np,sys
from scipy.signal import butter
SR=44100; BASE=1800.; N0=90; CIC=2940
OIT=np.array([45,90,180,360,720,1440,2880,5760,11000.])
ALVO={ # dB por oitava, [lenta, corte], com o pé
 'quatro':([-9,-3,-6,-10,-14,-19,-26,-34,-44],[-24,-9,-4,-5,-7,-10.5,-16,-23,-31]),
 'v8':([-7,-2,-6,-11,-17,-24,-32,-40,-50],[-18,-7,-4,-4.5,-7,-12,-18,-26,-34]),
 'seis':([-8,-2.5,-6,-10,-15,-21,-28,-36,-46],[-20,-7,-4,-5,-7,-10.5,-16,-23,-31]),
 'diesel':([-9,-6,-7,-7,-9,-13,-18,-24,-32],[-20,-7,-5,-6,-8,-12,-17,-23,-31])}
BR={'quatro':.42,'v8':.40,'seis':.42,'diesel':.10}
def aw(f): f=np.maximum(f,1.); r=12194**2*f**4/((f*f+20.6**2)*np.sqrt((f*f+107.7**2)*(f*f+737.9**2))*(f*f+12194**2)); return r*1.2589
def faz(v,puxa=.62):
    On,Of=pickle.load(open(v+'.pkl','rb')); C=sorted(On); lo,hi=np.log(C[0]),np.log(C[-1]); out=({},{})
    for q,S in enumerate((On,Of)):
        for c in C:
            y=S[c]; n=len(y); u=(np.log(c)-lo)/(hi-lo)
            # volta menor: 90 ciclos, emenda de 3 ciclos na mesma fase
            a=y[:(N0+3)*CIC].copy(); w=np.sin(np.linspace(0,np.pi/2,3*CIC))**2; a[:3*CIC]=a[:3*CIC]*w+a[N0*CIC:]*(1-w); y=a[:N0*CIC]; n=len(y)
            y=y/np.sqrt((y**2).mean()); f=np.fft.rfftfreq(n,1/SR)*c/BASE; bot=lambda a,lo_,hi_: np.fft.irfft(np.fft.rfft(a)*(1/(1+(np.maximum(f,1)/hi_)**6))*(1/(1+(lo_/np.maximum(f,1))**4)),n)
            # brilho feito do próprio motor: aperta a parte de 100 a 900 Hz e usa só os harmônicos novos (sincronizados, sem chiado)
            m=bot(y,100,900); m/=np.sqrt((m**2).mean()); z=np.tanh(m*(1.3+1.4*u)+.35)-np.tanh(.35); z=bot(z,650,5200); z/=np.sqrt((z**2).mean())+1e-9
            y=y+z*BR[v]*(.35+.65*u)*(1 if q==0 else .35); y-=y.mean()
            F=np.fft.rfft(y); P=np.abs(F)**2
            al=np.array(ALVO[v][0])*(1-u)+np.array(ALVO[v][1])*u
            if q: al=al-np.array([-2,-2,0,1.5,2,3,4.5,6,8])
            e=np.array([10*np.log10(P[(f>=o/1.414)&(f<o*1.414)].sum()+1e-9) for o in OIT]); e-=10*np.log10(np.sum(10**(e/10))); al=al-10*np.log10(np.sum(10**(al/10)))
            g=np.clip((al-e)*puxa,-10,6); g[OIT>2000]=np.minimum(g[OIT>2000],2.0); G=np.interp(np.log(np.maximum(f,20)),np.log(OIT),g); F*=10**(G/20); F[f<30]=0
            lim=min(SR/2*c/BASE*.98,15000) ; F[f>lim]=0
            loud=np.sqrt((np.abs(F)**2*aw(f)**2).sum()*2)/n; F/=loud; out[q][c]=np.fft.irfft(F,n)
    return out
if __name__=='__main__':
    from simula import *
    for v in sys.argv[1:]:
        o=faz(v); pickle.dump(o,open(v+'_f.pkl','wb')); pk=max(np.abs(a).max() for S in o for a in S.values()); print(v,'pico',round(pk,1),{c:round(np.sqrt((a**2).mean()),2) for c,a in o[0].items()})
