from final import *
CV={'s10':(1,.75),'golfgti':(1,.72),'saveiro':(1,.75),'onix':(-1,.45)}
def cv(cid,c,x=0,d=1.6,dy=.0,fov=16):
    s,y=CV[cid]; z=c.hi[2] if s>0 else c.lo[2]; return dict(cam=[x,y+dy,z+s*d],alvo=[x,y,z],W=800,H=500,fov=fov)
if __name__=='__main__':
    P=[]
    for cid,r in (('s10',(150,150,650,350)),('golfgti',(250,130,550,370)),('saveiro',(250,100,550,300)),('onix',(200,150,600,450))):
        c=Carro(cid); v=cv(cid,c); im=c.render(**v); P.append(im)
        s,g=c.no_rect(r,3); print(cid,'SOLTOS',len(s)); [print('   ',x) for x in c.desc(s)]
        print('  GRANDES'); [print('   ',c.desc(q)[0]) for q in g if len(q)>5][:0]
        for q in sorted(g,key=len,reverse=True)[:12]: 
            p=c.P[c.F[q]].reshape(-1,3); print('   ',c.desc(q)[0][:90],'x',np.round([p[:,0].min(),p[:,0].max()],3),'y',np.round([p[:,1].min(),p[:,1].max()],3),'z',np.round([p[:,2].min(),p[:,2].max()],3))
    o=Image.new('RGB',(1600,1000))
    for i,im in enumerate(P): o.paste(im,((i%2)*800,i//2*500))
    o.save(SAIDA+'q.jpg',quality=90)
