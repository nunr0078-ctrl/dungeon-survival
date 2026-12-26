// 소품에 표면 그림을 구울 때 쓰는 빠른 계산(잡음 · 갈라짐 · 그림판 채우기 · 그늘). paintbake.py 가 저절로 빌드해서 씀
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
static inline uint32_t H(int x,int y,int z,uint32_t s){uint32_t h=(uint32_t)x*374761393u+(uint32_t)y*668265263u+(uint32_t)z*2147483647u+s*1274126177u;h=(h^(h>>13))*1274126177u;h^=h>>16;h*=2246822519u;return h^(h>>13);}
static inline float U(uint32_t h){return (h&0xffffff)*(1.0f/16777216.0f);}
static inline float G(uint32_t h,float x,float y,float z){h&=15;float u=h<8?x:y,v=h<4?y:(h==12||h==14?x:z);return ((h&1)?-u:u)+((h&2)?-v:v);}
static inline float fade(float t){return t*t*t*(t*(t*6-15)+10);}
static float N(float x,float y,float z,uint32_t s){int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z);x-=X;y-=Y;z-=Z;float u=fade(x),v=fade(y),w=fade(z);
 float a=G(H(X,Y,Z,s),x,y,z),b=G(H(X+1,Y,Z,s),x-1,y,z),c=G(H(X,Y+1,Z,s),x,y-1,z),d=G(H(X+1,Y+1,Z,s),x-1,y-1,z),e=G(H(X,Y,Z+1,s),x,y,z-1),f=G(H(X+1,Y,Z+1,s),x-1,y,z-1),g=G(H(X,Y+1,Z+1,s),x,y-1,z-1),h=G(H(X+1,Y+1,Z+1,s),x-1,y-1,z-1);
 a+=u*(b-a);c+=u*(d-c);e+=u*(f-e);g+=u*(h-g);a+=v*(c-a);e+=v*(g-e);return a+w*(e-a);}
void fbm(int n,const float*p,const float*sc,int oct,float gain,uint32_t seed,int ridged,float*o){ // sc: 축마다 곱하는 배율
#pragma omp parallel for schedule(static,4096)
 for(int i=0;i<n;i++){float x=p[i*3]*sc[0],y=p[i*3+1]*sc[1],z=p[i*3+2]*sc[2],a=1,s=0,t=0;for(int k=0;k<oct;k++){float q=N(x+k*17.3f,y+k*9.1f,z+k*5.7f,seed+k);if(ridged)q=1-2*fabsf(q);s+=a*q;t+=a;a*=gain;x*=2.03f;y*=2.03f;z*=2.03f;}o[i]=s/t;}}
void worley(int n,const float*p,const float*sc,float jit,uint32_t seed,float*f1,float*f2,float*id,float*cx){ // cx: 가장 가까운 점까지의 벡터(3)
#pragma omp parallel for schedule(static,4096)
 for(int i=0;i<n;i++){float x=p[i*3]*sc[0],y=p[i*3+1]*sc[1],z=p[i*3+2]*sc[2];int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z);float a=9,b=9,r=0,vx=0,vy=0,vz=0;
  for(int k=-1;k<2;k++)for(int j=-1;j<2;j++)for(int l=-1;l<2;l++){uint32_t h=H(X+l,Y+j,Z+k,seed);float dx=X+l+.5f+jit*(U(h)-.5f)-x,dy=Y+j+.5f+jit*(U(h*16807u+11)-.5f)-y,dz=Z+k+.5f+jit*(U(h*48271u+7)-.5f)-z,d=dx*dx+dy*dy+dz*dz;if(d<a){b=a;a=d;r=U(h*69621u+3);vx=dx;vy=dy;vz=dz;}else if(d<b)b=d;}
  f1[i]=sqrtf(a);f2[i]=sqrtf(b);id[i]=r;if(cx){cx[i*3]=vx;cx[i*3+1]=vy;cx[i*3+2]=vz;}}}
