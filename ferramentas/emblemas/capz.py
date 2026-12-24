from carro import *; import glob
def vc(c,R=.27): 
    ctr=(c.lo+c.hi)/2; ctr[1]=ctr[2]=0; return dict(cam=[c.hi[0]+2.2,0,0],alvo=[0,0,1e-6],fov=2*np.degrees(np.arctan(R/(2.2))))
if __name__=='__main__':
    fs=sorted(glob.glob(RAIZ+'modelos/rodas/*.glb')); cols=7; w=230; o=Image.new('RGB',(cols*w,((len(fs)+cols-1)//cols)*w))
    for i,f in enumerate(fs):
        c=Carro('roda',f); im=c.render(W=w*2,H=w*2,**vc(c)).resize((w,w)); ImageDraw.Draw(im).text((3,3),os.path.basename(f)[:-4],fill=(255,255,0)); o.paste(im,((i%cols)*w,i//cols*w))
    o.save(SAIDA+'rodas.jpg',quality=90)
