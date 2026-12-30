#include "LocalDatetimeDLL/LocalDatetime.h"
#include <windows.h>
#include <stddef.h>
static double now(void){LARGE_INTEGER f,c;QueryPerformanceFrequency(&f);QueryPerformanceCounter(&c);return (double)c.QuadPart/f.QuadPart;}
static volatile int64_t sink;
#define N 1024
#define B(name,expr) {double best=1e9;int r;for(r=0;r<5;r++){long i,n=0;int64_t x=0;double t=now(),e;do{for(i=0;i<N;i++){x+=(int64_t)(expr);}n+=N;e=now()-t;}while(e<0.05);if(e/n<best)best=e/n;sink+=x;}printf("%-52s %9.1f ns\n",name,best*1e9);}
#define J(i) (((i)*7+3)%N)
static UTCDatetime u[N],p[N],o[N];static LocalDatetime l[N],lp[N];static LocalCalCoordsDT lc[N];static CalCoords c[N];
int main(void){int i;char s[200];TAIRelDatetime h=createTAIRelDatetime(0,1,2,3,4,5,6,0,99,0);RelCalCoords m=createRelCalCoords(0,0,1,0,0,0,0,0,0,0,99,0,0);
#define Z(t) printf("%-20s %d\n",#t,(int)sizeof(t));
 Z(TAITicks)Z(TAIRelTicks)Z(UTCDatetime)Z(LocalDatetime)Z(TAIRelDatetime)Z(RelCalCoords)Z(DateCoords)Z(TimeCoords)Z(CalCoords)Z(LocalCalCoordsDT)Z(UncertainDouble)
 printf("zone table in memory %.1f MB\n",sizeof(PeriodTimeZones)/1048576.);
 for(i=0;i<N;i++){int y=1975+(i*37)%60;u[i]=createUTCDatetime(0,y,(uint8_t)(1+i%12),(uint8_t)(1+i%28),(uint8_t)(i%24),(uint8_t)(i%60),(uint8_t)((i*7)%60),123456789,0,99,0,0,1);p[i]=u[i];p[i].precision=0;p[i].uncertainty=5;o[i]=createUTCDatetime(0,1961+i%11,(uint8_t)(1+i%12),(uint8_t)(1+i%28),(uint8_t)(i%24),0,0,5,0,99,0,0,1);l[i]=createLocalDatetimeFromUTCDatetime(u[i],"America/New_York",2,0,1);lp[i]=l[i];lp[i].precision=0;lp[i].uncertainty=5;lc[i]=createLocalCalCoordsDTFromLocalDatetime(l[i]);c[i]=createCalCoords(0,y,(uint8_t)(1+i%12),(uint8_t)(1+i%28),1,2,3,0,0,0);}
 B("compare raw ticks",isLessTicks(u[i].tai,u[J(i)].tai))
 B("compare UTCDatetime, midpoints",isLessMidpointUTCDatetimes(u[i],u[J(i)]))
 B("compare UTCDatetime, must be less, +/- 5 s",mustBeLessUTCDatetimes(p[i],p[J(i)]))
 B("compare LocalDatetime, midpoints",isLessMidpointLocalDatetimes(l[i],l[J(i)]))
 B("compare LocalDatetime, must be less, +/- 5 s",mustBeLessLocalDatetimes(lp[i],lp[J(i)]))
 B("create UTCDatetime",createUTCDatetime(0,u[i].year,u[i].month,u[i].dayOfMonth,u[i].hour,u[i].minute,u[i].second,1,2,99,0,0,1).tai.seconds)
 B("create UTCDatetime from Julian date",createUTCDatetime(0,u[i].year,u[i].month,u[i].dayOfMonth,u[i].hour,u[i].minute,u[i].second,1,2,99,0,1,1).tai.seconds)
 B("ticks to UTCDatetime",deriveUTCDatetime(u[i].tai,99,0,1).year)
 B("ticks to UTCDatetime, 1961-1971",deriveUTCDatetime(o[i].tai,99,0,1).year)
 B("subtract UTCDatetimes",diffUTCDatetimes(u[i],u[J(i)]).days)
 B("UTCDatetime + TAIRelDatetime",addRelToUTCDatetime(u[i],h,1).year)
 B("UTCDatetime + 1 month",addRelCalToUTCDatetime(u[i],m,1).year)
 B("CalCoords + 1 month",addRelCalToCalCoords(c[i],m).date.year)
 B("subtract LocalDatetimes",diffLocalDatetimes(l[i],l[J(i)]).days)
 B("create LocalDatetime",createLocalDatetime(0,l[i].year,l[i].month,l[i].dayOfMonth,l[i].hour,l[i].minute,l[i].second,1,2,99,0,0,"America/New_York",2,1,1).tai.seconds)
 B("  the same, UTC zone",createLocalDatetime(0,l[i].year,l[i].month,l[i].dayOfMonth,l[i].hour,l[i].minute,l[i].second,1,2,99,0,0,"UTC",2,0,1).tai.seconds)
 B("LocalDatetime from UTCDatetime",createLocalDatetimeFromUTCDatetime(u[i],"America/New_York",2,0,1).year)
 B("translate LocalDatetime to Tokyo",translateLocalDatetime(l[i],"Asia/Tokyo",2).year)
 B("LocalDatetime to UTCDatetime",createUTCDatetimeFromLocalDatetime(l[i]).year)
 B("LocalDatetime + TAIRelDatetime",addRelToLocalDatetime(l[i],h,1).year)
 B("LocalDatetime + 1 month",addRelCalToLocalDatetime(l[i],m,1).year)
 B("adjust LocalDatetime",adjustLocalDatetime(l[i]).year)
 B("format UTCDatetime",strlen(asStringUTCDatetime(u[i],s,0)))
 B("format LocalDatetime",strlen(asStringLocalDatetime(l[i],s)))
 return 0;}
