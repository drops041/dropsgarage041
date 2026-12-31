from vozes import *; import pickle
rng=np.random.default_rng(3); D=nome('Datsun_240Z_t8*'); O=[(.5,.35),(1,1.1),(1.5,.3),(2,.9),(3,.7),(1/3,.2),(2/3,.2)]
s=lambda a,b,lo=36,hi=330: segue(D,a,b,6,ordens=O,fmin=lo,fmax=hi)
on=[s(*q) for q in[(28,33.9),(36,37.7),(39.8,46.9),(49.6,54),(56.1,58.7),(100.5,105.2),(107,111.5),(113,116.4),(132,134.1),(140.3,142.9),(161.6,167.2),(168.7,169.9),(171.9,175.2),(184.7,188.2)]]
off=[s(*q) for q in[(176,178.2),(188.6,190.8),(170.2,171.4),(135.2,138.5),(37.85,38.6),(54.1,54.7),(167.35,168.1),(105.4,106.2),(191.3,192.2)]]
idle=[s(158.1,160.7,40,66),s(2,3,34,66)]
if __name__=='__main__':
    for nm,L in(('on',on),('off',off),('idle',idle)):
        for x,ts,r in L:
            y=reto(x,ts,r); k=len(y)//CIC; M=plano(y)[:k*CIC].reshape(k,CIC); print(nm,round(r[0]),round(r[-1]),'ciclos',k,'repete',round(np.mean([corr(M[i],M[i+1]) for i in range(k-1)]),2))
    CEN=[1050,1400,1800,2200,2700,3200,3800,4300]
    Son,i1=faixas(on+idle[:1],CEN,120,rng); Sof,i2=faixas(off+idle[:1],CEN,120,rng,larg=1.13); print('on',*i1,sep='\n  '); print('off',*i2,sep='\n  '); completa(Son,Sof); pickle.dump((Son,Sof),open('seis.pkl','wb'))
