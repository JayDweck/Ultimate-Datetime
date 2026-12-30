#include "LocalDatetimeDLL/LocalDatetime.h"
/* RelCalCoords with UTCDatetimes and LocalDatetimes: the calendar fields must match the CalCoords result, and be reversible.  Usage: ru seed n */
static uint64_t st;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
static int eq(CalCoords a,CalCoords b){return a.date.gigayear==b.date.gigayear&&a.date.year==b.date.year&&a.date.month==b.date.month&&a.date.dayOfMonth==b.date.dayOfMonth&&a.time.hour==b.time.hour&&a.time.minute==b.time.minute&&a.time.second==b.time.second&&a.time.nanosecond==b.time.nanosecond&&a.time.attosecond==b.time.attosecond;}
static CalCoords ucc(UTCDatetime u){return createCalCoords(u.gigayear,u.year,u.month,u.dayOfMonth,u.hour,u.minute,u.second,getNanosecond(u.tai),getAttosecond(u.tai),0);}
int main(int c,char**v){long i,n=atol(v[2]),U=0,ue=0,ub=0,urev=0,lp=0,L=0,skip=0,le=0,lb=0,lrev=0,rep=0;int sh=0;char s1[130],s2[130],s3[130];(void)c;st=88172645463325252ULL^(uint64_t)atol(v[1])*7919;
 for(i=0;i<n;i++){int y=i%3==0?1955+(int)rnd(20):1850+(int)rnd(200);CalCoords a=createCalCoords(0,y,(uint8_t)(1+rnd(12)),(uint8_t)(1+rnd(31)),(uint8_t)rnd(24),(uint8_t)rnd(60),(uint8_t)rnd(60),rnd(1000000000),rnd(1000000000),0),b;int k=rnd(3);RelCalCoords r;UTCDatetime u,w;
  if(rnd(40)==0){int q=(int)rnd(27);a=createCalCoords(0,UTCLeapDates[q][0],(uint8_t)UTCLeapDates[q][1],(uint8_t)UTCLeapDates[q][2],23,59,60,5,6,0);}
  if(a.ccInit)continue;r=createRelCalCoords(0,rnd(20),rnd(12),k?rnd(40):0,k==2?rnd(24):0,k==2?rnd(60):0,k==2?rnd(60):0,k==2?rnd(1000000000):0,k==2?rnd(1000000000):0,(uint8_t)rnd(2),99,0,EOMError);
  b=addRelCalToCalCoords(a,r);
  u=createUTCDatetimeFromCalCoords(a,99,0,1);if(u.taiInit){ue++;continue;}
  w=addRelCalToUTCDatetime(u,r,1);U++;
  if(b.ccInit){if(w.taiInit!=b.ccInit)ub++;}else if(b.time.second==60&&w.taiInit==NotALeapSecond)lp++;else if(w.taiInit||!eq(ucc(w),b)){ub++;if(sh++<5)printf("utc %s + %s = %s init %x\n",asStringCalCoords(a,s1),asStringRelCalCoords(r,s2),asStringCalCoords(ucc(w),s3),w.taiInit);}
  else if(a.time.second!=60){UTCDatetime z=subtractRelCalFromUTCDatetime(w,r,1);if(z.taiInit||!isEqualTicks(z.tai,u.tai))urev++;}
  if(a.time.second==60)continue;
  {const char*tz=TimeZones[rnd(numTimeZones)][0];uint8_t fr=(uint8_t)(rnd(4)?2:rnd(2));LocalDatetime x=createLocalDatetimeFromUTCDatetime(u,tz,fr,0,1),t,z;LocalCalCoordsDT lx,g;
   if(x.ldtInit)continue;lx=createLocalCalCoordsDTFromLocalDatetime(x);b=addRelCalToCalCoords(lx.cc,r);t=addRelCalToLocalDatetime(x,r,1);L++;
   if(b.ccInit){if(t.ldtInit!=b.ccInit)lb++;le++;continue;}
   if(t.ldtInit==InvalidDatetime){ /* must be skipped: no instant within 2 days has this local time */
     g=createLocalCalCoordsDTFromCalCoords(b,tz,fr,1,1);if(g.lccInit!=InvalidDatetime)lb++;skip++;continue;}
   g=createLocalCalCoordsDTFromLocalDatetime(t);
   if(t.ldtInit||!eq(g.cc,b)||strcmp(g.timezone,lx.timezone)||g.frame!=fr){lb++;if(sh++<10)printf("loc %s + %s init %x\n",asStringLocalDatetime(x,s1),asStringRelCalCoords(r,s2),t.ldtInit);continue;}
   z=subtractRelCalFromLocalDatetime(t,r,1);if(getBOrA(x.tzFields)||getBOrA(t.tzFields)||getBOrA(z.tzFields)){rep++;continue;}
   if(z.ldtInit||!isEqualTicks(z.tai,x.tai)){lrev++;if(sh++<15)printf("lrev %s + %s init %x\n",asStringLocalDatetime(x,s1),asStringRelCalCoords(r,s2),z.ldtInit);}}}
 printf("utc %ld wrong %ld notreversed %ld leap-second-lost %ld badinput %ld | local %ld wrong %ld nodate %ld skipped %ld repeated %ld notreversed %ld\n",U,ub,urev,lp,ue,L,lb,le,skip,rep,lrev);return 0;}
