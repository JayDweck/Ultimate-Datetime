#include "LocalDatetimeDLL/LocalDatetime.h"
/* UTC from 1961 through 1971.  Writes TAI values for a separate calculation, and checks round trips, order, differences and sums.  Usage: eu seed n file */
static uint64_t st;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
static const int J[14][3]={{1961,1,1},{1961,8,1},{1962,1,1},{1963,11,1},{1964,1,1},{1964,4,1},{1964,9,1},{1965,1,1},{1965,3,1},{1965,7,1},{1965,9,1},{1966,1,1},{1968,2,1},{1972,1,1}};
static int cmpf(UTCDatetime a,UTCDatetime b){
#define C(x,y) if((x)!=(y))return (x)<(y)?-1:1;
 C(a.year,b.year)C(a.month,b.month)C(a.dayOfMonth,b.dayOfMonth)C(a.hour,b.hour)C(a.minute,b.minute)C(a.second,b.second)C(getUTCNanosecond(a),getUTCNanosecond(b))C(getUTCAttosecond(a),getUTCAttosecond(b))return 0;}
static UTCDatetime near(int k,int ms){UTCDatetime u=createUTCDatetime(0,J[k][0],J[k][1],J[k][2],0,0,0,0,0,99,0,0,1);uint32_t ns=rnd(1000000000),as=rnd(1000000000);double x=((double)rnd(2000000)/1000000-1)*ms/1000;int before=x<0;double f=before?1+x:x;
 if(rnd(8)==0){ns=as=0;f=(double)(rnd(21))/20*(before?1:0);if(f>=1)f=0.95;}else ns=ns%1000;ns=(uint32_t)(((uint64_t)(f*1000000+0.5)*1000+ns)%1000000000);
 if(!before){u=createUTCDatetime(0,J[k][0],J[k][1],J[k][2],0,0,0,ns,as,99,0,0,1);return u;}
 {int d=J[k][2],m=J[k][1]-1,y=J[k][0];static const int L[13]={31,31,28,31,30,31,30,31,31,30,31,30,31};(void)d;if(m==0){m=12;y--;}d=L[m];if(m==2&&y%4==0)d=29;return createUTCDatetime(0,y,m,d,23,59,59,ns,as,99,0,0,1);}}
