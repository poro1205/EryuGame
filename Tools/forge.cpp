// Offline flipbook baker. From the project root:
// g++ -std=c++17 -O3 Tools/forge.cpp -lz -o /tmp/forge && /tmp/forge
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <vector>
#include <zlib.h>
using namespace std;
constexpr double pi=M_PI;
double sq(double a){return a*a;}
double sat(double a){return clamp(a,0.,1.);}
double S(double a,double b,double x){double v=sat((x-a)/(b-a));return v*v*(3-2*v);}
double line(double x,double w){return 1/(1+sq(x/w));}
double lattice(int x,int y){
    uint32_t k=uint32_t(x)*1597334677u+uint32_t(y)*3812015801u;
    k^=k>>16;k*=0x7feb352d;k^=k>>15;k*=0x846ca68b;k^=k>>16;
    return k/2147483648.-1;
}
double noise(double x,double y){
    int i=floor(x),j=floor(y);
    double a=S(0,1,x-i),b=S(0,1,y-j);
    return ((1-a)*lattice(i,j)+a*lattice(i+1,j))*(1-b)+((1-a)*lattice(i,j+1)+a*lattice(i+1,j+1))*b;
}
double fb(double x,double y){
    return noise(x,y)*.62+noise(x*2.12+8,y*2.08)*.31+noise(x*4.4,y*4.3)*.16+noise(x*9,y*9)*.08;
}
struct Ink{
    double r=0,g=0,b=0,a=0;
    void over(double R,double G,double B,double A){
        A=sat(A);
        r=r*(1-A)+R*A;g=g*(1-A)+G*A;b=b*(1-A)+B*A;a+=A*(1-a);
    }
    void flame(double f,double alpha=1){
        double R=.93+.07*S(0,.17,f),G=.045+.16*S(.09,.13,f)+.3*S(.24,.28,f)+.33*S(.48,.52,f)+.16*S(.68,.86,f);
        double B=.06+.16*S(.42,.56,f)+.67*S(.69,.89,f);
        over(R,G,B,alpha*S(-.045,.065,f));
    }
};
Ink sweep(double u,double v,double t,bool fire){
    Ink c;
    double x=u*1.66-.34,y=(v-.5)*2.49;
    double r=hypot(x,y),a=atan2(y,x);
    double push=S(-.035,.25,t),decay=S(.34,1,t);
    double tip=-.96+2.84*S(-.055,.265,t);
    double tail=-1.88+.57*t+1.5*decay;
    double len=S(tail,tail+.93,a)*S(tip,tip-.56,a);
    double path=.22+.72*push+.108*t-.117*sq(a*.78);
    if(len<=0 || r>1.24)return c;
    double env=S(-.04,.103,t)*S(1.04,.72,t)*S(-.33,-.14,x)*S(1.22,1.05,r);
    double rad=r-path;
    double warp=fb(5*r-2*t,4*a-7*t);
    double curl=fb(16*r+warp*2-3*t,6*a+warp*1.38-12*t);
    double comb=fb(60*r+warp*2,5*a-9*t);
    double bristle=.028*comb+.057*curl;
    double tear=decay*(.28+.19*warp+.3*curl+.18*comb);
    double d=rad-.012*warp-.025*curl*decay;
    double fade=env*len*S(1.22,1.09,r)*S(0,.15,r)*S(1.21,1.12,x);
    double thickness=len*(.23+.09*push)*(1-.69*decay);
    if(fire){
        c.over(1,.18,.015,.68*fade*line(d+.065,.18));
        double outer=(.8*thickness-abs(d+.074)+bristle+.135*warp+.048*comb-tear);
        c.flame(outer*1.83,env*sqrt(len));
        double core=thickness*.43-abs(d+.034)+.16*bristle-.5*tear;
        c.flame(.34+core*5,env*S(-.009,.005,core)*sqrt(len));
        double edge=d-.055*len+.007*comb;
        c.over(1,1,.76,env*line(edge,.012*len+.0001)*S(.06,0,tear)*1.4);
        for(int i=0;i<4;i++){
            double k=d+.12+i*.054+.048*sin(a*3.1-6*t+i)+.022*curl;
            double visible=S(-.33,.45,comb+.6*sin(i+3*a-13*t)-3*decay);
            c.flame(.73-.122*i+.3*comb,visible*fade*line(k,.008+.005*warp)*1.8);
        }
    }else{
        double w=(d+.023)*1.5+.006*comb;
        double z=S(.11,.02,tear);
        c.over(.3,.61,1,fade*line(w,.16));
        c.over(.68,.97,1,fade*S(.19,.02,abs(w))*z);
        c.over(1,.99,.85,fade*S(.082*len,.048*len,abs(w))*1.6*z);
        for(int i=-2;i<=2;i++){
            double k=w+.119*i+sin(a*3+i*2-4*t)*.042;
            c.over(1,.8+.1*i,.46+.2*i,fade*line(k,.009)*S(-.5,.1,comb+sin(a*4+i-6*t))*z*1.7);
        }
    }
    c.a*=S(1,.86,t);
    c.r*=S(1,.86,t);c.g*=S(1,.86,t);c.b*=S(1,.86,t);
    return c;
}

