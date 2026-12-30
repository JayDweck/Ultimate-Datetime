#include "UltimateDatetimeDLL/UltimateDatetime.h"
/* UTC from 1958 through 1960.  Usage: ea seed n file */
static uint64_t st;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
int main(int c,char**v){long i,n=atol(v[2]),e[5]={0};FILE*f=fopen(v[3],"w");TAITicks E=createTicks(436320210,488068800,0,0),p,q;(void)c;st=88172645463325252ULL^(uint64_t)atol(v[1])*7919;
 for(i=0;i<n;i++){int y=1958+rnd(3),m=1+rnd(12),d=1+rnd(28),h=rnd(24),mi=rnd(60),s=rnd(60);uint32_t ns=rnd(1000000000),as=rnd(1000000000);UTCDatetime a,b;TAIRelTicks t;
  if(i%5==0){ns=as=999999999;if(rnd(2))as-=rnd(3);}if(i%5==1){ns=0;as=rnd(3);}if(i%20==0){y=1960;m=12;d=31;h=23;mi=s=59;}
  a=createUTCDatetime(0,y,(uint8_t)m,(uint8_t)d,(uint8_t)h,(uint8_t)mi,(uint8_t)s,ns,as,99,0,0,1);if(a.taiInit)e[0]++;t=diffTicks(a.tai,E);
  if(getUTCNanosecond(a)!=ns||getUTCAttosecond(a)!=as)e[1]++;
  b=deriveUTCDatetime(a.tai,99,0,1);if(!isEqualTicks(a.tai,b.tai)||b.year!=y||b.month!=m||b.dayOfMonth!=d||b.hour!=h||b.minute!=mi||b.second!=s)e[2]++;
  /* the next attosecond is later; any ticks can be derived to within 3 attoseconds */
  p=addRelTicksToTicks(a.tai,createRelTicks(0,0,0,1+rnd(3),0));b=deriveUTCDatetime(p,99,0,1);q=subtractRelTicksFromTicks(p,createRelTicks(0,0,0,3,0));if(isGreaterTicks(b.tai,p)||isLessTicks(b.tai,q))e[3]++;
  fprintf(f,"%d %d %d %d %d %d %u %u %u %u %u\n",y,m,d,h,mi,s,ns,as,getSeconds(t),getNanoseconds(t),getAttoseconds(t));}
 printf("n %ld init %ld fraction %ld derive %ld next %ld\n",n,e[0],e[1],e[2],e[3]);return 0;}
