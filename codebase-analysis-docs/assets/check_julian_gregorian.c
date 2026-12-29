#include "LocalDatetimeDLL/LocalDatetime.h"
static long J(int y,int m,int d,int g){long a=(14-m)/12,Y=y+4800-a,M=m+12*a-3,j=d+(153*M+2)/5+365*Y+Y/4;return g?j-Y/100+Y/400-32045:j-32083;}
int main(void){int y,m,d,c,sh=0;long n=0,b1=0,n2=0,b2=0,last=0,b16=0;static const int ml[]={31,28,31,30,31,30,31,31,30,31,30,31};
 printf("ref 1900-3-14G==1900-3-1J %d\n",J(1900,3,14,1)==J(1900,3,1,0));
 for(y=1583;y<=2399;y++)for(m=1;m<=12;m++){int gl=(y%4==0&&(y%100||y%400==0)),jl=y%4==0;
  for(d=1;d<=ml[m-1]+(m==2&&gl);d++){DateCoords j=convertToJulian(createDateCoords(0,y,m,d,0));n++;if(J(j.year,j.month,j.dayOfMonth,0)!=J(y,m,d,1)){b1++;if(y<1600)b16++;}}
  for(d=1;d<=ml[m-1]+(m==2&&jl);d++){DateCoords g=convertToUTCGregorian(createDateCoords(0,y,m,d,1));n2++;long e=J(g.year,g.month,g.dayOfMonth,1)-J(y,m,d,0);if(e){b2++;if(y!=last&&sh++<12)printf("Julian %d-%d-%d -> Greg %d-%d-%d (off %ld days)\n",y,m,d,g.year,g.month,g.dayOfMonth,e);last=y;}}}
 printf("G->J n=%ld bad=%ld (1583-1599: %ld)\nJ->G n=%ld bad=%ld\n",n,b1,b16,n2,b2);
 {int hist[13]={0},yr[4]={0};for(y=1583;y<=2399;y++)for(m=1;m<=12;m++)for(d=1;d<=28;d++){DateCoords g=convertToUTCGregorian(createDateCoords(0,y,m,d,1));if(J(g.year,g.month,g.dayOfMonth,1)!=J(y,m,d,0)){hist[m]++;yr[y%4]++;}}for(m=1;m<=12;m++)printf("m%d:%d ",m,hist[m]);printf("| y%%4: %d %d %d %d\n",yr[0],yr[1],yr[2],yr[3]);}
 /* same dates through the tick path, Julian calendar */
 {long nn=0,bb=0;for(y=1583;y<=2399;y++)for(d=1;d<=28;d+=3)for(m=1;m<=12;m+=11){UTCDatetime j=createUTCDatetime(0,y,m,d,12,0,0,0,0,99,0,1,1);DateCoords r;UTCDatetime g;long e=J(y,m,d,0);nn++;if(j.taiInit){bb++;continue;}if(J(j.year,j.month,j.dayOfMonth,1)!=e)bb++;}printf("UTCDatetime from Julian date n=%ld bad=%ld\n",nn,bb);}
 return 0;}