// 떼어 낸 돌 면: 칸마다 평평한 면 네 장으로 우묵하게 떠내고, 칸끼리는 날카로운 능선에서 만남. out = 높이(능선이 높음), id = 면 번호, e = 능선까지(0 = 능선)
static const float TD[4][3]={{.577f,.577f,.577f},{-.577f,-.577f,.577f},{-.577f,.577f,-.577f},{.577f,-.577f,-.577f}};
void knap(int n,const float*p,float jit,float tilt,float hg,uint32_t seed,float*o,float*id,float*e){
#pragma omp parallel for schedule(static,4096)
 for(int i=0;i<n;i++){float x=p[i*3],y=p[i*3+1],z=p[i*3+2];int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z);float a=99,b=99,r=0;
  for(int k=-1;k<2;k++)for(int j=-1;j<2;j++)for(int l=-1;l<2;l++){uint32_t h=H(X+l,Y+j,Z+k,seed);float dx=x-(X+l+.5f+jit*(U(h)-.5f)),dy=y-(Y+j+.5f+jit*(U(h*16807u+11)-.5f)),dz=z-(Z+k+.5f+jit*(U(h*48271u+7)-.5f)),u=U(h*171u+13),v=-9;
   for(int q=0;q<4;q++){uint32_t w=h*(69621u+q*7354u)+q*31u;float d=dx*(TD[q][0]+tilt*(U(w)*2-1))+dy*(TD[q][1]+tilt*(U(w*40692u+5)*2-1))+dz*(TD[q][2]+tilt*(U(w*30269u+9)*2-1));if(d>v)v=d;}
   v+=hg*(u-.5f);if(v<a){b=a;a=v;r=u;}else if(v<b)b=v;}
  o[i]=a;id[i]=r;if(e)e[i]=b-a;}}
// 그림판 채우기: 세모마다 어느 칸을 덮는지(번호)와 무게중심 좌표
void raster(int W,int Hh,int nt,const float*uv,int*tri,float*b0,float*b1){for(int i=0;i<W*Hh;i++)tri[i]=-1;
 for(int t=0;t<nt;t++){const float*u=uv+t*6;float x0=u[0]*W,y0=u[1]*Hh,x1=u[2]*W,y1=u[3]*Hh,x2=u[4]*W,y2=u[5]*Hh,D=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0);if(fabsf(D)<1e-9f)continue;
  int ax=(int)floorf(fminf(x0,fminf(x1,x2))-.5f),bx=(int)ceilf(fmaxf(x0,fmaxf(x1,x2))),ay=(int)floorf(fminf(y0,fminf(y1,y2))-.5f),by=(int)ceilf(fmaxf(y0,fmaxf(y1,y2)));if(ax<0)ax=0;if(ay<0)ay=0;if(bx>W-1)bx=W-1;if(by>Hh-1)by=Hh-1;
  for(int y=ay;y<=by;y++)for(int x=ax;x<=bx;x++){float px=x+.5f,py=y+.5f,b=((px-x0)*(y2-y0)-(x2-x0)*(py-y0))/D,c=((x1-x0)*(py-y0)-(px-x0)*(y1-y0))/D,a=1-b-c;if(a>=-1e-4f&&b>=-1e-4f&&c>=-1e-4f){int k=y*W+x;tri[k]=t;b0[k]=a;b1[k]=b;}}}}
