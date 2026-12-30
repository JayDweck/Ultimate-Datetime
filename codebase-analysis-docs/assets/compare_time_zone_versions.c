#include "LocalDatetimeDLL/LocalDatetime.h"
/* Write results of the time zone functions, to compare two versions of the library.  Usage: dump part file */
static uint64_t st;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
static uint64_t H=1469598103934665603ULL;static void h(int64_t v){int k;for(k=0;k<8;k++){H^=(uint64_t)(v>>(8*k))&255;H*=1099511628211ULL;}}
static void hl(LocalCalCoordsDT l){h(l.lccInit);if(l.lccInit)return;h(l.cc.date.gigayear);h(l.cc.date.year);h(l.cc.date.month);h(l.cc.date.dayOfMonth);h(l.cc.date.calendar);h(l.cc.time.hour);h(l.cc.time.minute);h(l.cc.time.second);h(l.cc.time.nanosecond);h(l.cc.time.attosecond);h(l.bOrA);h(l.ambigS);h(l.ambigW);h(l.beforeFlag);h(l.frame);h(l.futureAdjust);h(l.timezoneIndex);h(l.periodIndex);h(l.sToWMinutes);h(strlen(l.timezone));}
int main(int c,char**v){int part=atoi(v[1]),z,i,j;FILE*f=fopen(v[2],"w");long n=0;(void)c;
 for(z=part;z<numTimeZones;z+=8){st=88172645463325252ULL^((uint64_t)z*7919);H=1469598103934665603ULL;
  for(j=0;j<maxNamesPerTimeZone;j++){h(strlen(TimeZones[z][j]));if(TimeZones[z][j][0])hl(createLocalCalCoordsDTFromUTCDatetime(createUTCDatetime(0,1990,7,4,1,2,3,0,0,99,0,0,1),TimeZones[z][j],2,0,1));}
  for(i=0;i<9000;i++){int y=i%9==0?(int)rnd(4000)-1500:1840+(int)rnd(210),m=1+rnd(12),d=1+rnd(31),hr=rnd(24),mi=30*rnd(2),fr=rnd(3),b=rnd(3);uint32_t cal=rnd(6)?0:rnd(2)?1:17520902;const char*tz=TimeZones[z][0];LocalCalCoordsDT l,k;UTCDatetime u;LocalDatetime a;
   if(i%3==1){static const int M[]={3,4,9,10,11,2};m=M[rnd(6)];hr=rnd(5);mi=rnd(60);y=1900+rnd(140);}
   l=createLocalCalCoordsDT(0,y,(uint8_t)m,(uint8_t)d,(uint8_t)hr,(uint8_t)mi,0,5,0,cal,tz,(uint8_t)fr,(uint8_t)b,1);hl(l);n++;
   u=createUTCDatetimeFromLocalCalCoordsDT(l,99,0);h(u.taiInit);if(!u.taiInit){h(u.tai.seconds);h(u.tai.attoseconds);}
   u=createUTCDatetime(0,y,(uint8_t)m,(uint8_t)d,(uint8_t)hr,(uint8_t)mi,0,5,0,99,0,0,1);k=createLocalCalCoordsDTFromUTCDatetime(u,tz,(uint8_t)fr,cal,1);hl(k);{uint8_t nf=(uint8_t)rnd(3);const char*nz=TimeZones[rnd(numTimeZones)][0]; /* separate, since compilers differ in the order they evaluate arguments */
    hl(translateLocalCalCoordsDT(l,nz,nf));}hl(translateToUniversal(l));
   a=createLocalDatetimeFromLocalCalCoordsDT(l,(int8_t)(i%4==0?3:99),0);h(a.ldtInit);if(!a.ldtInit){h(a.tzFields);h(a.tai.seconds);h(a.hour);h(a.dayOfMonth);hl(createLocalCalCoordsDTFromLocalDatetime(a));}}
  fprintf(f,"%d %s %016llx\n",z,TimeZones[z][0],(unsigned long long)H);}
 fclose(f);printf("%ld\n",n);return 0;}
