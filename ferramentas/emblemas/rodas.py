from gravar import *; from capz import vc
R={'aco15':(140,140,320,320),'sfn':(170,110,290,345),'tsi':(140,135,330,330),'r557':(195,145,265,325)}
if __name__=='__main__':
    P=[]; os.makedirs(SAIDA+'nrodas',exist_ok=True)
    for w,r in R.items():
        e=Ed.__new__(Ed); c=Carro('roda',RAIZ+'modelos/rodas/%s.glb'%w); e.c=c; e.N0=len(c.P); e.toc=set(); e.pos=set(); e.uv=set(); e.ex={}; o=0; e.off=[]
        for p in c.pr: e.off.append(o); o+=len(p['pw'])
        v=dict(W=460,H=460,**vc(c)); c.render(**v); s,g=c.no_rect(r,3)
        print(w,'soltos',len(s),c.desc(s)[:3],'| grandes',[c.desc(q)[0] for q in g if len(q)>5][:4]); xm=c.P[c.F[s]].reshape(-1,3)[:,0].max() if len(s) else 0; n=e.soltos(v,[r],passes=2)
        if w=='tsi':      # tampa lisa no lugar do miolo que saiu
            i=int(c.PI[s[0]]); k=36; a=np.arange(k)*2*np.pi/k; src=np.full(2*k+1,c.F[s[0]][0]); rr=.122
            Pn=np.vstack([np.c_[np.full(k,xm-.012),rr*np.cos(a),rr*np.sin(a)],np.c_[np.full(k,xm-.002),.8*rr*np.cos(a),.8*rr*np.sin(a)],[[xm+.004,0,0]]])
            nv=e.novos(i,src,P=Pn); e.pos.add(i); c.novaN={}
            for j in range(k): c.novaN[int(nv[j])]=np.array([.8,.6*np.cos(a[j]),.6*np.sin(a[j])]); c.novaN[int(nv[k+j])]=np.array([.98,.2*np.cos(a[j]),.2*np.sin(a[j])])
            c.novaN[int(nv[-1])]=np.array([1.,0,0]); T=[]
            for j in range(k):
                q=(j+1)%k; T+=[[nv[j],nv[q],nv[k+q]],[nv[j],nv[k+q],nv[k+j]],[nv[k+j],nv[k+q],nv[-1]]]
            e.novos_tri(i,T)
        P.append(c.render(**v)); e.salvar(SAIDA+'nrodas/%s.glb'%w)
    P=[Carro('roda',SAIDA+'nrodas/%s.glb'%w).render(W=460,H=460,**vc(Carro('roda',SAIDA+'nrodas/%s.glb'%w))) for w in R]
    o=Image.new('RGB',(460*4,460))
    for i,im in enumerate(P): o.paste(im,((i%4)*460,0))
    o.save(SAIDA+'cp.jpg',quality=88)
