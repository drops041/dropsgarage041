"""segunda passada (em cima dos carros já gravados): tampa do Golfo, barra da S10, meia-lua da G6, placa e letreiro do Onix"""
from sobras_ver import *
def disco(e, src, cen, r, prof=.004, k=40, n=(0,0,1.)):
    c=e.c; i=int(c.PI[src]); v0=c.F[src][0]; a=np.arange(k)*2*np.pi/k; s=1 if n[2]>0 else -1
    P=np.vstack([np.c_[cen[0]+r*np.cos(a),cen[1]+r*np.sin(a),np.full(k,cen[2]-s*prof)],np.c_[cen[0]+.8*r*np.cos(a),cen[1]+.8*r*np.sin(a),np.full(k,cen[2])],[[cen[0],cen[1],cen[2]+s*prof*.6]]])
    nv=e.novos(i,np.full(2*k+1,v0),P=P); e.pos.add(i); c.novaN=getattr(c,'novaN',{})
    for j in range(k): c.novaN[int(nv[j])]=np.array([.5*np.cos(a[j]),.5*np.sin(a[j]),s*.85]); c.novaN[int(nv[k+j])]=np.array([.15*np.cos(a[j]),.15*np.sin(a[j]),s])
    c.novaN[int(nv[-1])]=np.array([0,0,float(s)]); T=[]
    for j in range(k):
        q=(j+1)%k; T+=[[nv[j],nv[q],nv[k+q]],[nv[j],nv[k+q],nv[k+j]],[nv[k+j],nv[k+q],nv[-1]]]
    if s<0: T=[[x,z,y] for x,y,z in T]
    e.novos_tri(i,T)
def barra(e, src, x0, x1, y0, y1, zc, curv, k=30, dobra=.004, fim=None):
    """tira lisa por cima da barra, acompanhando a curva da frente: zc no meio, zc-curv nas pontas"""
    c=e.c; i=int(c.PI[src]); v0=c.F[src][0]; xs=np.linspace(x0,x1,k+1); xm=max(abs(x0),abs(x1)); z=zc-curv*(xs/xm)**2
    t=np.clip((np.abs(xs)/xm-.35)/.6,0,1); t=t*t*(3-2*t); fim=fim or (y0,y1); A=y0+(fim[0]-y0)*t; B=y1+(fim[1]-y1)*t; P=np.vstack([np.c_[xs,y,z+d] for y,d in ((A,-.02),(A+dobra,0),(B-dobra,0),(B,-.02))]); nv=e.novos(i,np.full(len(P),v0),P=P); e.pos.add(i); c.novaN=getattr(c,'novaN',{}); w=k+1
    for a,ny in enumerate((-.8,-.15,.15,.8)):
        for j in range(w): c.novaN[int(nv[a*w+j])]=np.array([2*curv*xs[j]/xm**2,ny,1.])
    e.novos_tri(i,[t for a in range(3) for j in range(k) for t in ([nv[a*w+j],nv[a*w+j+1],nv[(a+1)*w+j+1]],[nv[a*w+j],nv[(a+1)*w+j+1],nv[(a+1)*w+j]])])
def golfgti():
    e=Ed('golfgti'); c=e.c; c.render(**cv('golfgti',c)); _,g=c.no_rect((250,130,550,370),3); q=max((x for x in g if c.PI[x[0]]==[i for i,p in enumerate(c.pr) if p['nome'].endswith('m0')][0]),key=len)
    p=c.P[c.F[q]].reshape(-1,3); print('aro',p.min(0),p.max(0)); cy=(p[:,1].min()+p[:,1].max())/2; perto=p[np.hypot(p[:,0],p[:,1]-cy)<.066]; print('borda de dentro',len(perto),perto[:,2].min() if len(perto) else 0,perto[:,2].max() if len(perto) else 0)
    disco(e,q[0],[0,cy+.0,perto[:,2].max()-.004 if len(perto) else p[:,2].max()-.02],.072); return e
def s10():
    e=Ed('s10'); c=e.c; c.render(**cv('s10',c)); s,g=c.no_rect((150,150,650,350),3); print(c.desc(s)); src=s[0]; b=[q for q in g if c.desc(q)[0].startswith('Object_4')]; p=np.vstack([c.P[c.F[q]].reshape(-1,3) for q in b]); print(p.min(0),p.max(0))
    for y in (.735,.77): 
        m=p[abs(p[:,1]-y)<.02]; print(np.round(m[m[:,0].argsort()][::6],3).tolist())
    e.apagar(s); barra(e,src,-.354,.354,.716,.794,2.387,.037,fim=(.731,.777)); return e
