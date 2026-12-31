from vozes import *; import pickle,sys
def auto(n,cil,trechos,ordens,escala,fmin,fmax,sobe=-60,desce=-250,CEN=None,saida=None,forca=.4,dbmin=None,extra_on=[],extra_off=[]):
    rng=np.random.default_rng(3); on=[];off=[]
    for a,b in trechos:
        x=ler(n,a,b); ts,f,q=trilha(x,fmin*escala,fmax*escala,ordens); f=refina(x,ts,f); f=refina(x,ts,f); r=f/escala*120/cil
        k=np.hanning(31);k/=k.sum(); rs=np.convolve(np.pad(r,15,'edge'),k,'valid'); sl=np.gradient(rs,.01)
        # confere: o ciclo se repete?
        for nome_,ok,L in(('on',sl>sobe,on),('off',sl<desce,off)):
            i=0
            while i<len(ok):
                if ok[i]:
                    j=i
                    while j<len(ok) and ok[j] and (j==i or abs(r[j]/r[j-1]-1)<.03): j+=1
                    if (j-i)>30:
                        s,e=int(ts[i]*SR),int(ts[j-1]*SR); y=reto(x[s:e],ts[i:j]-ts[i],r[i:j]); K=len(y)//CIC
                        if K>4:
                            M=plano(y)[:K*CIC].reshape(K,CIC); rep=np.mean([corr(M[u],M[u+1]) for u in range(K-1)])
                            if rep>.45: L.append((x[s:e],ts[i:j]-ts[i],r[i:j])); print(nome_,'%.1f-%.1f s'%(a+ts[i],a+ts[j-1]),round(r[i]),round(r[j-1]),K,round(rep,2))
                    i=max(j,i+1)
                else: i+=1
    on+=extra_on; off+=extra_off
    Son,i1=faixas(on,CEN,120,rng,forca=forca); Sof,i2=faixas(off,CEN,120,rng,larg=1.13,forca=forca); print('on',*i1,sep='\n  '); print('off',*i2,sep='\n  '); completa(Son,Sof); pickle.dump((Son,Sof),open(saida,'wb'))
if __name__=='__main__':
    n=nome('Porsche*'); OI=[(2,1.0),(1,.4),(3,.3),(4,.4)]
    g=lambda t0,t1,*p: segue(n,t0,t1,6,guia=[(a,b) for a,b in p],ordens=OI,folga=.12,fmin=30,fmax=260,escala=.5,oref=2)
    ex=[segue(n,a,b,6,guia=[(a,q),(b,q)],ordens=[(2,1.0),(1,.3),(3,.5),(4,.6),(5/3,.3),(7/3,.3)],folga=.06,fmin=30,fmax=260,escala=.5,oref=2) for a,b,q in[(2,5.3,52.8),(47,52,54.6),(113,117,58),(218,222,53.6)]]
    sb=[g(8.8,12.4,(8.8,64),(10,100),(12.4,131)),g(61.6,67.6,(61.6,90),(64,96),(67.6,127)),g(122.2,125.7,(122.2,54),(124,112),(125.7,176))]
    for x,ts,r in ex+sb: y=reto(x,ts,r); k=len(y)//CIC; M=plano(y)[:k*CIC].reshape(k,CIC); print('extra',round(r[0]),round(r[-1]),k,round(np.mean([corr(M[i],M[i+1]) for i in range(k-1)]),2))
    auto(n,6,[(1.8,60),(60,120),(120,180),(180,240),(240,300),(300,360),(360,420),(420,476)],[(1/3,.25),(1,1.1),(4/3,.2),(2,1.0),(4,.35)],.5,38,260,CEN=[1080,1750,2200,2800,3400,4000,4700],saida='seis.pkl',extra_on=ex+sb,extra_off=ex)
