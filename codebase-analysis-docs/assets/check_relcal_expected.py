# Compare RelCalCoords addition with Python's calendar, for dates after 1582
import sys,datetime as T
n=w=e=0; base=T.date(1970,1,1).toordinal(); LO=T.date(1582,10,15).toordinal()
def md(y,m): return 29 if m==2 and (y%4==0 and (y%100 or y%400==0)) else [31,28,31,30,31,30,31,31,30,31,30,31][m-1]
for l in open(sys.argv[1]):
    a,r,b=[list(map(int,x.split())) for x in l.split('|')]; n+=1
    neg=r[0]; M=r[1]*12+r[2]; A=10**18
    dur=((r[3]*24+r[4])*60+r[5])*60+r[6]; dur=dur*A+r[7]*10**9+r[8]
    def tot(y,m,d): return ((T.date(y,m,d).toordinal()*24+a[3])*60+a[4])*60*A+a[5]*A+a[6]*10**9+a[7]
    def addm(y,m,k): t=y*12+m-1+k; return t//12,t%12+1
    ok=True
    if not neg:
        y,m=addm(a[0],a[1],M); d=a[2]
        if d>md(y,m): ok=False
        elif y>9000 : continue
        else:
            t=tot(y,m,d)+dur; o,rem=divmod(t,86400*A); x=T.date.fromordinal(o); res=[x.year,x.month,x.day]
    else:
        t=tot(*a[:3])-dur; o,rem=divmod(t,86400*A)
        if o<LO: continue
        x=T.date.fromordinal(o); y,m=addm(x.year,x.month,-M)
        if y<1583: continue
        res=[y,m,x.day]; ok=x.day<=md(y,m)
    if not ok: e+=1; good=b[0]!=0
    else:
        s,f=divmod(rem,A); res+=[s//3600,s//60%60,s%60,f//10**9,f%10**9]; good=b[0]==0 and b[1:]==res
    if not good:
        w+=1
        if w<6: print(l.strip(),ok,res if ok else '')
print('compared',n,'do not exist',e,'WRONG',w)
