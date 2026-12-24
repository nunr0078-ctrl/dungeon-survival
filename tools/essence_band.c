// 정수 겉을 감는 빛의 결(1024x512 구 펼침 그림): 넓고 옅은 띠 3 + 가는 심지 3. 컴파일: gcc -O3 -march=native -ffast-math band.c -lm
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#define W 1024
#define H 512
static float A[H][W];
static float hsh(int x,int y){unsigned n=x*374761393u+y*668265263u;n=(n^(n>>13))*1274126177u;return ((n^(n>>16))&0xffff)/65535.f;}
static float ns(float x,float y){int i=floorf(x),j=floorf(y);float u=x-i,v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v);return (hsh(i,j)*(1-u)+hsh(i+1,j)*u)*(1-v)+(hsh(i,j+1)*(1-u)+hsh(i+1,j+1)*u)*v;}
int main(){
 struct{float p,tw,w,k,t0,t1;} a[7]={{0.2,3.9,.17,.62,.42,2.75},{2.35,3.6,.13,.55,.5,2.6},{4.4,4.1,.15,.6,.38,2.7},{0.95,3.7,.045,.9,.55,2.5},{3.0,4.0,.035,.85,.45,2.75},{5.2,3.6,.04,.9,.6,2.55},{5.7,4.3,.022,.8,.5,2.6}};
 for(int y=0;y<H;y++){float th=(y+.5f)/H*M_PI,st=sinf(th),ct=cosf(th);for(int x=0;x<W;x++){float ph=(x+.5f)/W*2*M_PI,X=st*cosf(ph),Z=st*sinf(ph),s=0;
  for(int i=0;i<7;i++){ if(th<a[i].t0-.3||th>a[i].t1+.3) continue; float best=9,bt=0,bs=0;
   for(int q=-10;q<=10;q++){float t=(th-a[i].t0)/(a[i].t1-a[i].t0)+q*.012f; if(t<0||t>1)continue; float T=a[i].t0+(a[i].t1-a[i].t0)*t,P=a[i].p+a[i].tw*t; float cx=sinf(T)*cosf(P),cy=cosf(T),cz=sinf(T)*sinf(P); float d=acosf(fminf(1,X*cx+ct*cy+Z*cz)); if(d<best){best=d;bt=t;bs=sinf(ph-P)>0?1:-1;}}
   if(best>1)continue; float env=powf(sinf(M_PI*bt),.7f),w=a[i].w*(.25f+.75f*env); float d=best/w*bs;
   float body=exp(-d*d*2.2f); float edge=exp(-(d-.55f)*(d-.55f)*60); // 한쪽 가장자리가 밝은 비단 같은 띠
   float str=.55f+.9f*ns(d*7+i*9,bt*9+i*3)*ns(d*17+i*5,bt*5);
   float v=(i<3)?(body*.62f*str+edge*.75f):(exp(-d*d*3));
   s+= v*a[i].k*env*(.65f+.5f*ns(bt*6+i*7,i)); }
  A[y][x]=s>1?1:s; }}
 FILE*f=fopen("/tmp/band_a.raw","wb"); for(int y=0;y<H;y++)for(int x=0;x<W;x++){unsigned char c=A[y][x]*255;fputc(c,f);} fclose(f);return 0;}
