import numpy as np
from PIL import Image, ImageFilter
rng=np.random.default_rng(41)
W,H=2048,1024
rua=np.asarray(Image.open('imagens/reflexo/rua.png').convert('RGB')).astype(float)/255
y=(np.arange(H)+.5)/H; el=np.pi/2-y*np.pi
img=np.zeros((H,W,3))
h=np.clip(np.sin(el),0,1)[:,None]
alto=np.array([.012,.018,.05]); meio=np.array([.04,.045,.09]); clar=np.array([.42,.25,.15])
ceu=meio+(alto-meio)*np.clip(h/.55,0,1)+clar*np.exp(-h*7.5)*.42
img[:]=ceu[:,None,:]
# casas e chão: a foto da tarde bem escura
lum=rua**2.2
m=(el<0.0)
img[m]=lum[m]*np.array([.10,.085,.075])*.6
# silhueta das casas (faixa logo acima do horizonte)
x=np.arange(W)
alt=np.interp(x,np.arange(0,W+64,64),np.r_[rng.uniform(.02,.16,W//64),0,0][:len(np.arange(0,W+64,64))])
alt=np.round(alt*40)/40
for i in range(W):
    s=(el>=0)&(el<alt[i]); img[s,i]=[.012,.010,.011]
# lâmpadas dos postes e janelas
luz=np.zeros((H,W,3))
def ponto(cx,cel,r,c):
    cy=int((np.pi/2-cel)/np.pi*H)
    Y,X=np.ogrid[-r*3:r*3+1,-r*3:r*3+1]
    g=np.exp(-(X**2+Y**2)/(r*r*.5))[...,None]*np.array(c)
    for dy in range(g.shape[0]):
        yy=cy+dy-r*3
        if 0<=yy<H: luz[yy,(cx+np.arange(g.shape[1])-r*3)%W]+=g[dy]
for k in range(12):
    d=rng.uniform(.10,.62); ponto(int(k*W/12+rng.integers(0,60)),d,int(4+18*d),[2.2,1.45,.8])
for k in range(46):
    ponto(int(rng.integers(0,W)),rng.uniform(.01,.10),3,[1.1,.7,.33] if rng.random()<.8 else [.5,.7,1.2])
img+=luz
# chão molhado: espelha as luzes, esticadas
esp=np.asarray(Image.fromarray((np.clip(luz[::-1],0,1)*255).astype('uint8')).filter(ImageFilter.BoxBlur(3)))/255.
k=np.ones(61)/61
esp=np.apply_along_axis(lambda a:np.convolve(a,k,'same'),0,esp)
img[m]+=esp[m]*.5
out=(np.clip(img,0,1)**(1/2.2)*255).astype('uint8')
Image.fromarray(out).save('imagens/reflexo/noite.png',optimize=True)
