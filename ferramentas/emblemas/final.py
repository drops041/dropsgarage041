from gravar import *; import shutil
def m(cid,x,fov=50,dy=-.30,dz=0,ay=-.62):
    c=CARROS[cid]; t=TETO[cid]; z=c['axF']-(1.35 if c.get('picape') else 1.5)+dz; return dict(cam=[x,t+dy,z],alvo=[x,t+ay,z+.75],W=800,H=500,fov=fov)
a,t=CARROS,TETO
CAM={'lexusnx':dict(cam=[.15,t['lexusnx']-.38,a['lexusnx']['axF']-1.5],alvo=[.37,t['lexusnx']-.68,a['lexusnx']['axF']-.85],W=800,H=500,fov=34),
 'versa':dict(cam=[.37,t['versa']-.33,a['versa']['axF']-1.45],alvo=[.37,t['versa']-.55,a['versa']['axF']-.85],W=800,H=500,fov=25),
 'golfgti':dict(cam=[.37,t['golfgti']-.33,a['golfgti']['axF']-1.5],alvo=[.37,t['golfgti']-.62,a['golfgti']['axF']-.85],W=800,H=500,fov=30)}
CL=[(572,406,633,480),dict(grau=2,tol=.002,prof=.03,ring=10)]
def fazer(cid):
    e=Ed(cid); c=e.c; tot=0
    for v,rs in marcas.M.get(cid,{}).items(): tot+=e.soltos(v,rs)
    if cid in marcas.VOL: tot+=e.soltos(dict(W=1200,H=1080,**vista_volante(c)),[tuple(3*x for x in r) for r in marcas.VOL[cid]])
    if cid=='onix':
        tot+=e.soltos(m('onix',.37,dz=.35),[(345,412,460,462)])
        e.cor_lisa('T',(485,405,717,460),(235,235,235),'frontbump.4',folga=20)
    if cid=='lexusnx':
        tot+=e.soltos(CAM[cid],[(330,140,406,200)]); e.cor_lisa(m(cid,0,dz=.35),(280,245,565,475),(8,8,14),folga=14)
        for v,r in (('F',(468,368,732,442)),('T',(478,268,722,332))): e.cor_lisa(v,r,(19,19,19),'Textures_A')
    if cid=='hilux':
        e.cor_lisa(m(cid,0),(295,235,465,335),(12,12,14),folga=14)
        for v,r in (('F',(495,335,705,438)),('T',(515,345,690,430))): e.cor_lisa(v,r,(233,234,237))
    if cid=='taigun': e.cor_lisa(m(cid,0),(315,155,485,250),(12,12,14),folga=8)
    if cid=='versa': e.cor_lisa(CAM[cid],(318,278,435,378),(48,48,48),folga=60)
    if cid=='golfgti':
        tot+=e.soltos(CAM[cid],[(405,398,452,418)]); e.pinta(CAM[cid],(400,42,446,58))
    if cid=='astrag':
        for v,r in (('F',(470,478,745,572)),('T',(485,365,717,427))): e.cor_lisa(v,r,(216,223,217),'kennzeichen'); e.cor_lisa(v,r,(22,22,22),'Plastik')
    if cid=='rs6': e.cor_lisa('T',(530,266,670,344),(228,228,228),'ManufacturerPlate')
    if cid=='f150': e.relevo('T',(258,148,918,212),'PANT_HUH',tol=.004)
    if cid=='santacruz': e.relevo('T',(325,283,875,330),'material-x8B2B',grau=5,prof=.012)
    if cid=='clio':
        q=np.where(np.isin(c.PI,[i for i,p in enumerate(c.pr) if p['nome'].split('/')[-1]=='Object_211']))[0]; c.render('F'); vis=np.intersect1d(q,np.unique(c.ID[400:490,560:645])); e.apagar(vis)
        e.furo('F',(560,395,645,490),'PaintPrimary'); e.relevo('F',CL[0],'Object_74$',**CL[1])
    print(cid,'apagou',tot,'triângulos; mexeu em',len(e.toc),'peças'); return e
if __name__=='__main__':
    grava='--gravar' in sys.argv; ids=[x for x in sys.argv[1:] if not x.startswith('--')]; ids=ids[0].split(',') if ids else sorted(set(marcas.M)|set(marcas.UV)|set(marcas.VOL))
    P=[]
    for cid in ids:
        e=fazer(cid); arq=SAIDA+'novo/%s.glb'%cid; os.makedirs(SAIDA+'novo',exist_ok=True); e.salvar(arq)
        d=Carro(cid,arq); print('   relido:',len(d.F),'tri; antes',len(Carro(cid).F))
        if grava: shutil.copy(arq,RAIZ+'modelos/carros/%s.glb'%cid)
