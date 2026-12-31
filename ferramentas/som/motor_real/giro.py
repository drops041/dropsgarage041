"""acha o giro do motor em cada instante (Viterbi na soma dos harmônicos) e refina pela fase"""
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft,butter,sosfiltfilt
SR=44100
def ler(n,t0,t1):
    sr,x=wavfile.read('mono/'+n+'.wav',mmap=True); return np.array(x[int(t0*sr):int(t1*sr)],float)
def trilha(x,fmin,fmax,ordens,hop=0.01,win=0.13,guia=None,folga=0.13):
    """f = frequência dos disparos (Hz). ordens = múltiplos do disparo que contam; sub = múltiplos que, se fortes, desmentem"""
    n=int(win*SR); h=int(hop*SR); nf=2**17
    d=8; from scipy.signal import decimate
    y=decimate(x,d,ftype='fir'); s=SR/d; n=int(win*s); h_=hop*s
    ts=np.arange(0,len(x)/SR,hop); w=np.hanning(n); nf=2**14; C=np.geomspace(fmin,fmax,360); E=np.zeros((len(ts),len(C)))
    yy=np.pad(y,(n//2,n//2+4))
    for i,t in enumerate(ts):
        a=int(t*s); g=yy[a:a+n]; 
        if len(g)<n: E[i]=E[i-1]; continue
        S=np.abs(np.fft.rfft(g*w,nf)); S=np.log1p(S/ (np.median(S)+1e-9)); fr=s/nf
        for o,p in ordens: E[i]+=p*np.interp(C*o/fr,np.arange(len(S)),S)
    E=(E-E.mean(1,keepdims=True))/(E.std(1,keepdims=True)+1e-9)
    if guia is not None:
        g=np.interp(ts,[a for a,b in guia],[b for a,b in guia]); E[np.abs(np.log(C[None,:]/g[:,None]))>folga]=-30
    # caminho: até ~6 casas por passo
    K=6; B=E[0].copy(); P=np.zeros(E.shape,int)
    for i in range(1,len(ts)):
        M=np.full((2*K+1,len(C)),-1e9)
        for k in range(-K,K+1):
            q=np.roll(B,k)-0.06*abs(k)
            if k>0: q[:k]=-1e9
            elif k<0: q[k:]=-1e9
            M[k+K]=q
        j=M.argmax(0); P[i]=np.arange(len(C))-(j-K); B=M.max(0)+E[i]
    c=[int(B.argmax())]
    for i in range(len(ts)-1,0,-1): c.append(int(P[i][c[-1]]))
    c=np.array(c[::-1]); f=C[c]; k=np.hanning(9); k/=k.sum(); f=np.convolve(np.pad(f,4,'edge'),k,'valid'); return ts,f,E[np.arange(len(ts)),c]
def refina(x,ts,f,ordem=1,voltas=2,bw=0.05):
    """acompanha a fase da ordem mais forte pra o giro ficar exato"""
    for _ in range(voltas):
        t=np.arange(len(x))/SR; fi=np.interp(t,ts,f); ph=2*np.pi*np.cumsum(fi)/SR*ordem
        z=x*np.exp(-1j*ph); b=int(SR*0.05); k=np.hanning(b); k/=k.sum()
        zf=np.convolve(z.real,k,'same')+1j*np.convolve(z.imag,k,'same'); a=np.unwrap(np.angle(zf[::441])); df=np.gradient(a,0.01)/(2*np.pi)/ordem
        df=np.clip(df,-0.04*np.interp(np.arange(len(df))*0.01,ts,f),0.04*np.interp(np.arange(len(df))*0.01,ts,f)); k2=np.hanning(7); k2/=k2.sum(); df=np.convolve(np.pad(df,3,'edge'),k2,'valid')
        f=f+np.interp(ts,np.arange(len(df))*0.01,df)
    return f
