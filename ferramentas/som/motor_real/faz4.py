from vozes import *; import pickle
rng=np.random.default_rng(3); T=nome('Toyota_Rally*'); O=[(.5,.5),(1,1),(1.5,.5),(2,.9),(3,.8),(4,.6)]
def s(a,b,lo=26,hi=260): x,ts,r=segue(T,a,b,4,ordens=O,fmin=lo,fmax=hi); return x,ts,r
on=[s(29.6,34,26,110),s(35.3,38.5,40,115),s(40.6,42.2,40,120),s(45,46.6,40,120),s(48.6,52.6,40,120),s(78.2,82,26,140),s(83.4,85.5),s(86.3,88.4),s(89.1,91.2),s(91.9,95.9),s(131,134.3,26,150),s(135.3,137),s(138,139.8),s(140.7,142.4),s(143.2,144.8)]
off=[s(82.1,82.75),s(85.55,86.1),s(88.48,88.95),s(91.28,91.7),s(134.4,134.95),s(96.3,99.9),s(129.05,130,26,120)]
S=nome('Skoda*'); idle=[segue(S,20,34,4,ordens=[(.5,.5),(1,1),(1.5,.5),(2,.9),(3,.8),(4,.6)],fmin=27.9,fmax=32)]
if __name__=='__main__':
    for nm,L in(('on',on),('off',off),('idle',idle)):
        for x,ts,r in L:
            y=reto(x,ts,r); k=len(y)//CIC; M=plano(y)[:k*CIC].reshape(k,CIC); print(nm,round(r[0]),round(r[-1]),'ciclos',k,'repete',round(np.mean([corr(M[i],M[i+1]) for i in range(k-1)]),2))
    lent=float(np.median(idle[0][2])); print('lenta',lent)
    CEN=[int(lent),1500,2050,2700,3400,4100,4800,5500,6300]
    Son,i1=faixas(on+idle,CEN,120,rng); Sof,i2=faixas(off+idle,CEN,120,rng,larg=1.13); print('on',*i1,sep='\n  '); print('off',*i2,sep='\n  '); completa(Son,Sof); pickle.dump((Son,Sof),open('quatro.pkl','wb'))
