#include "LocalDatetimeDLL/LocalDatetime.h"
/* RelCalCoords checks: random dates on several calendars, printed for a separate calculation.  Usage: rc seed n file */
static uint64_t st;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
static int eq(CalCoords a,CalCoords b){return a.ccInit==0&&b.ccInit==0&&a.date.gigayear==b.date.gigayear&&a.date.year==b.date.year&&a.date.month==b.date.month&&a.date.dayOfMonth==b.date.dayOfMonth&&a.date.calendar==b.date.calendar&&a.time.hour==b.time.hour&&a.time.minute==b.time.minute&&a.time.second==b.time.second&&a.time.nanosecond==b.time.nanosecond&&a.time.attosecond==b.time.attosecond;}
static int eqr(RelCalCoords a,RelCalCoords b){return a.isNegative==b.isNegative&&a.gigayears==b.gigayears&&a.years==b.years&&a.months==b.months&&a.days==b.days&&a.hours==b.hours&&a.minutes==b.minutes&&a.seconds==b.seconds&&a.nanoseconds==b.nanoseconds&&a.attoseconds==b.attoseconds;}
static const uint32_t cals[]={0,0,0,1,2,17520902,15821209,19180131};
static CalCoords rc(int i,uint32_t cal){int y,g=0;switch(i%5){case 0:y=1+(int)rnd(4000);break;case 1:y=1580+(int)rnd(400);break;case 2:y=1900+(int)rnd(200);break;case 3:y=-(int)rnd(5000);break;default:g=(int)rnd(100)-13;y=(g<0?-1:1)*(int)rnd(800000000);if(!g&&rnd(2))y=-y;}
 if(cal>2&&(g>0||(g==0&&y>4000)))y=2000,g=0;if(cal>2&&g>0)g=0;
 return createCalCoords((int8_t)g,y,(uint8_t)(1+rnd(12)),(uint8_t)(rnd(4)?1+rnd(28):26+rnd(6)),(uint8_t)rnd(24),(uint8_t)rnd(60),(uint8_t)rnd(60),rnd(3)?rnd(1000000000):0,rnd(3)?rnd(1000000000):0,cal);}
int main(int c,char**v){long i,n=atol(v[2]),N=0,U=0,used=0,bad[6]={0},er=0,D=0;int sh=0;FILE*f=fopen(v[3],"w");char s1[130],s2[130],s3[130];(void)c;st=88172645463325252ULL^(uint64_t)atol(v[1])*7919;
 for(i=0;i<n;i++){uint32_t cal=cals[rnd(8)];CalCoords a=rc((int)i,cal),b,x;RelCalCoords r;int k=rnd(5);if(a.ccInit)continue;
  r=createRelCalCoords((uint8_t)(k==4?rnd(20):0),k==4?rnd(1000000000):k?rnd(300):0,rnd(15),k%2?rnd(60):k==2?rnd(200000):0,k>1?rnd(30):0,k>1?rnd(70):0,k>1?rnd(70):0,k>1?rnd(1000000000):0,k>1?rnd(1000000000):0,(uint8_t)rnd(2),99,0,(uint8_t)rnd(3));
  b=addRelCalToCalCoords(a,r);N++;
  /* without a convention, the result is reversible */
  {RelCalCoords q=r;CalCoords w;q.endOfMonth=EOMError;w=addRelCalToCalCoords(a,q);used=(w.ccInit!=0);if(!used&&!eq(w,b))bad[1]++;if(used&&r.endOfMonth!=EOMError){if(b.ccInit==0)U++;else if(b.ccInit==InvalidDayOfMonth){bad[5]++;if(sh++<6)printf("eom %s + %s\n",asStringCalCoords(a,s1),asStringRelCalCoords(r,s2));}}}
  if(b.ccInit==0){ if(!used&&!eq(subtractRelCalFromCalCoords(b,r),a)){bad[0]++;if(sh++<6)printf("rev %s + %s = %s\n",asStringCalCoords(a,s1),asStringRelCalCoords(r,s2),asStringCalCoords(b,s3));}
   if(createCalCoords(b.date.gigayear,b.date.year,b.date.month,b.date.dayOfMonth,b.time.hour,b.time.minute,b.time.second,b.time.nanosecond,b.time.attosecond,b.date.calendar).ccInit)bad[1]++;}else er++;
  if(cal==0&&a.date.gigayear==0&&a.date.year>1582&&a.date.year<6000&&k<4)fprintf(f,"%d | %d %d %d %d %d %d %u %u | %d %u %d %u %d %d %d %u %u | %d %d %d %d %d %d %d %u %u\n",r.endOfMonth,a.date.year,a.date.month,a.date.dayOfMonth,a.time.hour,a.time.minute,a.time.second,a.time.nanosecond,a.time.attosecond,r.isNegative,r.years,r.months,r.days,r.hours,r.minutes,r.seconds,r.nanoseconds,r.attoseconds,b.ccInit,b.date.year,b.date.month,b.date.dayOfMonth,b.time.hour,b.time.minute,b.time.second,b.time.nanosecond,b.time.attosecond);
  /* differences */
  x=rc((int)(rnd(3)?i:i+1),cal);if(x.ccInit)continue;r=diffCalCoords(x,a);D++;
  if(!eq(addRelCalToCalCoords(a,r),x)){bad[2]++;if(sh++<12)printf("diff %s - %s = %s\n",asStringCalCoords(x,s1),asStringCalCoords(a,s2),asStringRelCalCoords(r,s3));}
  if(!eqr(negateRelCalCoords(r),diffCalCoords(a,x)))bad[3]++;
  /* largest number of months: one more must be invalid or later */
  {RelCalCoords m=createRelCalCoords(r.gigayears,r.years,r.months+1u,0,0,0,0,0,0,0,99,0,EOMError);CalCoords lo=r.isNegative?x:a,hi=r.isNegative?a:x,t=addRelCalToCalCoords(lo,m);if(t.ccInit==0&&!isGreaterCalCoords(t,hi))bad[4]++;}}
 printf("added %ld (%ld do not exist), differences %ld | not reversed %ld invalid %ld diff %ld antisym %ld notlargest %ld conventions failed %ld | conventions used %ld\n",N,er,D,bad[0],bad[1],bad[2],bad[3],bad[4],bad[5],U);return 0;}
