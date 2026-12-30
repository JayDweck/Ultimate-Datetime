#include "LocalDatetimeDLL/LocalDatetime.h"
/* LocalDatetime checks at the UTC times in a file: zone y m d h mi s offset */
static int same(LocalCalCoordsDT a,LocalCalCoordsDT b){return a.lccInit==0&&b.lccInit==0&&a.timezoneIndex==b.timezoneIndex&&a.frame==b.frame&&a.bOrA==b.bOrA&&a.cc.date.calendar==b.cc.date.calendar&&a.cc.date.year==b.cc.date.year&&a.cc.date.month==b.cc.date.month&&a.cc.date.dayOfMonth==b.cc.date.dayOfMonth&&a.cc.time.hour==b.cc.time.hour&&a.cc.time.minute==b.cc.time.minute&&a.cc.time.second==b.cc.time.second&&a.cc.time.nanosecond==b.cc.time.nanosecond&&a.cc.time.attosecond==b.cc.time.attosecond&&a.sToWMinutes==b.sToWMinutes&&a.periodIndex==b.periodIndex;}
int main(int c,char**v){static char z[100],b1[200],b2[200];static const char*o[]={"America/New_York","Asia/Kolkata","Pacific/Apia","UTC"};int y,m,d,h,mi,s,f,k,n=0,sh=0;long of,e[12]={0},N=0,R=0,rmid=0,rlate=0;FILE*fp=fopen(v[1],"r");
 while(fscanf(fp,"%99s %d %d %d %d %d %d %ld",z,&y,&m,&d,&h,&mi,&s,&of)==8){n++;if(n%3)continue;f=n/3%3;uint32_t cal=(n/9%4==1)?1:0;
  UTCDatetime u=createUTCDatetime(0,y,m,d,h,mi,s,123456789,987654321,99,0,0,1);LocalCalCoordsDT l=createLocalCalCoordsDTFromUTCDatetime(u,z,(uint8_t)f,cal,1);LocalDatetime a=createLocalDatetimeFromUTCDatetime(u,z,(uint8_t)f,cal,1);N++;
  if(a.ldtInit||l.lccInit){e[0]++;if(sh++<5)printf("init %s %d-%d-%d f%d %x %x\n",z,y,m,d,f,a.ldtInit,l.lccInit);continue;}
  LocalCalCoordsDT l2=createLocalCalCoordsDTFromLocalDatetime(a);if(!same(l,l2))e[1]++;
  if(getLDTNanoSecond(a)!=l.cc.time.nanosecond||getLDTAttosecond(a)!=l.cc.time.attosecond){e[2]++;if(sh++<5)printf("ns %s %d f%d %u %u\n",z,y,f,getLDTNanoSecond(a),l.cc.time.nanosecond);}
  if(!isEqualTicks(createUTCDatetimeFromLocalDatetime(a).tai,u.tai))e[3]++;
  if(strcmp(getLDTTimeZoneName(a),z))e[4]++;
  if(getBOrA(a.tzFields)!=l.bOrA||getFrame(a.tzFields)!=l.frame)e[5]++;
  LocalDatetime q=createLocalDatetime(l.cc.date.gigayear,l.cc.date.year,l.cc.date.month,l.cc.date.dayOfMonth,l.cc.time.hour,l.cc.time.minute,l.cc.time.second,l.cc.time.nanosecond,l.cc.time.attosecond,99,0,cal,z,(uint8_t)f,l.bOrA,1);
  if(q.ldtInit||memcmp(&q.tai,&a.tai,sizeof q.tai)||q.tzFields!=a.tzFields||q.hour!=a.hour){e[6]++;if(sh++<8)printf("elem %s %d-%d-%d %d:%d f%d init %x tz %x %x %s\n",z,y,m,d,h,mi,f,q.ldtInit,q.tzFields,a.tzFields,asStringLocalDatetime(a,b1));}
  for(k=0;k<4;k++){LocalDatetime t=translateLocalDatetime(a,o[k],2),w=translateLocalDatetime(t,z,(uint8_t)f);if(t.ldtInit||w.ldtInit||!isEqualTicks(w.tai,a.tai)||w.hour!=a.hour||w.dayOfMonth!=a.dayOfMonth||w.tzFields!=a.tzFields)e[7]++;}
  asStringLocalCalCoordsDT(l,b1);asStringLocalDatetime(a,b2);if(strlen(b2)<20||strcmp(strstr(b1,z)?strstr(b1,z):"",strstr(b2,z)?strstr(b2,z):""))e[8]++;
  {int p;for(p=2;p<=5;p++){LocalDatetime r=createLocalDatetimeFromLocalCalCoordsDT(l,(int8_t)p,1);R++;if(r.ldtInit){e[9]++;if(sh++<12)printf("round p%d init %x %s\n",p,r.ldtInit,asStringLocalCalCoordsDT(l,b1));continue;}
    LocalCalCoordsDT g=createLocalCalCoordsDTFromLocalDatetime(r);if(g.lccInit||g.cc.time.hour!=r.hour||g.cc.time.minute!=r.minute||g.cc.date.dayOfMonth!=r.dayOfMonth||r.year!=l.cc.date.year||(p<5&&r.month!=l.cc.date.month)||(p==3&&r.dayOfMonth!=l.cc.date.dayOfMonth)||(p>3&&r.dayOfMonth!=1)||isGreaterTicks(r.tai,a.tai)){e[10]++;if(sh++<12)printf("rnd p%d %s -> %d-%d-%d %d:%d\n",p,asStringLocalCalCoordsDT(l,b1),r.year,r.month,r.dayOfMonth,r.hour,r.minute);}
    if(p>2){if(r.hour||r.minute||r.second)rlate++;else rmid++;}}}}
 printf("SUM %ld init %ld lcc %ld ns %ld utc %ld name %ld flags %ld elements %ld translate %ld string %ld roundinit %ld round %ld | roundings %ld midnight %ld later %ld | size %d\n",N,e[0],e[1],e[2],e[3],e[4],e[5],e[6],e[7],e[8],e[9],e[10],R,rmid,rlate,(int)sizeof(LocalDatetime));return 0;}
