import numpy as np, cv2
rng=np.random.default_rng(7)
def ruido(n,cel,oit=5,sem=0):
    r=np.random.default_rng(sem); s=np.zeros((n,n),np.float32); a=1.0; t=0
    for o in range(oit):
        c=cel*2**o
        if c>n: break
        g=r.random((c,c)).astype(np.float32); g=np.tile(g,(3,3)); g=cv2.resize(g,(3*n,3*n),interpolation=cv2.INTER_CUBIC)[n:2*n,n:2*n]
        s+=a*g; t+=a; a*=0.55
    s/=t; return (s-s.min())/(s.max()-s.min())
def normal(h,f):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*f; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*f
    n=np.dstack([-dx,dy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True); return ((n*.5+.5)*255).astype(np.uint8)[:,:,::-1]
def salva(p,rgb,q=92): cv2.imwrite(p,np.clip(rgb,0,255).astype(np.uint8)[:,:,::-1] if rgb.ndim==3 else np.clip(rgb,0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,q])
# ---- tijolo de 6 furos (19x29 deitado, 9 cm de lado aparente nao: parede mostra 29 x 19) : 1,24 x 1,26 m
N=1024; W,H=1.24,1.26; col=4; lin=6
Y,X=np.mgrid[0:N,0:N].astype(np.float32); x=X/N*W; y=Y/N*H
bw,bh=W/col,H/lin; fila=np.floor(y/bh).astype(int); xo=x+(fila%2)*bw/2; ci=(np.floor(xo/bw).astype(int))%col
g1,g2,g3=ruido(N,6,6,1),ruido(N,24,5,2),ruido(N,128,3,3)
wx=(g2-.5)*.012; wy=(g1-.5)*.012
u=np.mod(xo+wx,bw); v=np.mod(y+wy,bh); d=np.minimum(np.minimum(u,bw-u),np.minimum(v,bh-v))
junta=0.0085+0.006*(g1-.5); m=np.clip((d-junta)/0.0035,0,1)          # 1 = tijolo
r=np.random.default_rng(5); tom=r.normal(0,1,(lin,col,3)); T=tom[fila%lin,ci]
base=np.array([196,104,66],np.float32)
cor=base*(1+0.10*T[:,:,:1])+np.array([10,12,10])*T[:,:,1:2]
est=0.5+0.5*np.cos(v/bh*2*np.pi*13)                                     # estrias da extrusao
cor=cor*(0.86+0.10*est[...,None]+0.12*(g3[...,None]-.5)+0.18*(g2[...,None]-.5))
esm=np.clip((ruido(N,9,6,11)-.62)*6,0,1)*np.clip(1-(d-junta)/0.05,0,1)  # massa que escorreu na cara do tijolo
arg=np.array([150,143,130],np.float32)*(0.85+0.35*g3[...,None])*(0.9+.2*g1[...,None])
mm=(m*(1-0.75*esm))[...,None]; rgb=cor*mm+arg*(1-mm)
salva('tijolo_baiano_diff.jpg',rgb)
h=m*0.7+est*0.05*m+g3*0.06+(1-m)*g2*0.25+esm*0.12
cv2.imwrite('tijolo_baiano_nor.jpg',normal(cv2.GaussianBlur(h,(3,3),0),5.0),[cv2.IMWRITE_JPEG_QUALITY,92])
ao=np.clip(0.55+0.45*cv2.GaussianBlur(m,(0,0),4),0,1); salva('tijolo_baiano_arm.jpg',np.dstack([ao*255,(0.86+0.1*g3)*255,0*ao]))
# ---- chapa frisada (portao): 8 frisos por metro, 1 m
N=512; X=np.mgrid[0:N,0:N][1]/N; p=np.mod(X*10,1.0); h=np.clip(np.minimum(p,1-p)/0.12,0,1); h=h*h*(3-2*h)
cv2.imwrite('frisado_nor.jpg',normal(np.float32(h),9.0),[cv2.IMWRITE_JPEG_QUALITY,94])
g=ruido(N,8,5,21); salva('frisado_diff.jpg',np.dstack([(0.62+0.38*h)*(0.92+0.12*g)*235]*3)); salva('frisado_arm.jpg',np.dstack([(0.6+0.4*h)*255,(0.45+0.25*g)*255,0*g]))
# ---- mapa de sujeira: R manchas grandes, G escorrido, B grao/lodo
N=1024; R=ruido(N,5,7,31); 
s=np.random.default_rng(33).random((8,170)).astype(np.float32); s=np.tile(s,(3,3)); s=cv2.resize(s,(3*N,3*N),interpolation=cv2.INTER_CUBIC)[N:2*N,N:2*N]
s2=np.random.default_rng(34).random((4,40)).astype(np.float32); s2=np.tile(s2,(3,3)); s2=cv2.resize(s2,(3*N,3*N),interpolation=cv2.INTER_CUBIC)[N:2*N,N:2*N]
G=np.clip(s*0.55+s2*0.6-0.32,0,1); B=ruido(N,22,6,35)
cv2.imwrite('sujeira.png',(np.dstack([B,G,R])*255).astype(np.uint8))
# ---- ladrilho hidraulico da calcada (bege/marrom), 0,8 m = 4x4 pecas de 20 cm
N=1024; Y,X=np.mgrid[0:N,0:N].astype(np.float32)/N*4; i,jx=np.floor(Y).astype(int),np.floor(X).astype(int); u,v=X-jx,Y-i
par=((i//1+jx//1)%2); g=ruido(N,16,6,41); g4=ruido(N,5,5,42)
cl=np.array([186,164,132],np.float32); es=np.array([128,96,72],np.float32); f=np.clip(par[...,None]*1.0,0,1)
cor=(cl*(1-f)+es*f)*(0.78+0.4*g[...,None])*(0.85+0.3*g4[...,None]); dd=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); mm=np.clip((dd-.018)/.012,0,1)
cor=cor*mm[...,None]+np.array([120,112,100],np.float32)*(1-mm[...,None]); salva('ladrilho_diff.jpg',cor)
cv2.imwrite('ladrilho_nor.jpg',normal(mm*.5+g*.12,5.0),[cv2.IMWRITE_JPEG_QUALITY,92]); salva('ladrilho_arm.jpg',np.dstack([(0.6+0.4*mm)*255,(0.42+0.3*g)*255,0*g]))
