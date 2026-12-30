#include "LocalDatetimeDLL/LocalDatetime.h"
/* Compare local times with expected offsets.  Input: zone y m d h mi s offsetSeconds (UTC), one per line */
static long D(int y,int m,int d){long a=(14-m)/12,Y=y+4800-a,M=m+12*a-3;return d+(153*M+2)/5+365*Y+Y/4-Y/100+Y/400-32045;}
int main(int c,char**v){char z[100],last[100]="";int y,m,d,h,mi,s;long o,n=0,bad=0,err=0,rt=0,sh=0;FILE*f=fopen(v[1],"r");while(fscanf(f,"%99s %d %d %d %d %d %d %ld",z,&y,&m,&d,&h,&mi,&s,&o)==8){n++;UTCDatetime u=createUTCDatetime(0,y,m,d,h,mi,s,0,0,99,0,0,1);LocalCalCoordsDT l=createLocalCalCoordsDTFromUTCDatetime(u,z,2,0,1);if(l.lccInit){err++;if(sh++<3)printf("ERR %s %d-%d-%d %d:%d init %x\n",z,y,m,d,h,mi,l.lccInit);continue;}
 long g=(D(l.cc.date.year,l.cc.date.month,l.cc.date.dayOfMonth)-D(y,m,d))*86400+l.cc.time.hour*3600+l.cc.time.minute*60+l.cc.time.second-(h*3600L+mi*60+s);if(labs(g-o)>1){bad++;if(strcmp(z,last)){strcpy(last,z);printf("BAD %s %d-%02d-%02d %02d:%02d UTC got %ld want %ld\n",z,y,m,d,h,mi,g,o);}}
 if(!isEqualTicks(createUTCDatetimeFromLocalCalCoordsDT(l,99,0).tai,u.tai)){rt++;if(sh++<3)printf("RT %s %d-%d-%d %d:%d\n",z,y,m,d,h,mi);}}printf("SUM %ld %ld %ld %ld\n",n,bad,err,rt);return 0;}
