#include "UltimateDatetimeDLL/UltimateDatetime.h"
/* Adjust the UTCDatetimes saved by a different version of the library */
int main(int c,char**v){UTCDatetime a;FILE*r=fopen(v[1],"rb"),*t=fopen(v[2],"w");long n=0,again=0,frac=0;(void)c;
 while(fread(&a,sizeof a,1,r)==1){UTCDatetime b=adjustUTCDatetime(a),e=adjustUTCDatetime(b);int d=isEqualTicks(a.tai,b.tai)?0:isEqualTicks(b.tai,addRelTicksToTicks(a.tai,createRelTicks(0,1,0,0,0)))?1:9;
  if(!isEqualTicks(b.tai,e.tai)||b.second!=e.second||b.futureAdjust!=e.futureAdjust)again++;
  if(getNanosecond(a.tai)!=getNanosecond(b.tai)||getAttosecond(a.tai)!=getAttosecond(b.tai)||a.precision!=b.precision||a.uncertainty!=b.uncertainty)frac++;
  fprintf(t,"%d %d %d %d %d %d %d %d %d\n",b.taiInit,b.futureAdjust,b.year,b.month,b.dayOfMonth,b.hour,b.minute,b.second,d);n++;}
 printf("adjusted %ld not idempotent %ld fraction %ld\n",n,again,frac);return 0;}