// 그늘: 세모 묶음 나무 + 광선
typedef struct{float lo[3],hi[3];int l,r,s,e;}Nd;static Nd*T;static int nT;static int*ix;static const float*V;static float*ce;
static int cmpax;static int cmp(const void*a,const void*b){float x=ce[*(int*)a*3+cmpax],y=ce[*(int*)b*3+cmpax];return x<y?-1:x>y;}
static int build(int s,int e){int k=nT++;Nd*q=&T[k];for(int a=0;a<3;a++){q->lo[a]=1e9;q->hi[a]=-1e9;}float cl[3]={1e9,1e9,1e9},ch[3]={-1e9,-1e9,-1e9};for(int i=s;i<e;i++)for(int a=0;a<3;a++){for(int c=0;c<3;c++){float v=V[ix[i]*9+c*3+a];if(v<q->lo[a])q->lo[a]=v;if(v>q->hi[a])q->hi[a]=v;}float c=ce[ix[i]*3+a];if(c<cl[a])cl[a]=c;if(c>ch[a])ch[a]=c;}
 q->s=s;q->e=e;q->l=-1;if(e-s<=4)return k;int ax=0;for(int a=1;a<3;a++)if(ch[a]-cl[a]>ch[ax]-cl[ax])ax=a;cmpax=ax;qsort(ix+s,e-s,sizeof(int),cmp);int m=(s+e)/2;int l=build(s,m),r=build(m,e);T[k].l=l;T[k].r=r;return k;}
static float hit(const float*o,const float*d,float far,float eps){float iv[3]={1/(fabsf(d[0])<1e-9f?1e-9f:d[0]),1/(fabsf(d[1])<1e-9f?1e-9f:d[1]),1/(fabsf(d[2])<1e-9f?1e-9f:d[2])};int st[64],n=0;st[n++]=0;float best=far;
 while(n){Nd*q=&T[st[--n]];float a=0,b=best;for(int k=0;k<3;k++){float x=(q->lo[k]-o[k])*iv[k],y=(q->hi[k]-o[k])*iv[k];if(x>y){float t=x;x=y;y=t;}if(x>a)a=x;if(y<b)b=y;}if(a>b)continue;if(q->l>=0){st[n++]=q->l;st[n++]=q->r;continue;}
  for(int i=q->s;i<q->e;i++){const float*v=V+ix[i]*9;float e1[3],e2[3],h[3],s[3],Q[3];for(int k=0;k<3;k++){e1[k]=v[3+k]-v[k];e2[k]=v[6+k]-v[k];s[k]=o[k]-v[k];}h[0]=d[1]*e2[2]-d[2]*e2[1];h[1]=d[2]*e2[0]-d[0]*e2[2];h[2]=d[0]*e2[1]-d[1]*e2[0];float A=e1[0]*h[0]+e1[1]*h[1]+e1[2]*h[2];if(fabsf(A)<1e-10f)continue;A=1/A;float u=A*(s[0]*h[0]+s[1]*h[1]+s[2]*h[2]);if(u<0||u>1)continue;Q[0]=s[1]*e1[2]-s[2]*e1[1];Q[1]=s[2]*e1[0]-s[0]*e1[2];Q[2]=s[0]*e1[1]-s[1]*e1[0];float w=A*(d[0]*Q[0]+d[1]*Q[1]+d[2]*Q[2]);if(w<0||u+w>1)continue;float t=A*(e2[0]*Q[0]+e2[1]*Q[1]+e2[2]*Q[2]);if(t>eps&&t<best)best=t;}}
 return best;}
