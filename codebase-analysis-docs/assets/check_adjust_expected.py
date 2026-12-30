# Compare with a separate calculation.  Usage: expect.py new.zi saved.txt adjusted.txt
import sys,calendar,bisect,collections
zi,sv,ad=sys.argv[1:4]
src=open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'zone_expected_offsets.py')).read().split('import os\n')[0]
sys.argv=['x',zi]; exec(src)
L=calendar.timegm((2027,7,1,0,0,0)); Z={}
for z in zones:
    tr=[];start=None
    for off,rl,un in zones[z]:
        if rl in rules:
            s0=0;res=[]
            for t,b,s in rules[rl]:
                ut=conv(t,b,off,s0)
                if un and ut>=conv(un[0],un[1],off,s0): break
                if start is not None and ut<=start: s0=s; continue
                if not res: res.append((start,off+s0,off))
                res.append((ut,off+s,off)); s0=s
            if not res: res.append((start,off+s0,off))
        else: s0=0 if rl=='-' else hms(rl); res=[(start,off+s0,off)]
        tr+=res
        if un: start=conv(un[0],un[1],off,s0)
    out=[]
    for f in (2,1):
        m=[]
        for x in tr:
            o=x[1] if f==2 else x[2]
            if not m or m[-1][1]!=o: m.append((x[0],o))
        out.append(([a[0] for a in m[1:]],[a[1] for a in m]))
    Z[z]={2:out[0],1:out[1],0:([],[0])}
stat=collections.Counter(); shown=0
def posix(a): return calendar.timegm(tuple(a[:5])+(a[5],))
for l1,l2 in zip(open(sv),open(ad)):
    p=l1.split(); z=p[0]; f,fa,ba,*r=map(int,p[1:]); W=posix(r[:6]); P=posix(r[6:12]); q=list(map(int,l2.split()))
    ts,os_=Z[z][f]; offat=lambda t: os_[bisect.bisect_right(ts,t)]
    P1=P-1 if P>=L else P
    if P1+offat(P1)==W: X=P1; k='same'
    elif fa==2: X=P1; k='instant kept'
    else:
        c=sorted({W-o for o in set(os_) if offat(W-o)==o}); k='local kept'
        if not c:
            k='skipped'; g=[(os_[i],os_[i+1]) for i,t in enumerate(ts) if t+os_[i]<=W<t+os_[i+1]]; assert g; X=W-g[0][0]
        elif len(c)>1: k='repeated'; X=c[1] if ba==2 else c[0]
        else: X=c[0]
    lp=1 if X>=L else 0; d=X+lp-P; stat[k]+=1
    if d not in(0,1): stat['zone rule moved instant']+=1
    if q[0]!=0 or posix(q[2:8])!=X+offat(X) or posix(q[8:14])!=X or q[14]!=d:
        stat['WRONG']+=1; shown+=1
        if shown<12: print(l1.strip(),'|',l2.strip(),'| exp',X-posix(q[8:14]),X+offat(X)-posix(q[2:8]),d,k)
print(dict(stat))
