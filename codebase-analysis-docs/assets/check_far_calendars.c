#include "UltimateDatetimeDLL/UltimateDatetime.h"
/* Convert dates between all pairs of calendars, and compare with an independent count of days.  Usage: far */
static int64_t J(int64_t y,int m,int d,int g){int64_t a=(14-m)/12,Y=y+4800-a,M=m+12*a-3,j=d+(153*M+2)/5+365*Y+Y/4;return g?j-Y/100+Y/400-32045:j-32083;}
static const uint32_t C[]={0,1,2,15821004,17520902,19180131,20000229,40000228,40991231,41000101,41000227,41000228};
#define NC 12
static int64_t dn(DateCoords d){uint32_t c=d.calendar;int64_t v=((int64_t)d.gigayear*1000000000+d.year)*10000+d.month*100+d.dayOfMonth;int g=c==1?0:c==0?v>15821004:c==2?v>17530228:v>(int64_t)c;return J((int64_t)d.gigayear*1000000000+d.year,d.month,d.dayOfMonth,g);}
int main(void){int a,b,i,y,m,d,sh=0;long n=0,w[NC][NC]={{0}},t=0;static const int G[]={0,0,0,12,90};static const int Y0[]={2390,4096,4990,345678901,7},Y1[]={2410,4110,5010,345678912,14};
 for(a=0;a<NC;a++)for(i=0;i<5;i++)for(y=Y0[i];y<=Y1[i];y++)for(m=1;m<=12;m++)for(d=1;d<=31;d++){DateCoords x=createDateCoords((int8_t)G[i],y,(uint8_t)m,(uint8_t)d,C[a]);if(x.dateInit)continue;
  for(b=0;b<NC;b++){DateCoords r=C[b]==1?convertToJulian(x):convertToCalendar(x,C[b]),k;n++;k=createDateCoords(r.gigayear,r.year,r.month,r.dayOfMonth,C[b]);
   if(r.dateInit||r.calendar!=C[b]||k.dateInit||dn(r)!=dn(x)){w[a][b]++;t++;if(sh++<12)printf("%d-%d-%d cal %u -> cal %u: %d-%d-%d off by %lld\n",y,m,d,C[a],C[b],r.year,r.month,r.dayOfMonth,(long long)(dn(r)-dn(x)));}}}
 printf("conversions %ld wrong %ld\n",n,t);for(a=0;a<NC;a++)for(b=0;b<NC;b++)if(w[a][b])printf("  %u -> %u: %ld\n",C[a],C[b],w[a][b]);return 0;}
