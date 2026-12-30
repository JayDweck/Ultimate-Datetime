#include "UltimateDatetimeDLL/UltimateDatetime.h"
/* Save UTCDatetimes with the current library, and check that adjusting them now changes nothing */
static uint64_t st=777;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
int main(int c,char**v){long i,bad=0,inv=0,n=0;FILE*r=fopen(v[1],"wb"),*t=fopen(v[2],"w");(void)c;
 for(i=0;i<300000;i++){int y=1600+(int)rnd(1400),m=1+(int)rnd(12),d=1+(int)rnd(28),h=(int)rnd(24),mi=(int)rnd(60),s=(int)rnd(60),k=i%6;
  if(k==1){y=2027;m=6+(int)rnd(2);d=m==6?29+(int)rnd(2):1+(int)rnd(2);}
  if(k==2){y=2027;if(rnd(2)){m=6;d=30;h=23;mi=59;s=50+(int)rnd(10);}else{m=7;d=1;h=mi=0;s=(int)rnd(10);}}
  if(k==3){int q=(int)rnd(27);if(rnd(2)){y=UTCLeapDates[q][0];m=UTCLeapDates[q][1];d=UTCLeapDates[q][2];h=23;mi=59;s=50+(int)rnd(11);}else y=1958+(int)rnd(16);}
  if(k==4){if(rnd(2)){y=2399;m=12;d=31;h=23;mi=59;s=50+(int)rnd(10);}else{y=2400;m=d=1;h=mi=0;s=(int)rnd(10);}}
  if(k==5&&i%4==1)y=1950+(int)rnd(500);
  UTCDatetime a=createUTCDatetime(0,y,(uint8_t)m,(uint8_t)d,(uint8_t)h,(uint8_t)mi,(uint8_t)s,rnd(1000000000),rnd(1000000000),(int8_t)(i%5?99:-2),(int8_t)(i%5?0:5),0,(uint8_t)(1+rnd(2))),b;
  if(a.taiInit){inv++;continue;}b=adjustUTCDatetime(a);n++;
  if(b.taiInit||!isEqualTicks(a.tai,b.tai)||b.year!=a.year||b.month!=a.month||b.dayOfMonth!=a.dayOfMonth||b.hour!=a.hour||b.minute!=a.minute||b.second!=a.second||b.futureAdjust!=a.futureAdjust||b.precision!=a.precision||b.uncertainty!=a.uncertainty){if(bad++<5)printf("noop %d %d %d %d:%d:%d fa %d %d\n",y,m,d,h,mi,s,a.futureAdjust,b.futureAdjust);}
  fwrite(&a,sizeof a,1,r);fprintf(t,"%d %d %d %d %d %d %d\n",a.futureAdjust,a.year,a.month,a.dayOfMonth,a.hour,a.minute,a.second);}
 printf("saved %ld invalid %ld changed %ld\n",n,inv,bad);return 0;}
