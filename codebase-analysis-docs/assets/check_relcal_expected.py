# Compare RelCalCoords addition with Python's calendar, for dates after 1582
import sys,datetime as T
n=w=e=0; base=T.date(1970,1,1).toordinal(); LO=T.date(1582,10,15).toordinal()
used=0
def eomfix(y,m,d,eom):
    # LDOM: last day.  NDONM: the excess days of the next month.
    if eom==0: return y,m,md(y,m)
    y2,m2=(y,m+1) if m<12 else (y+1,1)
    return y2,m2,d-md(y,m)
def md(y,m): return 29 if m==2 and (y%4==0 and (y%100 or y%400==0)) else [31,28,31,30,31,30,31,31,30,31,30,31][m-1]
for l in open(sys.argv[1]):
    (eom,),a,r,b=[list(map(int,x.split())) for x in l.split('|')]; n+=1
    neg=r[0]; M=r[1]*12+r[2]; A=10**18
    dur=((r[3]*24+r[4])*60+r[5])*60+r[6]; dur=dur*A+r[7]*10**9+r[8]
    def tot(y,m,d): return ((T.date(y,m,d).toordinal()*24+a[3])*60+a[4])*60*A+a[5]*A+a[6]*10**9+a[7]
    def addm(y,m,k): t=y*12+m-1+k; return t//12,t%12+1
    ok=True
    if not neg:
        y,m=addm(a[0],a[1],M); d=a[2]
        if d>md(y,m):
            if eom==2: ok=False
            else: y,m,d=eomfix(y,m,d,eom); used+=1
        if y>9000 : continue
        if ok:
            t=tot(y,m,d)+dur; o,rem=divmod(t,86400*A); x=T.date.fromordinal(o); res=[x.year,x.month,x.day]
    else:
        t=tot(*a[:3])-dur; o,rem=divmod(t,86400*A)
        if o<LO: continue
        x=T.date.fromordinal(o); y,m=addm(x.year,x.month,-M)
        if y<1583: continue
        res=[y,m,x.day]; ok=x.day<=md(y,m)
        if not ok and eom<2: res=list(eomfix(y,m,x.day,eom)); ok=True; used+=1
    if not ok: e+=1; good=b[0]!=0
    else:
        s,f=divmod(rem,A); res+=[s//3600,s//60%60,s%60,f//10**9,f%10**9]; good=b[0]==0 and b[1:]==res
    if not good:
        w+=1
        if w<6: print(l.strip(),ok,res if ok else '')
print('compared',n,'conventions used',used,'do not exist',e,'WRONG',w)