static UTCDatetime rn(int i){if(i%4==0)return near(rnd(2)?1:12,120);if(i%4==1)return near(1+rnd(13),200);return createUTCDatetime(0,1961+rnd(11),(uint8_t)(1+rnd(12)),(uint8_t)(1+rnd(28)),(uint8_t)rnd(24),(uint8_t)rnd(60),(uint8_t)rnd(60),rnd(1000000000),rnd(1000000000),99,0,0,1);}
static int pos(UTCDatetime u){int r;UTCDatetime d;(void)d;for(r=0;r<2;r++);return isBeforeBackwardJump(u);}
int main(int c,char**v){long i,n=atol(v[2]),e[12]={0},eqz=0,N=0,amb=0,P=0,ac=0;int sh=0;FILE*f=fopen(v[3],"w");char s1[130],s2[130],s3[130];TAITicks E=createTicks(436320210,582763200,0,0);(void)c;st=88172645463325252ULL^(uint64_t)atol(v[1])*7919;
 for(i=0;i<n;i++){UTCDatetime a=rn((int)i),b,d;TAIRelTicks t;if(a.taiInit)e[0]++;N++;t=diffTicks(a.tai,E);amb+=pos(a);
  if(a.year>1960)fprintf(f,"%d %d %d %d %d %d %u %u %u %u %u\n",a.year,a.month,a.dayOfMonth,a.hour,a.minute,a.second,getUTCNanosecond(a),getUTCAttosecond(a),getSeconds(t),getNanoseconds(t),getAttoseconds(t));
  /* created fields must be returned by the ticks */
  d=deriveUTCDatetimeNearJump(a.tai,99,0,1,isBeforeBackwardJump(a));if(cmpf(a,d)||!isEqualTicks(a.tai,d.tai))e[1]++;
  b=createUTCDatetime(0,a.year,a.month,a.dayOfMonth,a.hour,a.minute,a.second,getUTCNanosecond(a),getUTCAttosecond(a),99,0,0,1);if(!isEqualTicks(a.tai,b.tai)){e[2]++;if(sh++<4)printf("rt %s\n",asStringUTCDatetime(a,s1,0));}
  if(i%4==0){int k=a.year<1965?1:12;b=near(rnd(5)?k:13-k,120);}else b=rn((int)(i/4));
  {int o=cmpf(a,b),q=isGreaterMidpointUTCDatetimes(a,b)?1:isLessMidpointUTCDatetimes(a,b)?-1:0;TAIRelDatetime r=diffUTCDatetimes(a,b);UTCDatetime z;int same;P++;
   if(o!=q){e[3]++;if(sh++<8)printf("order %s | %s %d %d\n",asStringUTCDatetime(a,s1,0),asStringUTCDatetime(b,s2,0),o,q);}
   if((o<0)!=isNegativeRelTicks(r.relTicks))e[4]++;
   if((o==0)!=isEqualMidpointUTCDatetimes(a,b)||(o<0)!=mustBeLessUTCDatetimes(a,b)||(o>0)!=mustBeGreaterUTCDatetimes(a,b))e[5]++;
   {TAIRelDatetime r2=diffUTCDatetimes(b,a);if(!isEqualRelTicks(r2.relTicks,negateRelTicks(r.relTicks))){if(o==0)eqz++;else{e[6]++;printf("anti %s | %s\n",asStringUTCDatetime(a,s1,0),asStringUTCDatetime(b,s2,0));}}}
   z=addRelToUTCDatetime(b,r,1);same=cmpf(z,a);if(same){int k;for(k=1;k<=2;k++);ac++;if(0)printf("not inverse: %s from %s gives %s\n",asStringUTCDatetime(a,s1,0),asStringUTCDatetime(b,s2,0),asStringUTCDatetime(z,s3,0));
     {TAIRelDatetime w=diffUTCDatetimes(z,a);TAIRelTicks x=isNegativeRelTicks(w.relTicks)?negateRelTicks(w.relTicks):w.relTicks;if(getSeconds(x)>0||getNanoseconds(x)>200000001)e[7]++;}}
   z=subtractRelFromUTCDatetime(a,r,1);if(cmpf(z,b)){TAIRelDatetime w=diffUTCDatetimes(z,b);TAIRelTicks x=isNegativeRelTicks(w.relTicks)?negateRelTicks(w.relTicks):w.relTicks;if(getSeconds(x)>0||getNanoseconds(x)>200000001)e[8]++;}}
  /* local */
  {static const char*tz[]={"America/New_York","Asia/Kolkata","Europe/London","Africa/Monrovia"};LocalDatetime x=createLocalDatetimeFromUTCDatetime(a,tz[i%4],2,0,1),y=createLocalDatetimeFromUTCDatetime(b,tz[(i/4)%4],2,0,1),w=translateLocalDatetime(x,"Asia/Tokyo",2);UTCDatetime g=createUTCDatetimeFromLocalDatetime(w);
   if(x.ldtInit||w.ldtInit||cmpf(g,a)){e[9]++;if(sh++<12)printf("loc %s %s\n",asStringUTCDatetime(a,s1,0),asStringLocalDatetime(x,s2));}
   {LocalCalCoordsDT l=createLocalCalCoordsDTFromLocalDatetime(x);if(l.lccInit||l.cc.time.second!=x.second||l.cc.time.nanosecond!=getLDTNanoSecond(x)||l.cc.time.attosecond!=getLDTAttosecond(x))e[10]++;}
   {int A=isLessMidpointLocalDatetimes(x,y)!=(cmpf(a,b)<0),B=!isEqualRelTicks(diffLocalDatetimes(x,y).relTicks,diffUTCDatetimes(a,b).relTicks);LocalDatetime q=addRelToLocalDatetime(x,diffUTCDatetimes(b,a),1);UTCDatetime q1=createUTCDatetimeFromLocalDatetime(q),q2=addRelToUTCDatetime(a,diffUTCDatetimes(b,a),1);int D=cmpf(q1,q2);
    if(A||B||D){if(e[11]++<6)printf("lop %d %d %d: %s + -> %s | %s (tai equal %d)\n",A,B,D,asStringUTCDatetime(a,s1,0),asStringUTCDatetime(q1,s2,0),asStringUTCDatetime(q2,s3,0),isEqualTicks(q1.tai,q2.tai));}}}
 }
 printf("zero %ld ",eqz);printf("n %ld before-jump %ld init %ld derive %ld create %ld order %ld sign %ld must %ld antisym %ld add>0.2s %ld sub>0.2s %ld local %ld lcc %ld localops %ld | sums not exact %ld of %ld\n",N,amb,e[0],e[1],e[2],e[3],e[4],e[5],e[6],e[7],e[8],e[9],e[10],e[11],ac,P);return 0;}
