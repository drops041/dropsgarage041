"""Ronco em camadas: pega trechos de gravações reais (CC0), estica cada um pra mesma nota (60 disparos por segundo)
e monta voltas de 4 s sem emenda. No jogo todas tocam juntas (AudioStreamSynchronized) e o giro só muda o pitch_scale
e o volume de cada camada."""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfiltfilt,sosfilt
SR=44100; FB=60.0; N=int(SR*4)     # 240 disparos
def ler(f):
    sr,x=wavfile.read(f); x=x.astype(float)/32768; return x-x.mean()
def seguir(x,guia,harm=(1,2,3,4)):
    """refina a nota: guia = [(t,f),...] lido do espectrograma"""
    g=np.array(guia); t0,t1=g[0,0],g[-1,0]; hop=0.02; win=int(0.11*SR); w=np.hanning(win); ts=np.arange(t0,t1+1e-6,hop); fs=[]
    ant=None
    for t in ts:
        f0=np.interp(t,g[:,0],g[:,1]); i=int(t*SR)-win//2; s=x[max(i,0):max(i,0)+win]
        s=np.pad(s,(0,win-len(s)))*w; n=np.arange(win)/SR
        cand=f0*np.linspace(0.92,1.08,65); e=[]
        for f in cand: e.append(sum(np.abs(np.dot(s,np.exp(-2j*np.pi*f*h*n)))/ (h**0.3) for h in harm))
        e=np.array(e); 
        if ant is not None: e*=np.exp(-((cand/ant-1)/0.03)**2)
        k=np.argmax(e); ant=cand[k]; fs.append(cand[k])
    fs=np.array(fs); ker=np.hanning(9); ker/=ker.sum(); fs=np.convolve(np.pad(fs,4,'edge'),ker,'valid')
    return ts,fs
def esticar(x,ts,fs,comb=1.0):
    """deixa a nota parada em FB (comb = quantas vezes a nota lida é maior que o disparo)"""
    t=np.arange(int(ts[0]*SR),int(ts[-1]*SR))/SR; f=np.interp(t,ts,fs)/comb; fase=np.cumsum(f)/SR
    nf=np.arange(0,fase[-1],FB/SR); tt=np.interp(nf,fase,t)*SR
    # antialias quando comprime (nota baixa -> alta)
    r=FB/f.mean()
    y=x if r<=1 else sosfiltfilt(butter(6,min(0.95,0.95/r),output='sos'),x)
    i=np.floor(tt).astype(int); a=tt-i; i=np.clip(i,1,len(y)-3)
    p0,p1,p2,p3=y[i-1],y[i],y[i+1],y[i+2]
    return p1+0.5*a*(p2-p0+a*(2*p0-5*p1+4*p2-p3+a*(3*(p1-p2)+p3-p0)))
def volta(ys,disp_ciclo,rng,ciclos=(5,9)):
    """volta de 4 s por grãos: pedaços de alguns ciclos do motor, emendados em fase, em círculo"""
    c=int(round(disp_ciclo*SR/FB)); zs=[]
    ref=None
    for y in ys:
        env=np.sqrt(sosfiltfilt(butter(2,6,fs=SR,output='sos'),y**2).clip(1e-9)); y=y/env
        # acerta a fase deste trecho com o primeiro (o pico da explosão no mesmo lugar)
        med=np.mean([y[i*c:(i+1)*c] for i in range(len(y)//c)],0)
        if ref is None: ref=med
        else:
            k=int(np.argmax(np.fft.irfft(np.fft.rfft(med)*np.conj(np.fft.rfft(ref)),c))); y=y[k:]
        zs.append(y)
    out=np.zeros(N); peso=np.zeros(N); tot=int(round(N/c)); cx=int(1.0*c); pos=0; ult=(-1,-99)
    while pos<tot:
        ops=[]
        for zi,y in enumerate(zs):
            cab=len(y)//c-1
            if cab<2: continue
            for s in range(cab-1):
                L=min(rng.integers(*ciclos),cab-s,tot-pos)
                if L<min(2,tot-pos): continue
                n=L*c+cx
                if s*c+n>len(y): continue
                d=pos*c; idx=(d+np.arange(cx))%N
                cor=np.dot(out[idx],y[s*c:s*c+cx])/cx if pos>0 else 0
                rep=0.6 if (zi,s)==ult or (zi==ult[0] and abs(s-ult[1])<=1) else 0
                ops.append((cor-rep+rng.normal(0,0.12)+0.03*L,zi,s,L))
        _,zi,s,L=max(ops); y=zs[zi]; n=L*c+cx; ult=(zi,s+L)
        w=np.ones(n); r=np.sin(np.linspace(0,np.pi/2,cx))**2; w[:cx]=r; w[-cx:]=1-r
        idx=(pos*c+np.arange(n))%N; out[idx]+=y[s*c:s*c+n]*w; peso[idx]+=w; pos+=L
    return out/np.maximum(peso,0.5)
def alvo(y,db): return y/np.sqrt((y**2).mean())*10**(db/20)