Ink eruption(double u,double v,double t){
    Ink c;
    double x=u*2-1,h=(.83-v)*2.4;
    double edge=S(1,.85,abs(x))*S(1.99,1.74,h)*S(-.38,-.16,h);
    edge*=S(1.03,.67,hypot(x,min(h,0.)*2));
    if(edge<=0)return c;
    double rise=S(-.06,.28,t),fall=S(.36,.91,t);
    double whorl=fb(x*4+11,h*2.8-6*t);
    double drift=fb(x*7.5+1.8*whorl,h*3.8-12*t);
    double q=x+.071*whorl+.035*sin(h*9-21*t)*h;
    double flame=fb(11*q+2*drift,h*3.2-11*t+.62*whorl);
    double detail=fb(31*q+drift*3,h*10-26*t);
    double burst=S(.0,.37,t),front=.11+.75*burst;
    double energy=S(1,.61,t)*S(-.06,.11,t);
    double ash=fb(6*x+whorl*1.5,4*h-5*t+.65*drift);
    double smoke=.42+.18*ash+.18*whorl-hypot(x*.92,(h-.18-t*1.18)*.62);
    c.over(.24+.18*ash,.19+.13*ash,.29+.12*drift,S(.0,.09,smoke)*S(.26,.55,t)*S(1,.71,t)*.68);
    double body=.32+.08*rise-.103*h-.118*abs(h-.43)-abs(q)+.103*whorl+.11*drift+.092*flame+.046*detail;
    double top=(.24+1.41*rise-h)+.24*whorl+.26*flame;
    body=min({body,top*.49,h+.074+.05*whorl})-fall*(.52+.36*whorl+.18*drift);
    double side=abs(x)-front*.69;
    double cloud=.30*burst-hypot(side*.85,(h-.11-.34*t)*.7)+.126*whorl+.12*drift+.054*detail-.45*S(.28,.75,t);
    double jet=(.089-abs(abs(q)-.125-.44*h)+.074*flame+.065*whorl);
    jet=min(jet,.28+burst*.76-h+.16*whorl)-.25*S(.24,.57,t);
    double crest=.148-.82*abs(h-.17*abs(x)-.51*sq(x))+.085*detail+.09*drift-.36*S(.27,.56,t);
    crest=min(crest,front-.06-abs(x)+.08*whorl);
    double f=max({body,cloud,jet,crest})*2.35;
    double base=hypot(x,h*2.75);
    c.over(1,.19,.016,.48*energy*line(base,.62));
    c.over(1,.36,.018,.5*energy*line(x,.55)*S(1.9,.2,abs(h)*1.2));
    c.flame(f,S(-.16,.0,h)*S(1,.69,t));
    // Bright upward striations travel faster than the outer rolling lobes.
    double stream=.16-abs(q+.063*drift)+.07*flame+.046*detail+.12*whorl-.48*fall;
    c.flame(.76+stream*1.65,S(.0,.024,stream)*S(.0,.1,f)*S(1.5,.42,h)*energy);
    double shock=abs(base-front+.037*whorl);
    c.flame(.74+flame*.3,line(shock,.029)*S(.58,.2,t));
    c.over(1,.99,.77,line(base,.38)*S(.48,.09,t)*1.3);
    c.a*=edge;c.r*=edge;c.g*=edge;c.b*=edge;
    return c;
}
Ink brand(double u,double v,double t){
    Ink c;
    double x=(u-.5)*2,y=(v-.5)*2,r=hypot(x,y),a=atan2(y,x);
    if(r>.998)return c;
    double sweep=(a+pi)/(pi*2);
    double reveal=S(-.02,.13,t)*S(sweep-.13,sweep+.02,t*1.55);
    double petal=.32+.38*pow(abs(cos(4*a+1.2*t)),1.7);
    double spire=abs(remainder(a,pi/4))*.95+abs(r-.785)*.62;
    double rune=abs(remainder(a,pi/24));
    double k=line(r-.93,.006)+line(r-.884,.011)+line(r-.728,.006)+line(r-.69,.006);
    k+=line(r-petal,.009)+line(r-.25,.011)+line(spire-.103,.009);
    k+=S(.03,.012,abs(r-.814+sin(48*a)*.029))*S(.06,.031,rune);
    k+=line(rune,.008)*S(.061,.041,abs(r-.804));
    k+=line(abs(remainder(a+.41*t,pi/4))*r,.006)*S(.16,.01,abs(r-.25));
    k+=line(r-.958,.005)*S(.3,.92,cos(8*a-3*t));
    c.over(.94,.14,.01,reveal*.43*S(1,.62,r));
    c.over(1,.51,.025,reveal*sat(2.7*k));
    c.over(1,1,.68,reveal*sat(1.14*k));
    return c;
}
Ink flint(double u,double v,double t,bool blade){
    Ink c;
    double x=u*2-1,y=v*2-1,r=hypot(x,y),a=atan2(y,x);
    if(blade){
        double h=(.82-v)*1.3,drift=fb(x*5,h*4-9*t);
        double f=.17-abs(x+.097*drift)+.16*drift+.12*fb(13*x+drift,h*5-16*t);
        f=min({f,h+.05,.81+.22*drift-h});
        c.over(1,.34,.01,.49*line(x,.41)*S(.96,.6,h)*S(-.21,.07,h));
        c.flame(3.7*f);
    }else{
        double spoke=pow(abs(cos(3*a+.4)),24.);
        double rays=.3*spoke+.34*pow(abs(sin(5*a+.2)),45.)+.13*noise(22*a,1);
        double rad=.14+.72*S(-.06,.94,t);
        c.over(1,.42,.05,line(r,.32)*S(.78,0,t));
        c.flame(.79-.28*t,line(r-rad,.022)*S(.85,.12,t));
        c.flame(.95-.34*t,S(.036,.0,r-.15-rays-.31*t)*S(-.04,.04,r-t*.77+.23)*S(1,.35,t));
    }
    return c;
}
using Bytes=vector<uint8_t>;
void put32(Bytes &b,uint32_t n){for(int i=3;i>=0;i--)b.push_back(n>>(8*i));}
void chunk(Bytes& file,const char* id,const Bytes& data){
    put32(file,data.size());size_t offset=file.size();
    file.insert(file.end(),id,id+4);file.insert(file.end(),data.begin(),data.end());
    put32(file,crc32(0,file.data()+offset,file.size()-offset));
}
template<class Brush>void bake(const char* name,int w,int h,int cols,int rows,Brush brush){
    int W=w*cols,H=h*rows;
    Bytes raw((W*4+1)*H);
    for(int i=0;i<cols*rows;i++)for(int y=2;y<h-2;y++)for(int x=2;x<w-2;x++){
        Ink c=brush((x+.5)/w,(y+.5)/h,(i+.25)/(cols*rows));
        if(c.a<.013)continue;
        auto p=&raw[(i/cols*h+y)*(W*4+1)+1+(i%cols*w+x)*4];
        p[0]=round(255*sat(c.r/c.a));p[1]=round(255*sat(c.g/c.a));p[2]=round(255*sat(c.b/c.a));p[3]=round(255*sat(c.a));
    }
    Bytes file={137,80,78,71,13,10,26,10},header;
    put32(header,W);put32(header,H);header.insert(header.end(),{8,6,0,0,0});
    chunk(file,"IHDR",header);
    uLongf n=compressBound(raw.size());Bytes buf(n);
    if(compress2(buf.data(),&n,raw.data(),raw.size(),6)!=Z_OK)abort();
    buf.resize(n);chunk(file,"IDAT",buf);chunk(file,"IEND",{});
    FILE* out=fopen(name,"wb");if(!out || fwrite(file.data(),1,file.size(),out)!=file.size()||fclose(out))abort();
}
int main(){
    bake("Assets/Art/arc.png",320,480,6,4,[](double x,double y,double t){return sweep(x,y,t,true);});
    bake("Assets/Art/cut.png",160,240,4,4,[](double x,double y,double t){return sweep(x,y,t,false);});
    bake("Assets/Art/eruption.png",400,480,8,4,eruption);
    bake("Assets/Art/sigil.png",384,384,4,4,brand);
    bake("Assets/Art/ignite.png",96,160,4,4,[](double x,double y,double t){return flint(x,y,t,true);});
    bake("Assets/Art/impact.png",160,160,4,3,[](double x,double y,double t){return flint(x,y,t,false);});
}
