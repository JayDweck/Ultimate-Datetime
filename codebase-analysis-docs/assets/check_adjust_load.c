#include "LocalDatetimeDLL/LocalDatetime.h"
/* Adjust the LocalDatetimes saved by a different version of the library */
int main(int c,char**v){LocalDatetime a;FILE*r=fopen(v[1],"rb"),*t=fopen(v[2],"w");long n=0,again=0,lcb=0;(void)c;
 while(fread(&a,sizeof a,1,r)==1){LocalDatetime b=adjustLocalDatetime(a),b2=adjustLocalDatetime(b);UTCDatetime u=createUTCDatetimeFromLocalDatetime(b);LocalCalCoordsDT l=createLocalCalCoordsDTFromLocalDatetime(b);TAIRelTicks x=diffTicks(b.tai,a.tai);long df;
  if(!isEqualTicks(b.tai,b2.tai)||b.tzFields!=b2.tzFields||b.hour!=b2.hour||b.second!=b2.second)again++;
  if(l.lccInit||l.cc.time.hour!=b.hour||l.cc.time.minute!=b.minute||l.cc.time.second!=b.second||l.bOrA!=getBOrA(b.tzFields)||l.sToWMinutes!=b.sToWMinutes||getLDTNanoSecond(b)!=getLDTNanoSecond(a)||getLDTAttosecond(b)!=getLDTAttosecond(a)||b.precision!=a.precision||b.uncertainty!=a.uncertainty)lcb++;
  {TAIRelDatetime rd=diffLocalDatetimes(b,a);df=rd.days*86400L+rd.hours*3600+rd.minutes*60+rd.seconds;if(isNegativeRelTicks(x))df=-df;}
  fprintf(t,"%d %d %d %d %d %d %d %d %d %d %d %d %d %d %ld\n",b.ldtInit,getBOrA(b.tzFields),b.year,b.month,b.dayOfMonth,b.hour,b.minute,b.second,u.year,u.month,u.dayOfMonth,u.hour,u.minute,u.second,df);n++;}
 printf("adjusted %ld, not idempotent %ld, inconsistent %ld\n",n,again,lcb);return 0;}
