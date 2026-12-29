#include "LocalDatetimeDLL/LocalDatetime.h"
static long long jdn(long long y,int m,int d,int greg){long long a=(14-m)/12,yy=y+4800000-a,mm=m+12*a-3; /* shift by multiple of 400 */
 long long j=d+(153*mm+2)/5+365*yy; if(greg) j+=yy/4-yy/100+yy/400-32045-(4800000LL-4800)/400*146097; else j+=yy/4-32083-(4800000LL-4800)/4*1461; return j;}
int main(void){static const int ml[]={31,28,31,30,31,30,31,31,30,31,30,31}; int y,m,dd,d; long long n=0; 
 struct{const char*nm;int a,b;long long n,calcBad,rtBad,dec31leap;}R[]={{"prehistoric y<-4712",-20000,-4713},{"Julian -4712..1581",-4712,1581},{"1582",1582,1582},{"1583-1599",1583,1599},{"1600-1957",1600,1957},{"1958-1971",1958,1971},{"1972-2399",1972,2399},{"2400-20000",2400,20000}};
 printf("jdn check 2000-01-01=%lld (2451545) -4712-01-01=%lld (0)\n",jdn(2000,1,1,1),jdn(-4712,1,1,0));
 for(int k=0;k<8;k++){int shown=0,cs=0;for(y=R[k].a;y<=R[k].b;y++)for(m=1;m<=12;m++){dd=(m==2)?28+numLeapDays(0,y,0):ml[m-1];
  for(d=1;d<=dd;d+= (dd-1)/2>0?(d+14>dd&&d<dd?dd-d:14):1){ int greg=y>1582||(y==1582&&(m>10||(m==10&&d>=15))); if(y==1582&&m==10&&d>4&&d<15)continue;
   UTCDatetime u=createUTCDatetime(0,y,m,d,23,59,59,0,0,99,0,0,1),v; long long exp=436320000000000000LL+jdn(y,m,d,greg)*86400-43200+86399; long long off=(long long)u.tai.seconds-exp;
   R[k].n++; int ok; if(y<1958)ok=off==0; else if(y<1972)ok=off>=0&&off<=10; else ok=off>=10&&off<=37; if(y>=2400)ok=off==37;
   if(u.taiInit||!ok){R[k].calcBad++; if(cs++<4)printf("  CALC %d-%d-%d off=%lld init=%x\n",y,m,d,off,u.taiInit);}
   v=deriveUTCDatetime(u.tai,99,0,1); if(v.year!=y||v.month!=m||v.dayOfMonth!=d||v.hour!=23||v.minute!=59||v.second!=59){R[k].rtBad++; if(m==12&&d==31)R[k].dec31leap++; if(shown++<6)printf("  RT %d-%d-%d -> %d-%d-%d %d:%d:%d (init %x)\n",y,m,d,v.year,v.month,v.dayOfMonth,v.hour,v.minute,v.second,v.taiInit);}
   if(d==dd)break;}}
  printf("%-22s n=%lld calcBad=%lld rtBad=%lld (dec31: %lld)\n",R[k].nm,R[k].n,R[k].calcBad,R[k].rtBad,R[k].dec31leap);} return 0;}
