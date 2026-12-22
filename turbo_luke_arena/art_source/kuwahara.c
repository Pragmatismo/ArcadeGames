// Paints over a picture: every pixel takes the colour of the calmest brush-shaped patch beside it,
// with the brush turned to follow the hair, folds and contours (anisotropic Kuwahara filter).
// in: W H radius strength, then floats rgba on stdin. out: floats rgba
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int c,char**v){int W=atoi(v[1]),H=atoi(v[2]);float R=atof(v[3]),Q=atof(v[4]);size_t n=(size_t)W*H*4;float*a=malloc(n*4),*o=malloc(n*4),*t=calloc((size_t)W*H*3,4),*s=calloc((size_t)W*H*3,4);
 if(fread(a,4,n,stdin)!=n)return 1;
#define A(x,y,k) a[4*((size_t)(y<0?0:y>=H?H-1:y)*W+(x<0?0:x>=W?W-1:x))+k]
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float E=0,F=0,G=0;for(int k=0;k<4;k++){float gx=(A(x+1,y-1,k)+2*A(x+1,y,k)+A(x+1,y+1,k)-A(x-1,y-1,k)-2*A(x-1,y,k)-A(x-1,y+1,k))/4,gy=(A(x-1,y+1,k)+2*A(x,y+1,k)+A(x+1,y+1,k)-A(x-1,y-1,k)-2*A(x,y-1,k)-A(x+1,y-1,k))/4;E+=gx*gx;F+=gx*gy;G+=gy*gy;}float*q=t+3*((size_t)y*W+x);q[0]=E;q[1]=F;q[2]=G;}
 // smooth the directions so the brush flows
 float sg=2.6f;int r=7;float w[15],sw=0;for(int i=-r;i<=r;i++){w[i+r]=expf(-i*i/(2*sg*sg));sw+=w[i+r];}
 for(int y=0;y<H;y++)for(int x=0;x<W;x++)for(int k=0;k<3;k++){float u=0;for(int i=-r;i<=r;i++){int X=x+i;X=X<0?0:X>=W?W-1:X;u+=w[i+r]*t[3*((size_t)y*W+X)+k];}s[3*((size_t)y*W+x)+k]=u/sw;}
 for(int y=0;y<H;y++)for(int x=0;x<W;x++)for(int k=0;k<3;k++){float u=0;for(int i=-r;i<=r;i++){int Y=y+i;Y=Y<0?0:Y>=H?H-1:Y;u+=w[i+r]*s[3*((size_t)Y*W+x)+k];}t[3*((size_t)y*W+x)+k]=u/sw;}
#pragma omp parallel for schedule(dynamic,8)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float*q=t+3*((size_t)y*W+x);float E=q[0],F=q[1],G=q[2],d=sqrtf((E-G)*(E-G)+4*F*F),l1=(E+G+d)/2,l2=(E+G-d)/2;float tx=l1-E,ty=-F;if(fabsf(tx)+fabsf(ty)<1e-9f){tx=0;ty=1;}
  float ph=atan2f(ty,tx),an=l1+l2>1e-7f?(l1-l2)/(l1+l2):0;float ra=R*(1+an),rb=R/(1+an);if(rb<1.0f)rb=1.0f;float cs=cosf(ph),sn=sinf(ph);
  int mx=(int)sqrtf(ra*ra*cs*cs+rb*rb*sn*sn)+1,my=(int)sqrtf(ra*ra*sn*sn+rb*rb*cs*cs)+1;float m[8][4]={{0}},v2[8][3]={{0}},ws[8]={0};
  for(int j=-my;j<=my;j++)for(int i=-mx;i<=mx;i++){float X=(cs*i+sn*j)/ra,Y=(-sn*i+cs*j)/rb,rr=X*X+Y*Y;if(rr>1)continue;float g=expf(-3.0f*rr);float an2=atan2f(Y,X);const float*p=&A(x+i,y+j,0);
   for(int k=0;k<8;k++){float da=an2-k*0.785398f;while(da>3.14159f)da-=6.28319f;while(da<-3.14159f)da+=6.28319f;float wt=rr<1e-6f?0.125f:(fabsf(da)<0.7f?(1-fabsf(da)/0.7f):0);wt*=g;if(wt<=0)continue;ws[k]+=wt;for(int b=0;b<4;b++)m[k][b]+=wt*p[b];for(int b=0;b<3;b++)v2[k][b]+=wt*p[b]*p[b];}}
  float O[4]={0},S=0;for(int k=0;k<8;k++)if(ws[k]>1e-6f){float var=0;for(int b=0;b<4;b++)m[k][b]/=ws[k];for(int b=0;b<3;b++)var+=fabsf(v2[k][b]/ws[k]-m[k][b]*m[k][b]);float a2=1/(1+powf(255*sqrtf(var)*0.6f,Q));S+=a2;for(int b=0;b<4;b++)O[b]+=a2*m[k][b];}
  float*op=o+4*((size_t)y*W+x);for(int b=0;b<4;b++)op[b]=O[b]/S;}
 fwrite(o,4,n,stdout);return 0;}
