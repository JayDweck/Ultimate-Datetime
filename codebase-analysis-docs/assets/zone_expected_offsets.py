# Independent evaluator of IANA rules.  Usage: ev.py file outdir
import sys,re,datetime,bisect
D0=datetime.date(1970,1,1).toordinal()
M={m:i+1 for i,m in enumerate('Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split())};W={d:i for i,d in enumerate('Mon Tue Wed Thu Fri Sat Sun'.split())}
def hms(t):
    neg=t.startswith('-'); t=t.lstrip('-')
    if t=='' : return 0
    p=[int(x) for x in t.split(':')]+[0,0]; v=p[0]*3600+p[1]*60+p[2]; return -v if neg else v
def day(y,m,s):
    if s.isdigit(): return datetime.date(y,m,int(s)).toordinal()-D0
    if s.startswith('last'):
        d=(datetime.date(y+m//12,m%12+1,1)-datetime.timedelta(1)).toordinal()
        while datetime.date.fromordinal(d).weekday()!=W[s[4:7]]: d-=1
        return d-D0
    w,op,n=s[:3],s[3],int(s[5:]); d=datetime.date(y,m,1).toordinal()+n-1; st=1 if op=='>' else -1
    while datetime.date.fromordinal(d).weekday()!=W[w]: d+=st
    return d-D0
def tm(t):
    b='w'
    if t[-1].isalpha(): b=t[-1]; t=t[:-1]
    return hms(t),('u' if b in 'ugz' else b)
rules={};zones={};cur=None
for l in open(sys.argv[1],encoding='utf8'):
    l=re.sub(r'#.*','',l.rstrip('\n'))
    p=l.split()
    if not p: continue
    if p[0]=='Rule':
        a=int(p[2]);b=a if p[3]=='only' else (2045 if p[3]=='max' else int(p[3]))
        for y in range(a,min(b,2045)+1):
            t,bs=tm(p[7]) if p[7]!='-' else (0,'w'); rules.setdefault(p[1],[]).append((day(y,M[p[5]],p[6])*86400+t,bs,hms(p[8])))
    elif p[0]=='Zone': cur=p[1]; zones[cur]=[]; p=p[2:]
    elif p[0]=='Link': cur=None; continue
    if p[0]!='Rule' and cur:
        u=p[3:]; un=None
        if u:
            y=int(u[0]);m=M[u[1]] if len(u)>1 else 1;d=u[2] if len(u)>2 else '1';t,bs=tm(u[3]) if len(u)>3 else (0,'w'); un=(day(y,m,d)*86400+t,bs)
        zones[cur].append((hms(p[0]),p[1],un))
        if un is None: cur=None
for r in rules.values(): r.sort()
def conv(t,b,off,sv): return t-(0 if b=='u' else off if b=='s' else off+sv)
import os
parts=[open(os.path.join(sys.argv[2],'pt%d.txt'%k),'w') for k in range(8)]; tot=0
for zi,z in enumerate(sorted(zones)):
    tr=[];start=None
    for off,rl,un in zones[z]:
        if rl in rules:
            sv=0;res=[];
            for t,b,s in rules[rl]:
                ut=conv(t,b,off,sv)
                if un and ut>=conv(un[0],un[1],off,sv): break
                if start is not None and ut<=start: sv=s; continue
                if not res: res.append((start,off+sv))
                res.append((ut,off+s)); sv=s
            if not res: res.append((start,off+sv))
        else:
            sv=0 if rl=='-' else hms(rl); res=[(start,off+sv)]
        tr+=res
        if un: start=conv(un[0],un[1],off,sv)
    # zic merges a change that follows another so closely that local time does not pass the first one
    m=[]
    for t,o in tr:
        if len(m)>=2 and t+m[-1][1]<=m[-1][0]+m[-2][1]: m[-1]=(m[-1][0],o); continue
        if not m or m[-1][1]!=o: m.append((t,o))
    tr=m
    # checkpoints around every transition and through the years
    ts=[x[0] for x in tr[1:]]; pts=set()
    for t in ts:
        if t<datetime.date(2045,1,1).toordinal()*86400-D0*86400: pts.update((t-5400,t-60,t+60,t+5400))
    for y in range(1840,2041): pts.add((datetime.date(y,1,4).toordinal()-D0)*86400+43200); pts.add((datetime.date(y,7,4).toordinal()-D0)*86400+43200)
    f=parts[zi%8]
    for t in sorted(pts):
        k=bisect.bisect_right(ts,t); o=tr[k][1]; d=datetime.date.fromordinal(t//86400+D0); s=t%86400
        f.write('%s %d %d %d %d %d %d %d\n'%(z,d.year,d.month,d.day,s//3600,s//60%60,s%60,o)); tot+=1
print('zones',len(zones),'points',tot)
