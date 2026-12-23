"""ouvido de mentira: toca uma acelerada de 5 marchas com as camadas, igual o jogo, e desenha"""
import pickle,sys,numpy as np
from camadas import *
from scipy.signal import stft
from PIL import Image,ImageDraw
def mix(rpm,gas,V,notas):
    """rpm e gas por amostra; mistura de potência entre as 2 camadas vizinhas"""
    nomes=sorted(V); R=np.array([notas[n]*30 for n in nomes]); ph=np.cumsum(rpm/30/FB)
    out=np.zeros(len(rpm)); lr=np.log(rpm)
    for k,n in enumerate(nomes):
        x=np.log(R); g=np.zeros(len(rpm))
        if k>0: a=(lr-x[k-1])/(x[k]-x[k-1]); g=np.where((lr<x[k]),np.sin(np.clip(a,0,1)*np.pi/2),g)
        else: g=np.where(lr<x[0],1,g)
        if k<len(nomes)-1: a=(lr-x[k])/(x[k+1]-x[k]); g=np.where(lr>=x[k],np.cos(np.clip(a,0,1)*np.pi/2),g)
        else: g=np.where(lr>=x[k],1,g)
        i=ph%N; j=i.astype(int); f=i-j; v=V[n]; out+=g*(v[j]*(1-f)+v[(j+1)%N]*f)
    return out
if __name__=='__main__':
    res=pickle.load(open('voltas.pkl','rb')); V={k:alvo(v[0],-18) for k,v in res.items()}; nt={k:v[1] for k,v in res.items()}
    rp=[900]*int(1.0*SR); 
    for a,b,t in [(900,7000,2.0),(4200,7000,1.8),(4700,7000,2.2),(5000,7000,2.6)]: rp+=list(np.linspace(a,b,int(t*SR)))+list(np.linspace(b,b*0.66,int(0.12*SR)))
    rp+=list(np.linspace(6500,1200,int(2.5*SR))); rp=np.array(rp)
    y=mix(rp,1,V,nt); wavfile.write('sim.wav',SR,(np.clip(y*2,-1,1)*32767).astype(np.int16))
    n=int(0.09*SR); ff,tt,Z=stft(y,SR,nperseg=n,noverlap=int(n*.85),nfft=3*n); k=ff<1500; S=20*np.log10(np.abs(Z[k])+1e-6); S=np.clip((S-S.max()+60)/60,0,1)
    im=Image.fromarray((S[::-1]*255).astype(np.uint8)).resize((1700,420)); 
    o=Image.new('L',(1700,860)); o.paste(im,(0,0)); k=ff<9000; S=20*np.log10(np.abs(Z[k])+1e-6); S=np.clip((S-S.max()+75)/75,0,1); o.paste(Image.fromarray((S[::-1]*255).astype(np.uint8)).resize((1700,430)),(0,430)); o.save('sim.png')
