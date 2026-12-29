#include "LocalDatetimeDLL/LocalDatetime.h"
static char b[300],b2[300],b3[300];
static UTCDatetime U(int y,int mo,int d,int h,int mi,int s,uint32_t ns,int p,int u){return createUTCDatetime(0,y,mo,d,h,mi,s,ns,0,p,u,0,1);}
static double sec(TAIRelDatetime r){double x=(double)r.relTicks.seconds+(r.relTicks.attoseconds)*1e-18; return isNegativeRelTicks(r.relTicks)&&x>0?-x:x;}
static void cmpAll(const char*n,UTCDatetime a,UTCDatetime c){printf("%-34s init %x %x | == %d ==\" %d ==\"' %d | > %d >\" %d >= %d >=\" %d | < %d <\" %d <= %d <=\" %d\n",n,a.taiInit,c.taiInit,mustEqualUTCDatetimes(a,c),canEqualUTCDatetimes(a,c),isEqualRangeUTCDatetimes(a,c),mustBeGreaterUTCDatetimes(a,c),canBeGreaterUTCDatetimes(a,c),mustBeGreaterOrEqualUTCDatetimes(a,c),mayBeGreaterOrEqualUTCDatetimes(a,c),mustBeLessUTCDatetimes(a,c),canBeLessUTCDatetimes(a,c),mustBeLessOrEqualUTCDatetimes(a,c),mayBeLessOrEqualUTCDatetimes(a,c));}
static LocalCalCoordsDT L(int y,int mo,int d,int h,int mi,const char*z,int f,int ba,int cal){return createLocalCalCoordsDT(0,y,mo,d,h,mi,0,0,0,cal,z,(uint8_t)f,(uint8_t)ba,1);}
static void show(const char*n,LocalCalCoordsDT l){printf("%-40s init=0x%x bOrA=%d frame=%d %s\n",n,l.lccInit,l.bOrA,l.frame,asStringLocalCalCoordsDT(l,b));}
static TAIRelDatetime H(int d,int h){return createTAIRelDatetime(0,d,h,0,0,0,0,0,99,0);}
int main(void){int i; setvbuf(stdout,0,_IONBF,0);
 puts("-- uncertain comparisons");
 cmpAll("exact same",U(2019,1,1,12,0,0,0,99,0),U(2019,1,1,12,0,0,0,99,0));
 cmpAll("sec prec unc 0, same",U(2019,1,1,12,0,0,0,0,0),U(2019,1,1,12,0,0,0,0,0));
 cmpAll("5s+-2s vs 0s+-2s",U(2019,1,1,12,0,5,0,0,2),U(2019,1,1,12,0,0,0,0,2));
 cmpAll("5s+-3s vs 0s+-3s",U(2019,1,1,12,0,5,0,0,3),U(2019,1,1,12,0,0,0,0,3));
 cmpAll("4s+-2s vs 0s+-2s (touch)",U(2019,1,1,12,0,4,0,0,2),U(2019,1,1,12,0,0,0,0,2));
 cmpAll("invalid(month13) vs exact",U(2019,13,1,12,0,0,0,99,0),U(2019,1,1,12,0,0,0,99,0));
 /* sweep: seconds, +/-1..9 s, vs integer arithmetic */
 {long n=0,bad=0;int a,c,u,v,big;for(big=0;big<3;big++){int y=big==0?2019:big==1?-9000:1000;for(a=0;a<60;a+=3)for(c=0;c<60;c+=4)for(u=1;u<=5;u++)for(v=1;v<=5;v++){UTCDatetime p=U(y,5,5,1,1,a,0,0,u),q=U(y,5,5,1,1,c,0,0,v);n++;if(p.taiInit||q.taiInit){bad++;if(bad<3)printf("init %x\n",p.taiInit);continue;}
  bad+= mustBeGreaterUTCDatetimes(p,q)!=(a-u>c+v)|| canBeGreaterUTCDatetimes(p,q)!=(a+u>c-v)||mustBeLessUTCDatetimes(p,q)!=(a+u<c-v)||canBeLessUTCDatetimes(p,q)!=(a-u<c+v)||cannotEqualUTCDatetimes(p,q)!=(a+u<c-v||c+v<a-u)||isEqualRangeUTCDatetimes(p,q)!=(a==c&&u==v);}}printf("sweep n=%ld bad=%ld\n",n,bad);}
 puts("-- fractional leap seconds");
 {static const int ld[][3]={{1972,6,30},{1972,12,31},{1973,12,31},{1974,12,31},{1975,12,31},{1976,12,31},{1977,12,31},{1978,12,31},{1979,12,31},{1981,6,30},{1982,6,30},{1983,6,30},{1985,6,30},{1987,12,31},{1989,12,31},{1990,12,31},{1992,6,30},{1993,6,30},{1994,6,30},{1995,12,31},{1997,6,30},{1998,12,31},{2005,12,31},{2008,12,31},{2012,6,30},{2015,6,30},{2016,12,31}};int bad=0,tb=0;
 for(i=0;i<27;i++){UTCDatetime a=U(ld[i][0],ld[i][1],ld[i][2],23,59,59,500000000,99,0),l=U(ld[i][0],ld[i][1],ld[i][2],23,59,60,500000000,99,0),r=deriveUTCDatetime(l.tai,99,0,1);UTCDatetime nx=ld[i][1]==6?U(ld[i][0],7,1,0,0,0,500000000,99,0):U(ld[i][0]+1,1,1,0,0,0,500000000,99,0);
  if(l.tai.seconds-a.tai.seconds!=1||nx.tai.seconds-l.tai.seconds!=1)tb++; if(r.second!=60||r.dayOfMonth!=ld[i][2]||r.taiInit)bad++;}
 printf("27 at :60.5  wrong ticks=%d wrong round trip=%d\n",tb,bad);}
 puts("-- negative jump 1961");
 {UTCDatetime p=U(1961,8,1,0,0,0,10000000,99,0),q=U(1961,7,31,23,59,59,980000000,99,0);TAIRelDatetime d=diffUTCDatetimes(p,q);printf("Aug 1 00:00:00.01 - Jul 31 23:59:59.98 = %s ; later>earlier? %d\n",asStringTAIRelDatetime(d,b),isGreaterMidpointUTCDatetimes(p,q));
  UTCDatetime r=deriveUTCDatetime(q.tai,99,0,1);printf("Jul 31 23:59:59.98 round trips to %s\n",asStringUTCDatetime(r,b,0));}
 puts("-- local arithmetic");
{static const double T[][7]={{1961,1,1,1.422818,37300,.001296},{1961,7,31,1.422818,37300,.001296},{1961,8,1,1.372818,37300,.001296},{1962,1,1,1.8458580,37665,.0011232},{1963,11,1,1.9458580,37665,.0011232},{1964,1,1,3.24013,38761,.001296},{1964,4,1,3.34013,38761,.001296},{1964,9,1,3.44013,38761,.001296},{1965,1,1,3.54013,38761,.001296},{1965,3,1,3.64013,38761,.001296},{1965,7,1,3.74013,38761,.001296},{1965,9,1,3.84013,38761,.001296},{1966,1,1,4.31317,39126,.002592},{1967,1,1,4.31317,39126,.002592},{1968,1,31,4.31317,39126,.002592},{1968,2,1,4.21317,39126,.002592},{1970,1,1,4.21317,39126,.002592},{1971,12,31,4.21317,39126,.002592}};
 UTCDatetime z=U(1961,1,1,0,0,0,0,99,0);int q;double mx=0;(void)mx;for(q=0;q<18;q++){UTCDatetime p=U((int)T[q][0],(int)T[q][1],(int)T[q][2],0,0,0,0,99,0);UTCDatetime e=createUTCDatetime(0,1957,1,1,0,0,0,0,0,99,0,0,1);
 int yy=(int)T[q][0],mm=(int)T[q][1];int a=(14-mm)/12,Y=yy+4800-a,M=mm+12*a-3;long jd=(int)T[q][2]+(153*M+2)/5+365*Y+Y/4-Y/100+Y/400-32045;double mjd=jd-2400001.0;double off=(double)((long long)(p.tai.seconds-e.tai.seconds)-(long long)(mjd-35839)*86400)+p.tai.attoseconds*1e-18;double us=T[q][3]+(mjd-T[q][4])*T[q][5];printf("%d-%02d-%02d lib TAI-UTC %.6f USNO %.6f diff %+.3f\n",yy,mm,(int)T[q][2],off,us,off-us);}}
#ifndef OLD
 show("NY 2018-03-11 01:30 +1h",addRelToLocalCalCoordsDT(L(2018,3,11,1,30,"America/New_York",'w',' ',0),H(0,1),1));
 show("NY 2018-11-04 00:30 +1h",addRelToLocalCalCoordsDT(L(2018,11,4,0,30,"America/New_York",'w',' ',0),H(0,1),1));
 show("NY 2018-11-04 00:30 +2h",addRelToLocalCalCoordsDT(L(2018,11,4,0,30,"America/New_York",'w',' ',0),H(0,2),1));
 show("NY 2018-11-04 03:30 -2h",subtractRelFromLocalCalCoordsDT(L(2018,11,4,3,30,"America/New_York",'w',' ',0),H(0,2),1));
 printf("NY 11-04 12:00 - 11-03 12:00 = %s\n",asStringTAIRelDatetime(diffLocalCalCoordsDTs(L(2018,11,4,12,0,"America/New_York",'w',' ',0),L(2018,11,3,12,0,"America/New_York",'w',' ',0)),b));
 printf("NY noon - London noon = %s\n",asStringTAIRelDatetime(diffLocalCalCoordsDTs(L(2018,7,4,12,0,"America/New_York",'w',' ',0),L(2018,7,4,12,0,"Europe/London",'w',' ',0)),b));
 {LocalCalCoordsDT x=L(1700,2,20,12,0,"Europe/London",'w',' ',2);show("London 1700-02-20 cal2",x);show("  +0h",addRelToLocalCalCoordsDT(x,H(0,0),1));show("  +20d",addRelToLocalCalCoordsDT(x,H(20,0),1));
  x=L(2018,7,4,12,0,"Asia/Tokyo",'w',' ',1);show("Tokyo cal1",x);show("  +0h",addRelToLocalCalCoordsDT(x,H(0,0),1));
  x=L(2018,7,4,12,0,"Asia/Istanbul",'w',' ',0);show("alias zone",x);show("  +0h",addRelToLocalCalCoordsDT(x,H(0,0),1));
  x=L(2018,7,4,12,0,"US/Eastern",'w',' ',0);show("BAD zone US/Eastern",x);if(getenv("CR1")){show("  +1h",addRelToLocalCalCoordsDT(x,H(0,1),1));exit(0);}
  if(getenv("CR2")){printf("  bad - good = %s\n",asStringTAIRelDatetime(diffLocalCalCoordsDTs(x,L(2018,7,4,12,0,"America/New_York",'w',' ',0)),b));exit(0);}
  x=L(2018,7,4,12,0,"America/New_York",'w',' ',0);if(getenv("CR3")){show("bad frame from UTC",createLocalCalCoordsDTFromUTCDatetime(U(2018,7,4,12,0,0,0,99,0),"America/New_York",'q',0,1));exit(0);}
  show("day precision",x);{UTCDatetime q=createUTCDatetimeFromLocalCalCoordsDT(x,3,1);printf("  UTC with day precision init=%x %s\n",q.taiInit,asStringUTCDatetime(q,b,0));}
  x=createLocalCalCoordsDT(0,2016,12,31,18,59,60,500000000,0,0,"America/New_York",'w',' ',1);show("NY leap second 18:59:60.5",x);show("  +0h",addRelToLocalCalCoordsDT(x,H(0,0),1));show("  +1h",addRelToLocalCalCoordsDT(x,H(0,1),1));}
 /* round-trip sweep: x + 0 == x, and x + 1d - 1d */
 {static const char*z[]={"America/New_York","Europe/London","Asia/Tokyo","Australia/Sydney","Asia/Kolkata","America/Sao_Paulo","Africa/Cairo","Pacific/Apia","Europe/Dublin","Asia/Tehran"};int k,y,m,d,h,c;long n=0,bad=0,sk=0,ib=0;for(k=0;k<10;k++)for(c=0;c<3;c++){long kb=0;for(y=1850;y<=2037;y+=3)for(m=1;m<=12;m++)for(d=1;d<=28;d+=9)for(h=0;h<24;h+=7){LocalCalCoordsDT x=L(y,m,d,h,30,z[k],'w',' ',c),q;if(x.lccInit){sk++;continue;}n++;q=addRelToLocalCalCoordsDT(x,H(0,0),1);
  if(q.lccInit){ib++;}else if(q.cc.date.year!=y||q.cc.date.month!=m||q.cc.date.dayOfMonth!=d||q.cc.time.hour!=h||q.cc.time.minute!=30||q.cc.date.calendar!=x.cc.date.calendar){bad++;if(kb++<1){printf("  cal %d %s -> ",c,asStringLocalCalCoordsDT(x,b));printf("%s\n",asStringLocalCalCoordsDT(q,b2));}}}}
  printf("x+0 sweep n=%ld changed=%ld errored=%ld skipped-invalid-input=%ld\n",n,bad,ib,sk);}
#endif
 return 0;}