void bvh(int nt,const float*tri){V=tri;free(T);free(ix);free(ce);T=malloc(sizeof(Nd)*(2*nt+4));ix=malloc(4*nt);ce=malloc(12*nt);nT=0;for(int i=0;i<nt;i++){ix[i]=i;for(int a=0;a<3;a++)ce[i*3+a]=(tri[i*9+a]+tri[i*9+3+a]+tri[i*9+6+a])/3;}build(0,nt);}
// out: [0] 가까운 틈(0~1, 1=트임) [1] 넓은 그늘 [2] 위에서 오는 빛 [3] 멀리까지 트인 비율
void ao(int n,const float*p,const float*nr,int rays,float near_,float far_,float ground,uint32_t seed,float*out){
#pragma omp parallel for schedule(dynamic,1024)
 for(int i=0;i<n;i++){float nx=nr[i*3],ny=nr[i*3+1],nz=nr[i*3+2],a[3],b[3];if(fabsf(nz)<.9f){float l=1/sqrtf(nx*nx+ny*ny+1e-12f);a[0]=-ny*l;a[1]=nx*l;a[2]=0;}else{float l=1/sqrtf(nx*nx+nz*nz+1e-12f);a[0]=nz*l;a[1]=0;a[2]=-nx*l;}b[0]=ny*a[2]-nz*a[1];b[1]=nz*a[0]-nx*a[2];b[2]=nx*a[1]-ny*a[0];
  float o[3]={p[i*3]+nx*.012f,p[i*3+1]+ny*.012f,p[i*3+2]+nz*.012f},s0=0,s1=0,up=0,uw=1e-6f,op=0,rot=U(H(i,3,5,seed))*6.2831853f;
  for(int k=0;k<rays;k++){float u=(k+U(H(i,k,1,seed)))/rays,r=sqrtf(u),ph=k*2.3999632f+rot,x=r*cosf(ph),y=r*sinf(ph),z=sqrtf(fmaxf(0,1-u)),d[3];for(int q=0;q<3;q++)d[q]=a[q]*x+b[q]*y+(q==0?nx:q==1?ny:nz)*z;
   float t=hit(o,d,far_,.004f);if(d[2]<-1e-4f&&ground>-1e8f){float g=(ground-o[2])/d[2];if(g>0&&g<t)t=g;}s0+=t<near_?t/near_:1;s1+=t<far_?t/far_:1;float w=d[2]>0?d[2]:0;uw+=w;if(t>=far_){up+=w;op++;}}
  out[i*4]=s0/rays;out[i*4+1]=s1/rays;out[i*4+2]=up/uw;out[i*4+3]=op/rays;}}
// 튀어나온 정도(모서리): 면 속으로 쏜 광선이 가까이에서 바깥으로 빠져나가는 비율. 파묻힌 다른 덩어리는 세지 않음(들어간 횟수를 셈)
static float hits(const float*o,const float*d,float far,float eps,int*sg){float best=far;int st[64],n=0;float iv[3];for(int k=0;k<3;k++)iv[k]=1/(fabsf(d[k])<1e-9f?1e-9f:d[k]);st[n++]=0;*sg=0;
 while(n){Nd*q=&T[st[--n]];float a=0,b=best;for(int k=0;k<3;k++){float x=(q->lo[k]-o[k])*iv[k],y=(q->hi[k]-o[k])*iv[k];if(x>y){float t=x;x=y;y=t;}if(x>a)a=x;if(y<b)b=y;}if(a>b)continue;if(q->l>=0){st[n++]=q->l;st[n++]=q->r;continue;}
  for(int i=q->s;i<q->e;i++){const float*v=V+ix[i]*9;float e1[3],e2[3],h[3],s[3],Q[3];for(int k=0;k<3;k++){e1[k]=v[3+k]-v[k];e2[k]=v[6+k]-v[k];s[k]=o[k]-v[k];}h[0]=d[1]*e2[2]-d[2]*e2[1];h[1]=d[2]*e2[0]-d[0]*e2[2];h[2]=d[0]*e2[1]-d[1]*e2[0];float A=e1[0]*h[0]+e1[1]*h[1]+e1[2]*h[2];if(fabsf(A)<1e-10f)continue;float B=1/A,u=B*(s[0]*h[0]+s[1]*h[1]+s[2]*h[2]);if(u<0||u>1)continue;Q[0]=s[1]*e1[2]-s[2]*e1[1];Q[1]=s[2]*e1[0]-s[0]*e1[2];Q[2]=s[0]*e1[1]-s[1]*e1[0];float w=B*(d[0]*Q[0]+d[1]*Q[1]+d[2]*Q[2]);if(w<0||u+w>1)continue;float t=B*(e2[0]*Q[0]+e2[1]*Q[1]+e2[2]*Q[2]);if(t>eps&&t<best){best=t;*sg=A>0?1:-1;}}}
 return best;}
