"""Alisa letras em relevo na lata: ajusta uma superfície lisa pela borda do retângulo e puxa os vértices de dentro pra ela."""
from carro import *
def alisar(c, v, r, mat, prof=.03, ring=14, grau=3, tol=.0012, ver=True, eixo=2, dentro_prof=None):
    c.render(v); x0,y0,x1,y1=r
    zp=c.P[c.F[np.unique(c.ID[y0:y1,x0:x1][c.ID[y0:y1,x0:x1]>=0])]].reshape(-1,3)[:,eixo]; zm=np.median(zp)
    prs=[i for i,p in enumerate(c.pr) if re.search(mat, (c.mats[p['mat']].get('name','') if p['mat'] is not None else '')+'|'+p['nome'].split('/')[-1])]
    fq=np.isin(c.PI,prs)&c.vivo; vs=np.unique(c.F[fq])
    p,z=c.proj(c.P[vs]); P=c.P[vs]
    # só o que está na casca de fora: perto da superfície vista
    zi=np.clip(p.astype(int),0,[c.W-1,c.H-1])
    ok=(z>0)&(np.abs(P[:,eixo]-zm)<.07)&(p[:,0]>x0-ring*3)&(p[:,0]<x1+ring*3)&(p[:,1]>y0-ring*3)&(p[:,1]<y1+ring*3)
    den=ok&(p[:,0]>=x0)&(p[:,0]<=x1)&(p[:,1]>=y0)&(p[:,1]<=y1)
    an=ok&~den&(p[:,0]>x0-ring)&(p[:,0]<x1+ring)&(p[:,1]>y0-ring)&(p[:,1]<y1+ring)
    outros=[k for k in range(3) if k!=eixo]; A=P[:,outros[0]]; B=P[:,outros[1]]; Z=P[:,eixo]
    a0,b0=A[den].mean(),B[den].mean()
    base=lambda a,b:np.stack([(a-a0)**i*(b-b0)**j for i in range(grau+1) for j in range(grau+1-i)],1)
    # tira do anel o que for de outra camada (lado de dentro da lata): fica com a de fora
    s=-1 if c.cam[eixo]<zm else 1            # de que lado olha
    fora=lambda q:Z[q]*s
    use=an.copy()
    for t in range(14):
        k=np.linalg.lstsq(base(A[use],B[use]),Z[use],rcond=None)[0]; res=Z-base(A,B)@k
        lim=max(tol,2.2*np.median(np.abs(res[use]))) if t<5 else tol
        use=(an if t<3 else ok)&(np.abs(res)<lim)
    alvo=base(A,B)@k; d=Z-alvo; m=den&(np.abs(d)<prof)
    if ver: print(c.id,v,'relevo: anel',use.sum(),'dentro',den.sum(),'puxa',m.sum(),'altura do relevo %.1f..%.1f mm'%(d[m].min()*1e3,d[m].max()*1e3),'erro anel %.2f mm'%(np.abs(d[use]).mean()*1e3),np.histogram(d[den]*1e3,bins=[-40,-20,-12,-8,-5,-3,-1,1,3,5,8,12,20,40])[0])
    c.P[vs[m],eixo]=alvo[m]
    # normal da superfície ajustada
    e=1e-3; aa,bb=A[m],B[m]; da=(base(aa+e,bb)-base(aa-e,bb))@k/(2*e); db=(base(aa,bb+e)-base(aa,bb-e))@k/(2*e)
    N=np.zeros((m.sum(),3)); N[:,outros[0]]=-da; N[:,outros[1]]=-db; N[:,eixo]=1; N*=s; N/=np.linalg.norm(N,axis=1)[:,None]
    if not hasattr(c,'novaN'): c.novaN={}
    for vi,n in zip(vs[m],N): c.novaN[int(vi)]=n
    return vs[m]

def tampar(c, v, r, mat, prox=.07, eixo=2):
    """fecha um furo da lata (o miolo do emblema): leque de triângulos na borda aberta do furo, na mesma peça"""
    c.render(v); x0,y0,x1,y1=r
    prs=[i for i,p in enumerate(c.pr) if re.search(mat, (c.mats[p['mat']].get('name','') if p['mat'] is not None else '')+'|'+p['nome'].split('/')[-1])]
    for i in prs:
        q=np.where((c.PI==i)&c.vivo)[0]; F=c.F[q]
        vu=np.unique(F); ch=np.round(c.P[vu]/2e-4).astype(int); _,inv=np.unique(ch,axis=0,return_inverse=True); mp=dict(zip(vu.tolist(),inv.ravel().tolist()))
        W=np.vectorize(mp.get)(F); E=np.concatenate([W[:,[0,1]],W[:,[1,2]],W[:,[2,0]]]); G=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]])
        k=np.sort(E,1); _,ii,ct=np.unique(k,axis=0,return_index=True,return_counts=True); b=ii[ct==1]
        p,z=c.proj(c.P[G[b]].reshape(-1,3)); dentro=((p[:,0]>x0)&(p[:,0]<x1)&(p[:,1]>y0)&(p[:,1]<y1)).reshape(-1,2).all(1)
        e=G[b][dentro]; w=E[b][dentro]
        if len(e)<4: continue
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
        n=W.max()+1; _,lab=connected_components(coo_matrix((np.ones(len(w)),(w[:,0],w[:,1])),(n,n)),False); l=lab[w[:,0]]
        for g in np.unique(l):
            ee=e[l==g]; P=c.P[ee.ravel()]; ww=w[l==g]; fechado=(np.unique(ww,return_counts=True)[1]==2).all()
            print(c.id,'furo:',c.pr[i]['nome'].split('/')[-1],len(ee),'arestas',('fechado' if fechado else 'aberto'),'z %.3f..%.3f'%(P[:,eixo].min(),P[:,eixo].max()),'tam',np.round(np.ptp(P,0),3))
            if fechado: yield i,ee