def saveiro():
    e=Ed('saveiro'); c=e.c; c.render(**cv('saveiro',c)); _,g=c.no_rect((250,230,550,300),3)
    for q in sorted(g,key=len,reverse=True)[:6]: print(c.desc(q))
    q=np.where((c.PI==c.PI[max(g,key=len)[0]])&c.vivo)[0]; P=c.P[c.F[q]]; m=(np.abs(P[:,:,0]).max(1)<.075)&(P[:,:,1].min(1)>.66)&(P[:,:,2].min(1)>2.15); print('perto',m.sum()); c.render(**cv('saveiro',c)); t=np.unique(c.ID[262:288,345:455]); t=t[t>=0]; t=t[c.PI[t]==c.PI[q[0]]]; p=c.P[c.F[t]]; ok=(np.abs(p[:,:,0]).max(1)<.09)&(p[:,:,1].max(1)>.70); print('meia-lua',ok.sum(),len(t),[ (np.round(x.min(0),3).tolist(),np.round(x.max(0),3).tolist()) for x in p]); e.apagar(t[ok]); tapa_meia_lua(e); return e
def tapa_meia_lua(e):
    """fecha o recorte redondo do capô com a própria lataria"""
    c=e.c; i=[k for k,p in enumerate(c.pr) if p['nome'].endswith('PAINT_q')][0]; q=np.where(c.PI==i)[0]; v=np.unique(c.F[q]); P=c.P[v]; v0=v[np.linalg.norm(P-[0,.73,2.21],axis=1).argmin()]
    B=np.array([[-.047,.7135,2.2175],[-.036,.7215,2.2165],[-.027,.7265,2.2155],[-.012,.7295,2.212],[0,.7305,2.2105],[.012,.7295,2.212],[.027,.7265,2.2155],[.036,.7215,2.2165],[.047,.7135,2.2175]]); F=np.c_[B[:,0],np.full(9,.7135),np.full(9,2.2225)]; F[0]=B[0]+[0,-.0005,0]; F[-1]=B[-1]+[0,-.0005,0]
    nv=e.novos(i,np.full(18,v0),P=np.vstack([B,F])); e.pos.add(i); c.novaN=getattr(c,'novaN',{})
    for j in range(9): c.novaN[int(nv[j])]=np.array([0,.8,.6]); c.novaN[int(nv[9+j])]=np.array([0,.55,.83])
    e.novos_tri(i,[t for j in range(8) for t in ([nv[9+j],nv[10+j],nv[1+j]],[nv[9+j],nv[1+j],nv[j]])])
def onix():
    e=Ed('onix'); c=e.c; g=c.g
    for m in g.j['materials']:
        if m.get('name')=='frontbump.4': m['pbrMetallicRoughness'].pop('baseColorTexture',None); m['pbrMetallicRoughness'].update(baseColorFactor=[.82,.82,.82,1.],roughnessFactor=.6)
    i=[k for k,p in enumerate(c.pr) if p['nome'].endswith('frontbump.1_0')][0]; q=np.where(c.PI==i)[0]; p=c.P[c.F[q]]; print('vidro',p.reshape(-1,3).min(0),p.reshape(-1,3).max(0)); e.apagar(q[(p[:,:,2].max(1)<-2.2)&(np.abs(p[:,:,0]).max(1)<.3)]); print('letras',(~c.vivo).sum()); return e
if __name__=='__main__':
    os.makedirs(SAIDA+'sob',exist_ok=True); P=[]
    for f in (golfgti,s10,saveiro,onix):
        e=f(); a=SAIDA+'sob/%s.glb'%e.c.id; e.salvar(a)
        if '--gravar' in sys.argv: __import__('shutil').copy(a,RAIZ+'modelos/carros/%s.glb'%e.c.id)
        c=Carro(e.c.id,a); P.append(c.render(**cv(e.c.id,c,x=.12,dy=.12)))
    o=Image.new('RGB',(1600,1000))
    for i,im in enumerate(P): o.paste(im,((i%2)*800,i//2*500))
    o.save(SAIDA+'q.jpg',quality=90)