void convex(int n,const float*p,const float*nr,int rays,float near_,uint32_t seed,float*out){
#pragma omp parallel for schedule(dynamic,1024)
 for(int i=0;i<n;i++){float nx=-nr[i*3],ny=-nr[i*3+1],nz=-nr[i*3+2],a[3],b[3];if(fabsf(nz)<.9f){float l=1/sqrtf(nx*nx+ny*ny+1e-12f);a[0]=-ny*l;a[1]=nx*l;a[2]=0;}else{float l=1/sqrtf(nx*nx+nz*nz+1e-12f);a[0]=nz*l;a[1]=0;a[2]=-nx*l;}b[0]=ny*a[2]-nz*a[1];b[1]=nz*a[0]-nx*a[2];b[2]=nx*a[1]-ny*a[0];
  float s0=0,rot=U(H(i,3,5,seed))*6.2831853f;
  for(int k=0;k<rays;k++){float u=(k+U(H(i,k,1,seed)))/rays,r=sqrtf(u),ph=k*2.3999632f+rot,x=r*cosf(ph),y=r*sinf(ph),z=sqrtf(fmaxf(0,1-u)),d[3],o[3];for(int q=0;q<3;q++)d[q]=a[q]*x+b[q]*y+(q==0?nx:q==1?ny:nz)*z;
   float t0=0,ep=near_*.02f+.002f;int dep=1;for(int q=0;q<3;q++)o[q]=p[i*3+q]+(q==0?nx:q==1?ny:nz)*ep;
   for(int g=0;g<8;g++){int sg;float t=hits(o,d,near_-t0,1e-4f,&sg);if(!sg)break;t0+=t;dep+=sg;if(dep<=0){s0+=1-t0/near_;break;}for(int q=0;q<3;q++)o[q]+=d[q]*(t+1e-3f);t0+=1e-3f;if(t0>=near_)break;}}
  out[i]=s0/rays;}}
// 가장 가까운 점까지 거리(격자): 모서리 닳음 · 빛 번짐
void nearest(int n,const float*p,int m,const float*q,const float*w,float R,float*dist,float*wt){int gx,gy,gz;float lo[3]={1e9,1e9,1e9},hi[3]={-1e9,-1e9,-1e9};for(int i=0;i<m;i++)for(int a=0;a<3;a++){float v=q[i*3+a];if(v<lo[a])lo[a]=v;if(v>hi[a])hi[a]=v;}
 for(int i=0;i<n;i++){dist[i]=R;wt[i]=0;}if(m<1)return;float cs=R;gx=(int)((hi[0]-lo[0])/cs)+1;gy=(int)((hi[1]-lo[1])/cs)+1;gz=(int)((hi[2]-lo[2])/cs)+1;while((double)gx*gy*gz>6e6){cs*=1.3f;gx=(int)((hi[0]-lo[0])/cs)+1;gy=(int)((hi[1]-lo[1])/cs)+1;gz=(int)((hi[2]-lo[2])/cs)+1;}
 int nc=gx*gy*gz,*hd=malloc(4*nc),*nx=malloc(4*m);memset(hd,255,4*nc);
#define CI(v,a,g) ({int c_=(int)(((v)-lo[a])/cs);c_<0?0:c_>=g?g-1:c_;})
 for(int i=0;i<m;i++){int c=(CI(q[i*3+2],2,gz)*gy+CI(q[i*3+1],1,gy))*gx+CI(q[i*3],0,gx);nx[i]=hd[c];hd[c]=i;}
#pragma omp parallel for schedule(static,4096)
 for(int i=0;i<n;i++){const float*v=p+i*3;int X=(int)floorf((v[0]-lo[0])/cs),Y=(int)floorf((v[1]-lo[1])/cs),Z=(int)floorf((v[2]-lo[2])/cs);float b=R*R,bw=0;for(int z=Z-1;z<=Z+1;z++)if(z>=0&&z<gz)for(int y=Y-1;y<=Y+1;y++)if(y>=0&&y<gy)for(int x=X-1;x<=X+1;x++)if(x>=0&&x<gx)for(int k=hd[(z*gy+y)*gx+x];k>=0;k=nx[k]){float dx=q[k*3]-v[0],dy=q[k*3+1]-v[1],dz=q[k*3+2]-v[2],d=dx*dx+dy*dy+dz*dz;if(d<b){b=d;bw=w[k];}}dist[i]=sqrtf(b);wt[i]=bw;}
 free(hd);free(nx);}
