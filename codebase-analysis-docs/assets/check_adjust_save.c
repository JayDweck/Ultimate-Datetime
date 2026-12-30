#include "LocalDatetimeDLL/LocalDatetime.h"
/* Save LocalDatetimes with the current library, and check that adjusting them now changes nothing.
   Usage: save zone-check-file records text [n]   (the input is from zone_expected_offsets.py) */
static uint64_t st=12345;static uint32_t rnd(uint32_t n){st^=st<<13;st^=st>>7;st^=st<<17;return (uint32_t)((st>>11)%n);}
static long noop(LocalDatetime a){LocalDatetime b=adjustLocalDatetime(a);return !(b.ldtInit==0&&isEqualTicks(a.tai,b.tai)&&a.tzFields==b.tzFields&&a.sToWMinutes==b.sToWMinutes&&a.calendar==b.calendar&&a.gigayear==b.gigayear&&a.year==b.year&&a.month==b.month&&a.dayOfMonth==b.dayOfMonth&&a.hour==b.hour&&a.minute==b.minute&&a.second==b.second&&a.precision==b.precision&&a.uncertainty==b.uncertainty);}
int main(int c,char**v){static char z[100],last[100];int y,m,d,h,mi,s;long of,n=0,bad=0,sv=0,badi=0;uint32_t k=0;FILE*f=fopen(v[1],"r"),*r=fopen(v[2],"wb"),*t=fopen(v[3],"w");char q[200];(void)c;
 while(fscanf(f,"%99s %d %d %d %d %d %d %ld",z,&y,&m,&d,&h,&mi,&s,&of)==8){
  LocalDatetime a=createLocalDatetimeFromUTCDatetime(createUTCDatetime(0,y,m,d,h,mi,s,123456789,987654321,99,0,0,1),z,(uint8_t)(n%3),n%5==0,(uint8_t)(1+n%2));if(a.ldtInit)badi++;else if(noop(a)){if(bad++<5)printf("noop %s\n",asStringLocalDatetime(a,q));}n++;
  {LocalDatetime p=createLocalDatetimeFromLocalCalCoordsDT(createLocalCalCoordsDTFromLocalDatetime(a),(int8_t)(1+n%5),1);if(!p.ldtInit&&noop(p)){if(bad++<5)printf("noopP %s\n",asStringLocalDatetime(p,q));}}
  if(strcmp(z,last)){strcpy(last,z);for(k=0;k<700;k++){UTCDatetime u;int e=k%3;y=2025+(int)rnd(17);
    if(e==0){m=1+(int)rnd(12);d=1+(int)rnd(28);}else if(e==1){m=3;d=7+(int)rnd(25);}else{m=10+(int)rnd(2);d=m==10?24+(int)rnd(8):1+(int)rnd(8);}
    if(k%50==7){y=2027;m=6+(int)rnd(2);d=m==6?30:1;}
    u=createUTCDatetime(0,y,m,d,rnd(24),rnd(60),rnd(60),123456789,987654321,(int8_t)(k%2?1:99),(int8_t)(k%2?5:0),0,1);
    if(k%5==4){ /* local times near the simulated changes */
      int w=(int)rnd(4),wd;y=2030+(int)rnd(11);m=3;h=2;
      if(w==0){for(d=15;;d++){wd=(d+2*m+3*(m+1)/5+y+y/4-y/100+y/400)%7;if(wd==6)break;}}
      else if(w==1){m=10;h=1;for(d=31;;d--){wd=(d+2*m+3*(m+1)/5+y+y/4-y/100+y/400)%7;if(wd==6)break;}}
      else if(w==2){y=2031;m=5;d=1;}
      else if(rnd(2)){y=2032;m=2;d=1;h=0;}else{y=2033;m=3;d=10;h=(int)rnd(24);}
      a=createLocalDatetime(0,y,(uint8_t)m,(uint8_t)d,(uint8_t)h,(uint8_t)rnd(60),(uint8_t)rnd(60),5,7,99,0,0,z,(uint8_t)(1+rnd(5)/1%2),0,1);
      if(a.ldtInit)continue;u=createUTCDatetimeFromLocalDatetime(a);}
    else {u.precision=99;u.uncertainty=0;a=createLocalDatetimeFromUTCDatetime(u,z,(uint8_t)(k%7<5?2:k%7-5),0,(uint8_t)(k%4==3?2:1));}
    if(a.ldtInit){badi++;continue;}
    fwrite(&a,sizeof a,1,r);sv++;fprintf(t,"%s %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d\n",z,getFrame(a.tzFields),getFutureAdjust(a.tzFields),getBOrA(a.tzFields),a.year,a.month,a.dayOfMonth,a.hour,a.minute,a.second,u.year,u.month,u.dayOfMonth,u.hour,u.minute,u.second,0);}}}
 printf("points %ld changed %ld invalid %ld saved %ld\n",n,bad,badi,sv);return 0;}
