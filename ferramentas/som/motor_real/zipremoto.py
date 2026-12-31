# lista/puxa um arquivo de dentro de um zip na internet, sem baixar o zip todo
import urllib.request,struct,zlib,sys,json,os
def faixa(u,a,b):
    for t in range(4):
        try:
            r=urllib.request.Request(u,headers={'Range':f'bytes={a}-{b}','User-Agent':'DropsGarage-dev/1.0'}); x=urllib.request.urlopen(r,timeout=120); return x.read(),x.headers
        except Exception as e: er=e
    raise er
def lista(u):
    c=os.path.basename(u)+'.idx.json'
    if os.path.exists(c): return json.load(open(c))
    _,h=faixa(u,0,0); tam=int(h['content-range'].split('/')[1]); d,_=faixa(u,tam-70000,tam-1)
    i=d.rfind(b'PK\5\6'); n,sz,off=struct.unpack('<HII',d[i+10:i+20])
    if off==0xffffffff or n==0xffff or sz==0xffffffff:
        j=d.rfind(b'PK\6\6'); n,sz,off=struct.unpack('<QQQ',d[j+32:j+56])
    cd,_=faixa(u,off,off+sz-1); p=0; L=[]
    while cd[p:p+4]==b'PK\1\2':
        m,=struct.unpack('<H',cd[p+10:p+12]); cs,us,nl,xl,cl=struct.unpack('<IIHHH',cd[p+20:p+34]); lo,=struct.unpack('<I',cd[p+42:p+46]); nm=cd[p+46:p+46+nl].decode('utf8','replace'); x=cd[p+46+nl:p+46+nl+xl]; q=0
        while q+4<=len(x):
            t,l=struct.unpack('<HH',x[q:q+4]); 
            if t==1:
                v=list(struct.unpack('<%dQ'%(l//8),x[q+4:q+4+l//8*8]))
                if us==0xffffffff: us=v.pop(0)
                if cs==0xffffffff: cs=v.pop(0)
                if lo==0xffffffff: lo=v.pop(0)
            q+=4+l
        L.append([nm,m,cs,us,lo]); p+=46+nl+xl+cl
    json.dump(L,open(c,'w')); return L
def puxa(u,e,dest):
    nm,m,cs,us,lo=e; h,_=faixa(u,lo,lo+29); nl,xl=struct.unpack('<HH',h[26:30]); d,_=faixa(u,lo+30+nl+xl,lo+30+nl+xl+cs-1)
    if m==8: d=zlib.decompress(d,-15)
    assert len(d)==us; open(dest,'wb').write(d)
