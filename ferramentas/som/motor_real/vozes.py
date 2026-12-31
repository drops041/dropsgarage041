"""monta as faixas de giro de cada motor a partir de puxadas de verdade. Cada faixa: volta sem emenda de N ciclos inteiros, na nota
base (60 disparos/s pra 4 cil), com a explosão do mesmo cilindro sempre no mesmo lugar -> duas faixas vizinhas somam sem brigar."""
import numpy as np,json,os,glob
from giro import *
from scipy.signal import butter,sosfiltfilt
BASE=1800.0                      # giro em que as faixas são guardadas
CIC=int(SR*120/BASE)             # amostras por ciclo do motor (2 voltas do virabrequim) = 2940
def nome(p): return [g.split('/')[-1][:-4] for g in glob.glob('mono/'+p)][0]
def segue(n,t0,t1,cil,guia=None,folga=.055,ordens=None,fmin=20,fmax=440,escala=1.0,oref=1):
    """devolve (x, ts, rpm). f = disparos/s = rpm/120*cil. escala: nota seguida / disparo"""
    x=ler(n,t0,t1); g=[(a-t0,b*escala) for a,b in guia] if guia else None
    ts,f,q=trilha(x,fmin*escala,fmax*escala,ordens,guia=g,folga=folga); f=refina(x,ts,f,oref); f=refina(x,ts,f,oref); return x,ts,f/escala*120/cil
def reto(x,ts,rpm):
    """estica pra o giro ficar parado em BASE"""
    y=sosfiltfilt(butter(4,28,'high',fs=SR,output='sos'),x); t=np.arange(len(y))/SR; r=np.interp(t,ts,rpm); fase=np.cumsum(r)/BASE
    nf=np.arange(0,fase[-1]-2); tt=np.interp(nf,fase,np.arange(len(y)))
    q=r.mean()/BASE
    if q<1: pass
    else: pass
    if BASE/r.mean()>1: y=sosfiltfilt(butter(8,min(.95,.95*r.mean()/BASE),output='sos'),y)
    i=np.clip(np.floor(tt).astype(int),1,len(y)-3); a=tt-np.floor(tt); p0,p1,p2,p3=y[i-1],y[i],y[i+1],y[i+2]
    return p1+.5*a*(p2-p0+a*(2*p0-5*p1+4*p2-p3+a*(3*(p1-p2)+p3-p0)))
def plano(y,hz=3.0):
    e=np.sqrt(np.maximum(sosfiltfilt(butter(2,hz,fs=SR,output='sos'),y**2),np.mean(y**2)*.05)); return y/e
def medio(y):
    k=len(y)//CIC; return y[:k*CIC].reshape(k,CIC).mean(0)
def corr(a,b): return float(np.dot(a,b)/np.sqrt(np.dot(a,a)*np.dot(b,b)+1e-12))
def baixo(c,h=60):                                          # só os harmônicos graves, pra acertar o ciclo
    F=np.fft.rfft(c); F[h:]=0; F[0]=0; return np.fft.irfft(F,CIC)
def alinha(c,ref):
    k=np.fft.irfft(np.fft.rfft(baixo(c))*np.conj(np.fft.rfft(baixo(ref))),CIC); return int(np.argmax(k))
