// Renders the sunset clouds once, so the game only has to look them up.
// Build and run through sky.py. Output: 4 floats per pixel (cover, light, wisps, wisp light).
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static unsigned char P[512];
static inline float fade(float t){return t*t*t*(t*(t*6-15)+10);}
static inline float grad(int h,float x,float y,float z){h&=15;float u=h<8?x:y,v=h<4?y:(h==12||h==14?x:z);return((h&1)?-u:u)+((h&2)?-v:v);}
static inline float lerp(float a,float b,float t){return a+(b-a)*t;}
static float noise(float x,float y,float z){
 int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z);x-=X;y-=Y;z-=Z;X&=255;Y&=255;Z&=255;
 float u=fade(x),v=fade(y),w=fade(z);
 int A=P[X]+Y,AA=P[A&255]+Z,AB=P[(A+1)&255]+Z,B=P[(X+1)&255]+Y,BA=P[B&255]+Z,BB=P[(B+1)&255]+Z;
 return lerp(lerp(lerp(grad(P[AA&255],x,y,z),grad(P[BA&255],x-1,y,z),u),lerp(grad(P[AB&255],x,y-1,z),grad(P[BB&255],x-1,y-1,z),u),v),
  lerp(lerp(grad(P[(AA+1)&255],x,y,z-1),grad(P[(BA+1)&255],x-1,y,z-1),u),lerp(grad(P[(AB+1)&255],x,y-1,z-1),grad(P[(BB+1)&255],x-1,y-1,z-1),u),v),w);}
static float fbm(float x,float y,float z,int o){float s=0,a=0.5;for(int i=0;i<o;i++){s+=a*noise(x,y,z);x=x*2.03f+11.3f;y=y*2.03f+5.1f;z=z*2.03f+7.7f;a*=0.5f;}return s;}
#define BASE 1.6f
#define TOP 3.1f
static float density(float x,float y,float z,int o){
 float h=(y-BASE)/(TOP-BASE);if(h<=0||h>=1)return 0;
 float cover=fbm(x*0.055f+3.1f,1.7f,z*0.055f,3)*1.5f; // where the banks of cloud are
 float shape=fbm(x*0.42f,y*0.75f,z*0.42f,o)*1.55f;
 float round_=powf(4*h*(1-h),0.55f)*(1.05f-0.45f*h); // flat bottoms, heaped tops
 float d=(shape+cover+0.10f)-(1.0f-round_)*0.9f-0.10f;
 return d>0?fminf(d*3.2f,1.4f):0;}
int main(int c,char**v){
 int W=atoi(v[1]),H=atoi(v[2]);int y0=atoi(v[3]),y1=atoi(v[4]);srand(77);
 for(int i=0;i<256;i++)P[i]=i;for(int i=255;i>0;i--){int j=rand()%(i+1);unsigned char t=P[i];P[i]=P[j];P[j]=t;}for(int i=0;i<256;i++)P[256+i]=P[i];
 float sx=0,sy=sinf(0.12f),sz=-cosf(0.12f);
 float*out=malloc(sizeof(float)*4*W*(y1-y0));
 for(int y=y0;y<y1;y++){float t=(y+0.5f)/H;float el=powf(1.0f-t,1.7f)*1.15f; // more detail near the horizon
  for(int x=0;x<W;x++){float a=(x+0.5f)/W*2*M_PI; // 0 = south, going round; north in the middle
   float dx=sinf(a),dz=cosf(a),ce=cosf(el),se=sinf(el);dx*=ce;dz*=ce;float dy=se+0.004f;
   float t0=BASE/dy,t1=TOP/dy;float trans=1,lig=0;
   if(t0<62){t1=fminf(t1,70);int N=56;float st=(t1-t0)/N;float j=((x*7+y*13)%16)/16.0f*0.8f;
    float cosang=dx*sx+dy*sy+dz*sz;float phase=0.55f+1.6f*powf(fmaxf(cosang,0),6)+0.5f*powf(fmaxf(-cosang,0),2);
    for(int i=0;i<N&&trans>0.02f;i++){float q=t0+(i+j)*st;float px=dx*q,py=dy*q,pz=dz*q;float d=density(px,py,pz,q<14?6:q<28?5:4); // finer detail close to
     if(d>0){float far=1.0f-fminf(1,fmaxf(0,(q-26)/36));d*=far;float od=0;
      for(int k=1;k<=5;k++){float l=0.16f*k*k*0.55f;od+=density(px+sx*l,py+sy*l,pz+sz*l,3)*l*0.55f;}
      float sun=expf(-od*2.6f)*0.8f+expf(-od*0.55f)*0.2f;float under=1.0f-(py-BASE)/(TOP-BASE);
      float L=sun*phase+0.10f*under;float ab=1-expf(-d*st*2.4f);lig+=trans*ab*L;trans*=1-ab;}}}
   // high wisps, combed out by the wind
   float cq=7.0f/dy;float wx=dx*cq,wz=dz*cq;float wis=0;
   if(cq<120){float war=fbm(wx*0.03f,0.3f,wz*0.03f,3);float s=fbm(wx*0.035f+war*2.0f,4.0f,wz*0.22f+war*3.0f,6);float m=fbm(wx*0.018f,9.0f,wz*0.03f,3);
    wis=fmaxf(0,s*1.4f+m*1.3f+0.02f);wis=fminf(1,wis*1.7f)*(1.0f-fminf(1,fmaxf(0,(cq-55)/65)));}
   float*o=out+4*((y-y0)*W+x);float al=1-trans;o[0]=al;o[1]=al>0.001f?lig/al:0;o[2]=wis;o[3]=0;}}
 fwrite(out,sizeof(float)*4,W*(y1-y0),stdout);return 0;}
