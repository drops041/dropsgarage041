// rasterizador simples: guarda o triângulo e as baricêntricas de cada pixel (z-buffer), com teste de alfa
#include <math.h>
#include <stdint.h>
void rast(int W,int H,const float*P/*x,y,z cam*/,const float*UV,const int32_t*F,const int32_t*M,int nf,
          const uint8_t**A,const int32_t*AW,const int32_t*AH,const float*AC,float f,float nearz,
          float*Z,int32_t*ID,float*B){
  for(int i=0;i<W*H;i++){Z[i]=0;ID[i]=-1;}
  for(int t=0;t<nf;t++){
    int a=F[3*t],b=F[3*t+1],c=F[3*t+2]; float za=P[3*a+2],zb=P[3*b+2],zc=P[3*c+2];
    if(za<nearz||zb<nearz||zc<nearz)continue;
    int m=M[t]; if(AC[m]<0.35f)continue;
    float ia=1/za,ib=1/zb,ic=1/zc;
    float xa=W*.5f+f*P[3*a]*ia,ya=H*.5f-f*P[3*a+1]*ia,xb=W*.5f+f*P[3*b]*ib,yb=H*.5f-f*P[3*b+1]*ib,xc=W*.5f+f*P[3*c]*ic,yc=H*.5f-f*P[3*c+1]*ic;
    float ar=(xb-xa)*(yc-ya)-(xc-xa)*(yb-ya); if(fabsf(ar)<1e-9f)continue; float ii=1/ar;
    float mnx=fminf(xa,fminf(xb,xc)),mxx=fmaxf(xa,fmaxf(xb,xc)),mny=fminf(ya,fminf(yb,yc)),mxy=fmaxf(ya,fmaxf(yb,yc));
    if(mxx<0||mxy<0||mnx>=W||mny>=H)continue;
    int x0=mnx<0?0:(int)mnx,x1=mxx>=W?W-1:(int)mxx,y0=mny<0?0:(int)mny,y1=mxy>=H?H-1:(int)mxy;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
      float px=x+.5f,py=y+.5f;
      float w1=((px-xa)*(yc-ya)-(xc-xa)*(py-ya))*ii,w2=((xb-xa)*(py-ya)-(px-xa)*(yb-ya))*ii,w0=1-w1-w2;
      if(w0<0||w1<0||w2<0)continue;
      float iz=w0*ia+w1*ib+w2*ic; int k=y*W+x; if(iz<=Z[k])continue;
      float b0=w0*ia/iz,b1=w1*ib/iz,b2=w2*ic/iz;
      if(A[m]){float u=b0*UV[2*a]+b1*UV[2*b]+b2*UV[2*c],v=b0*UV[2*a+1]+b1*UV[2*b+1]+b2*UV[2*c+1];
        u-=floorf(u);v-=floorf(v);int tx=(int)(u*AW[m]),ty=(int)(v*AH[m]);if(tx>=AW[m])tx=AW[m]-1;if(ty>=AH[m])ty=AH[m]-1;
        if(A[m][ty*AW[m]+tx]*AC[m]<90)continue;}
      Z[k]=iz;ID[k]=t;B[3*k]=b0;B[3*k+1]=b1;B[3*k+2]=b2;}
  }}