def limpa(y,forca=.75,vz=5):
    """separa o que se repete a cada ciclo (motor) do resto. Do resto só fica o que pulsa junto com as explosões; vento e asfalto,
    que são iguais o tempo todo, saem"""
    k=len(y)//CIC
    if k<3: return y
    M=y[:k*CIC].reshape(k,CIC); vz=min(vz,k if k%2 else k-1); w=np.hanning(vz+2)[1:-1]
    H=np.array([np.average(M[max(0,i-vz//2):i+vz//2+1],0,weights=w[max(0,vz//2-i):vz//2+min(k-i,vz//2+1)]) for i in range(k)])
    R=M-H; g=sosfiltfilt(butter(2,900,'high',fs=SR,output='sos'),R.ravel()).reshape(k,CIC)       # grave que não repete: vento puro
    e=(g**2).mean(0); n=147; e=np.convolve(np.concatenate([e[-n:],e,e[:n]]),np.hanning(n)/np.hanning(n).sum(),'same')[n:-n]; p=np.percentile(e,25)
    return (H+g*np.sqrt(np.clip(e-p,0,None)/(e+1e-12))*forca).ravel()
def trava(y,alvo,liso=6,H=420):
    """cada harmônico passa a bater na mesma fase da referência, o tempo todo: emenda e troca de faixa não cancelam nada"""
    k=len(y)//CIC; y=y[:k*CIC]; A=np.fft.rfft(y.reshape(k,CIC),axis=1)[:,:H]; w=np.hanning(liso+2)[1:-1]
    S=np.array([np.convolve(np.pad(A[:,h],(liso,liso),'reflect' if k>liso else 'edge'),w,'same')[liso:-liso] for h in range(H)]).T
    D=np.angle(alvo[:H][None,:]*np.conj(S)); D[:,0]=0; E=np.exp(1j*D)
    p=np.concatenate([y[:CIC][::-1]*0,y,np.zeros(CIC)]); out=np.zeros(len(p)); jan=np.hanning(2*CIC+1)[:-1]; hs=np.arange(CIC+1)/2
    for i in range(k+1):
        a=E[max(i-1,0)]; b=E[min(i,k-1)]; e=a+b; e/=np.abs(e)+1e-9; F=np.fft.rfft(p[i*CIC:(i+2)*CIC]*jan)
        idx=np.minimum(np.round(hs).astype(int),H-1); F*=np.where(hs<H,e[idx],1); out[i*CIC:(i+2)*CIC]+=np.fft.irfft(F,2*CIC)
    z=out[CIC:CIC+k*CIC]; z[:CIC//2]=z[:CIC//2]; return z
def amps(y):
    k=len(y)//CIC; F=np.abs(np.fft.rfft(y[:k*CIC]*np.hanning(k*CIC))); H=400; b=np.arange(1,H); 
    return np.array([np.sqrt((F[max(0,int((h-.4)*k)):int((h+.4)*k)+1]**2).sum()) for h in b])/k
def iguala(y,ref):
    """mesma força em cada harmônico que o trecho principal: a emenda não muda de timbre"""
    a=amps(y); g=np.clip(ref/(a+1e-9),10**(-10/20),10**(10/20)); g[60:]=np.convolve(np.pad(g,4,'edge'),np.ones(9)/9,'valid')[60:]
    F=np.fft.rfft(y); f=np.fft.rfftfreq(len(y),1/SR)/(SR/CIC); return np.fft.irfft(F*np.interp(f,np.arange(1,len(g)+1),g),len(y))
def volta(peds,N,rng,ref=None,forca=.75):
    """peds = pedaços já esticados. Junta pedaços longos com passagem de 3 ciclos, em círculo"""
    P=[]; 
    for y in peds:
        y=plano(y); 
        if len(y)<4.2*CIC: continue
        c=medio(y); 
        if ref is None: ref=c
        k=alinha(c,ref); y=y[k:]; y=limpa(y,forca)
        k=len(y)//CIC
        if k>=3 and np.mean([corr(baixo(y[i*CIC:(i+1)*CIC]),baixo(y[(i+1)*CIC:(i+2)*CIC])) for i in range(k-1)])>.6: P.append(y)
    if not P: return None,ref,0
    P.sort(key=lambda a:-len(a)); tot=N; cx=3 if len(P[0])>=12*CIC else 1; rf=amps(P[0]) if len(P[0])>=8*CIC else np.exp(np.mean([np.log(amps(p)+1e-9) for p in P],0)); P=[plano(iguala(p,rf)) for p in P]; al=np.fft.rfft(REF[0] if REF else medio(P[0])); REF or REF.append(medio(P[0])); P=[trava(p,al)[CIC:-CIC] if len(p)>6*CIC else trava(p,al) for p in P]; P=[p for p in P if len(p)//CIC>cx+1] or P; out=np.zeros(N*CIC); pos=0; j=0; usos=[]; ini=[0]*len(P)
    while pos<tot:
        y=P[j%len(P)]; cab=len(y)//CIC-cx; L=min(cab,tot-pos)
        if 0<tot-pos-L<5 and L>9: L-=5
        if L<1:
            j+=1; assert j<999; continue
        n=(L+cx)*CIC; r=np.sin(np.linspace(0,np.pi/2,cx*CIC))**2; w=np.ones(n); w[:cx*CIC]=np.sqrt(r) if 0 else r; w[-cx*CIC:]=1-r
        s=0 if len(y)//CIC-cx<=L else rng.integers(0,len(y)//CIC-cx-L+1)
        out[(pos*CIC+np.arange(n))%(N*CIC)]+=y[s*CIC:s*CIC+n]*w; usos.append(L); pos+=L; j+=1
    return plano3(out),ref,len(usos)
def plano3(y):
    z=np.concatenate([y,y,y]); return plano(z,1.5)[len(y):2*len(y)]
REF=[]                                                      # o ciclo que serve de fase pra voz inteira
def faixas(fontes,centros,N,rng,larg=1.10,forca=.75,maxp=8):
    """fontes = [(x,ts,rpm)], centros = giros. Sai {giro: volta}"""
    S={}; ref=None; info=[]
    ordem=sorted(centros,key=lambda c:abs(np.log(c/3000)))
    med={}
    for c in ordem:
        peds=[]
        for x,ts,rpm in fontes:
            lg=larg if c>2000 else larg*1.09; ok=(rpm>c/lg)&(rpm<c*lg); i=0
            while i<len(ok):
                if ok[i]:
                    j=i
                    while j<len(ok) and ok[j]: j+=1
                    if (j-i)*.01>.16:
                        a,b=int(ts[i]*SR),int(ts[j-1]*SR); peds.append((abs(np.log(rpm[i:j].mean()/c)),reto(x[a:b],ts[i:j]-ts[i],rpm[i:j])))
                    i=j
                else: i+=1
        peds=[p for _,p in sorted(peds,key=lambda q:-len(q[1])+q[0]*SR*2)[:maxp]]
        viz=min(med,key=lambda k:abs(np.log(k/c))) if med else None
        y,_,n=volta(peds,N,rng,med.get(viz),forca)
        if y is None: info.append((c,'sem trecho')); continue
        m=medio(y); med[c]=m; S[c]=y; M=y.reshape(N,CIC); rep=np.mean([corr(M[i],M[(i+1)%N]) for i in range(N)]); info.append((c,len(peds),n,round(rep,2),round(corr(baixo(m),baixo(med[viz])),2) if viz else 1))
    return S,sorted(info)

def completa(Son,Sof):
    """faltou uma faixa sem o pé: usa a com o pé, abafada"""
    for c in Son:
        if c not in Sof: z=np.concatenate([Son[c]]*3); n=len(Son[c]); Sof[c]=plano3(sosfiltfilt(butter(1,700*BASE/max(c,900),fs=SR,output='sos'),z)[n:2*n]); print('completei off',c)
    for c in list(Sof):
        if c not in Son: Son[c]=Sof[c]; print('completei on',c)