// ── 찰흙처럼 빚기: 가닥·덩이를 격자에 녹여 붙임(부드러운 최소) ──
static inline float smin(float a,float b,float k){float h=k-fabsf(a-b);if(h<=0||k<=0)return a<b?a:b;h/=k;return (a<b?a:b)-h*h*k*.25f;}
void strand(int nx,int ny,int nz,const float*g,float h,int ns,const float*s,float band,float k,float*D){int lo[3]={1<<30,1<<30,1<<30},hi[3]={-1,-1,-1},dim[3]={nx,ny,nz};
 for(int i=0;i<ns;i++){const float*q=s+i*8;float r=fmaxf(q[6],q[7])+band;for(int a=0;a<3;a++){int x=(int)floorf((fminf(q[a],q[3+a])-r-g[a])/h),y=(int)ceilf((fmaxf(q[a],q[3+a])+r-g[a])/h);if(x<0)x=0;if(y>dim[a]-1)y=dim[a]-1;if(x<lo[a])lo[a]=x;if(y>hi[a])hi[a]=y;}}
 int wx=hi[0]-lo[0]+1,wy=hi[1]-lo[1]+1,wz=hi[2]-lo[2]+1;if(wx<1||wy<1||wz<1)return;float*t=malloc(sizeof(float)*(size_t)wx*wy*wz);
#pragma omp parallel for schedule(static)
 for(int z=0;z<wz;z++){float*tz=t+(size_t)z*wx*wy;for(int i=0;i<wx*wy;i++)tz[i]=1e9f;float pz=g[2]+(lo[2]+z)*h;
  for(int i=0;i<ns;i++){const float*q=s+i*8;float r=fmaxf(q[6],q[7])+band;if(pz<fminf(q[2],q[5])-r||pz>fmaxf(q[2],q[5])+r)continue;float bx=q[3]-q[0],by=q[4]-q[1],bz=q[5]-q[2],L=1/(bx*bx+by*by+bz*bz+1e-9f);int x0=(int)floorf((fminf(q[0],q[3])-r-g[0])/h),x1=(int)ceilf((fmaxf(q[0],q[3])+r-g[0])/h),y0=(int)floorf((fminf(q[1],q[4])-r-g[1])/h),y1=(int)ceilf((fmaxf(q[1],q[4])+r-g[1])/h);if(x0<lo[0])x0=lo[0];if(y0<lo[1])y0=lo[1];if(x1>hi[0])x1=hi[0];if(y1>hi[1])y1=hi[1];
   for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float ax=g[0]+x*h-q[0],ay=g[1]+y*h-q[1],az=pz-q[2],u=(ax*bx+ay*by+az*bz)*L;u=u<0?0:u>1?1:u;ax-=bx*u;ay-=by*u;az-=bz*u;float d=sqrtf(ax*ax+ay*ay+az*az)-(q[6]+(q[7]-q[6])*u);float*o=tz+(y-lo[1])*wx+x-lo[0];if(d<*o)*o=d;}}}
#pragma omp parallel for schedule(static)
 for(int z=0;z<wz;z++)for(int y=0;y<wy;y++)for(int x=0;x<wx;x++){float d=t[((size_t)z*wy+y)*wx+x];if(d<1e8f){float*o=D+((size_t)(z+lo[2])*ny+y+lo[1])*nx+x+lo[0];*o=smin(*o,d,k);}}
 free(t);}
