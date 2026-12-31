"""grava as faixas prontas em bruto (16 bits) pro Godot empacotar em audio/motor/real/<voz>.res"""
import pickle,numpy as np,json,os
os.makedirs('/tmp/vozes',exist_ok=True); J={}
for v in['quatro','v8','seis','diesel']:
    On,Of=pickle.load(open(v+'_f.pkl','rb')); J[v]=[int(c) for c in sorted(On)]
    for q,S in(('on',On),('off',Of)):
        for c in S:
            y=S[c]; r=np.sqrt((y**2).mean()); y=y*min(1,2.9/r)/1.9*10**(-18/20); L=.92; y=np.where(np.abs(y)>.6,np.sign(y)*(.6+(L-.6)*np.tanh((np.abs(y)-.6)/(L-.6))),y); (y*32767).astype('<i2').tofile(f'/tmp/vozes/{v}_{q}_{int(c)}.raw')
# elétrico: não tem gravação; é apito de engrenagem (uma nota por dente) com um tico de ar
SR=44100; n=2940*45; t=np.arange(n)/SR; g=np.random.default_rng(5); y=np.zeros(n); b=SR/2940
for o,a in((8,.5),(16,1),(24,.35),(48,.55),(72,.16),(96,.22),(144,.07)): y+=a*np.sin(2*np.pi*b*o*t+g.uniform(0,6))*(1+.12*np.sin(2*np.pi*b/9*g.integers(1,5)*t))
y=y/np.sqrt((y**2).mean())*.05
for q,k in(('on',1),('off',.6)): (y*k*32767).astype('<i2').tofile(f'/tmp/vozes/eletrico_{q}_1800.raw')
J['eletrico']=[1800]; json.dump(J,open('/tmp/vozes/vozes.json','w')); print(J)
