#include "LocalDatetimeDLL/LocalDatetime.h"
static long J(int y,int m,int d,int g){long a=(14-m)/12,Y=y+4800-a,M=m+12*a-3,j=d+(153*M+2)/5+365*Y+Y/4;return g?j-Y/100+Y/400-32045:j-32083;}
int main(void){static const uint32_t cs[]={2,15821004,17520902,18671006,19180131,19230215,19991231,41000228};static const int ml[]={31,28,31,30,31,30,31,31,30,31,30,31};int i,y,m,d;long n=0,b1=0,b2=0,lab=0;
 for(i=0;i<8;i++)for(y=1583;y<=2399;y++)for(m=1;m<=12;m++)for(d=1;d<=ml[m-1];d+=3){long e=J(y,m,d,1);DateCoords c=convertToCalendar(createDateCoords(0,y,m,d,0),cs[i]);DateCoords j=convertToJulian(c),g=convertToUTCGregorian(c);n++;if(c.calendar!=cs[i])lab++;if(j.dateInit||J(j.year,j.month,j.dayOfMonth,0)!=e)b1++;if(J(g.year,g.month,g.dayOfMonth,1)!=e)b2++;}
 {DateCoords c=convertToCalendar(createDateCoords(0,5000,1,1,1),17520902),g=convertToUTCGregorian(createDateCoords(0,5000,1,1,1));printf("Julian 5000-1-1: British calendar gives %d-%d-%d, Gregorian is %d-%d-%d\n",c.year,c.month,c.dayOfMonth,g.year,g.month,g.dayOfMonth);}
 printf("country calendars n=%ld wrong label %ld, wrong via Julian %ld, wrong via Gregorian %ld\n",n,lab,b1,b2);return 0;}
