// 정수 알맹이 그림: 구 위의 3D 소용돌이 결. RGBA — 알파 0 자리는 부품 색(정수 색)이 비침
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <stdint.h>
static int P[512];
static float g(int h,float x,float y,float z){h&=15;float u=h<8?x:y,v=h<4?y:(h==12||h==14?x:z);return((h&1)?-u:u)+((h&2)?-v:v);}
static float f(float t){return t*t*t*(t*(t*6-15)+10);} static float l(float t,float a,float b){return a+t*(b-a);}
static float N(float x,float y,float z){int X=(int)floorf(x)&255,Y=(int)floorf(y)&255,Z=(int)floorf(z)&255;x-=floorf(x);y-=floorf(y);z-=floorf(z);float u=f(x),v=f(y),w=f(z);
int A=P[X]+Y,AA=P[A]+Z,AB=P[A+1]+Z,B=P[X+1]+Y,BA=P[B]+Z,BB=P[B+1]+Z;
return l(w,l(v,l(u,g(P[AA],x,y,z),g(P[BA],x-1,y,z)),l(u,g(P[AB],x,y-1,z),g(P[BB],x-1,y-1,z))),l(v,l(u,g(P[AA+1],x,y,z-1),g(P[BA+1],x-1,y,z-1)),l(u,g(P[AB+1],x,y-1,z-1),g(P[BB+1],x-1,y-1,z-1))));}
static float fbm(float x,float y,float z,int o){float s=0,a=.5;for(int i=0;i<o;i++){s+=a*N(x,y,z);x=x*2.03f+17.1f;y=y*2.03f+3.7f;z=z*2.03f+9.2f;a*=.5f;}return s;}
static float ridge(float x,float y,float z,int o){float s=0,a=.5,p=1;for(int i=0;i<o;i++){float n=1-fabsf(N(x,y,z))*2.1f;if(n<0)n=0;n*=n;s+=a*n*p;p=n;x=x*2.1f+5.3f;y=y*2.1f+1.9f;z=z*2.1f+7.7f;a*=.55f;}return s;}
static float cl(float v){return v<0?0:v>1?1:v;} static float ss(float a,float b,float v){v=cl((v-a)/(b-a));return v*v*(3-2*v);}

static float img(float v){return cl(v);}
int main(){srand(5);for(int i=0;i<256;i++)P[i]=i;for(int i=255;i>0;i--){int j=rand()%(i+1),t=P[i];P[i]=P[j];P[j]=t;}for(int i=0;i<256;i++)P[256+i]=P[i];
int W=1024,H=512;FILE*f1=fopen("/tmp/o_corec.raw","wb"),*f2=fopen("/tmp/o_coree.raw","wb"),*f3=fopen("/tmp/o_filc.raw","wb"),*f4=fopen("/tmp/o_file.raw","wb");
for(int y=0;y<H;y++)for(int x=0;x<W;x++){float th=M_PI*(y+.5f)/H,ph=2*M_PI*(x+.5f)/W;float dx=sinf(th)*cosf(ph),dy=sinf(th)*sinf(ph),dz=cosf(th);
 float tw=2.6f*dz; float c=cosf(tw),s=sinf(tw);float qx=dx*c-dy*s,qy=dx*s+dy*c,qz=dz*0.62f;
 float w1=fbm(qx*1.7f+3,qy*1.7f,qz*2.4f,4),w2=fbm(qx*1.7f+11,qy*1.7f+7,qz*2.4f+2,4);
 float sx=qx*1.45f+w1*1.6f,sy=qy*1.45f+w2*1.6f,sz=qz*2.6f+w1*0.9f;
 float n=fbm(sx,sy,sz,6)*.9f+.5f; float r=ridge(sx*1.15f+4,sy*1.15f,sz*1.0f,4);
 float cloud=ss(.18f,.98f,n); float vein=ss(.42f,.95f,r);
 float st=N(dx*52+3,dy*52,dz*52); float star=ss(.62f,.76f,st);
 float col=.10f+.52f*powf(cloud,1.7f)+.38f*vein*(.35f+.65f*cloud);
 float em=.045f+.62f*powf(cloud,2.0f)+.70f*vein*vein*(.3f+.7f*cloud)+.9f*star;
 uint8_t a[3]={(uint8_t)(img(col)*255),0,0};a[1]=a[2]=a[0];fwrite(a,1,3,f1);a[0]=a[1]=a[2]=(uint8_t)(img(em)*255);fwrite(a,1,3,f2);
 // 앞쪽 빛줄기: 다른 감김, 가늘고 성글게
 float t2=-1.9f*dz+.8f; c=cosf(t2);s=sinf(t2);qx=dx*c-dy*s;qy=dx*s+dy*c;
 w1=fbm(qx*1.4f+31,qy*1.4f,dz*1.5f,3);w2=fbm(qx*1.4f+41,qy*1.4f+9,dz*1.5f+2,3);
 float r2=ridge(qx*1.35f+w1*1.8f+9,qy*1.35f+w2*1.8f,dz*2.1f+w1,3); float gate=ss(.30f,.58f,fbm(qx*1.6f+60,qy*1.6f,dz*1.8f,3)+.5f);
 float core=ss(.50f,.90f,r2)*gate, soft=ss(.22f,.86f,r2)*gate; float al=cl(core+.42f*soft*soft+star*.0f);
 uint8_t b[4]={255,255,255,(uint8_t)(al*255)};fwrite(b,1,4,f3);a[0]=a[1]=a[2]=(uint8_t)(cl(.25f*soft+core)*255);fwrite(a,1,3,f4);}
fclose(f1);fclose(f2);fclose(f3);fclose(f4);
// 띠: u=길이 v=너비. 가운데 심지 + 흐르는 결 + 부드러운 가장자리
W=512;H=128;f1=fopen("/tmp/o_ribc.raw","wb");f2=fopen("/tmp/o_ribe.raw","wb");
for(int y=0;y<H;y++)for(int x=0;x<W;x++){float u=(x+.5f)/W,v=(y+.5f)/H*2-1;float wv=.18f*N(u*5,3.3f,1.1f);float d=fabsf(v+wv);
 float ends=ss(0,.14f,u)*ss(1,.80f,u);float st=ridge(u*3.2f,(v+wv)*2.6f,7.7f,3);float core=expf(-d*d*22),body=expf(-d*d*4.2f)*(.35f+.65f*ss(.2f,.8f,st));
 core=expf(-d*d*70);body=expf(-d*d*5.f)*(.25f+.75f*ss(.15f,.75f,st));float al=cl((core*.85f+body*.42f)*ends)*ss(1.f,.7f,fabsf(v));uint8_t b[4]={255,255,255,(uint8_t)(al*255)};fwrite(b,1,4,f1);uint8_t e=(uint8_t)(cl(core*1.f+body*.4f)*255);uint8_t a[3]={e,e,e};fwrite(a,1,3,f2);}
fclose(f1);fclose(f2);return 0;}