void prim(int nx,int ny,int nz,const float*g,float h,int type,const float*M,const float*r,float rd,int op,float k,float*D){ // type 0 타원구 1 둥근 상자 2 둥근 원통(z) 3 평면(잘라내기) · op 0 더하기 1 파내기 2 겹친 데만
#pragma omp parallel for schedule(static)
 for(int z=0;z<nz;z++)for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){float p[3]={g[0]+x*h,g[1]+y*h,g[2]+z*h},q[3];for(int a=0;a<3;a++)q[a]=M[a*4]*p[0]+M[a*4+1]*p[1]+M[a*4+2]*p[2]+M[a*4+3];float d;
  if(type==0){float a=q[0]/r[0],b=q[1]/r[1],c=q[2]/r[2],k0=sqrtf(a*a+b*b+c*c),e=a/r[0],f=b/r[1],i=c/r[2],k1=sqrtf(e*e+f*f+i*i)+1e-9f;d=k0*(k0-1)/k1;if(k0<1e-4f)d=-fminf(r[0],fminf(r[1],r[2]));}
  else if(type==1){float a=fabsf(q[0])-r[0]+rd,b=fabsf(q[1])-r[1]+rd,c=fabsf(q[2])-r[2]+rd,A=fmaxf(a,0),B=fmaxf(b,0),C=fmaxf(c,0);d=sqrtf(A*A+B*B+C*C)+fminf(fmaxf(a,fmaxf(b,c)),0)-rd;}
  else if(type==2){float a=sqrtf(q[0]*q[0]+q[1]*q[1])-r[0]+rd,c=fabsf(q[2])-r[2]+rd,A=fmaxf(a,0),C=fmaxf(c,0);d=sqrtf(A*A+C*C)+fminf(fmaxf(a,c),0)-rd;}
  else d=q[2];float*o=D+((size_t)z*ny+y)*nx+x;*o=op==0?smin(*o,d,k):op==1?-smin(-*o,d,k):-smin(-*o,-d,k);}}
void strandG(int n,const float*p,int ns,const float*s,const float*s0,const float*fa,const int*sid,float*g,float*R,int*id,float*gap){
#pragma omp parallel for schedule(static,1024)
 for(int i=0;i<n;i++){float b=1e9f,b2=1e9f,bt=0;int bi=0;const float*v=p+i*3;for(int j=0;j<ns;j++){const float*q=s+j*8;float bx=q[3]-q[0],by=q[4]-q[1],bz=q[5]-q[2],ax=v[0]-q[0],ay=v[1]-q[1],az=v[2]-q[2],u=(ax*bx+ay*by+az*bz)/(bx*bx+by*by+bz*bz+1e-9f);u=u<0?0:u>1?1:u;ax-=bx*u;ay-=by*u;az-=bz*u;float d=sqrtf(ax*ax+ay*ay+az*az)-(q[6]+(q[7]-q[6])*u);if(d<b){if(sid[j]!=sid[bi])b2=b;b=d;bt=u;bi=j;}else if(sid[j]!=sid[bi]&&d<b2)b2=d;}
  const float*q=s+bi*8;float t[3]={q[3]-q[0],q[4]-q[1],q[5]-q[2]},L=sqrtf(t[0]*t[0]+t[1]*t[1]+t[2]*t[2])+1e-9f,o[3],a[3],l=0,dt=0;for(int k=0;k<3;k++){o[k]=v[k]-(q[k]+t[k]*bt);t[k]/=L;a[k]=fa[bi*6+k]*(1-bt)+fa[bi*6+3+k]*bt;dt+=a[k]*t[k];}for(int k=0;k<3;k++){a[k]-=dt*t[k];l+=a[k]*a[k];}l=1/sqrtf(l+1e-9f);for(int k=0;k<3;k++)a[k]*=l;
  float c[3]={t[1]*a[2]-t[2]*a[1],t[2]*a[0]-t[0]*a[2],t[0]*a[1]-t[1]*a[0]};g[i*3]=s0[bi]+bt*L;g[i*3+1]=o[0]*a[0]+o[1]*a[1]+o[2]*a[2];g[i*3+2]=o[0]*c[0]+o[1]*c[1]+o[2]*c[2];R[i]=q[6]+(q[7]-q[6])*bt;id[i]=sid[bi];gap[i]=b2-b;}}
