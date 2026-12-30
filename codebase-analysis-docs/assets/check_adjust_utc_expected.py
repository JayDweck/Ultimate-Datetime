# Compare with a separate calculation, for a leap second on 30 Jun 2027.  Usage: uexpect.py saved.txt adjusted.txt
import sys,datetime,collections
L=(2027,7,1,0,0,0); st=collections.Counter(); D=datetime.datetime
for l1,l2 in zip(open(sys.argv[1]),open(sys.argv[2])):
    fa,*t=map(int,l1.split()); q=list(map(int,l2.split())); t=tuple(t); e=t; d=0; f=fa
    if t>=L:
        if fa==2:
            k='instant kept'
            e=(2027,6,30,23,59,60) if t==L else (D(*t)-datetime.timedelta(seconds=1)).timetuple()[:6]
            if t==L: f=0
        else: k='calendar kept'; d=1
        if e[0]>=2400 or e==L: f=0 # No leap second can be added before these
    else: k='before'; f=0
    st[k]+=1
    if e[5]==60 and fa==2: st['is the leap second']+=1
    if q!=[0,f,*e,d]:
        st['WRONG']+=1
        if st['WRONG']<8: print(l1.strip(),'|',l2.strip(),'| exp',f,e,d)
print(dict(st))
