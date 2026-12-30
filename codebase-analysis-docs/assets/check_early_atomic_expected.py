# Compare with an exact, even drift of 1.422818 seconds from 1958 to 1961.  Usage: eao.py file
import sys,datetime as T
from fractions import Fraction as F
A=10**18;B=T.date(1958,1,1).toordinal();n=w=0
for l in open(sys.argv[1]):
    y,m,d,h,mi,s,ns,at,ts,tn,ta=map(int,l.split());n+=1
    u=((((T.date(y,m,d).toordinal()-B)*24+h)*60+mi)*60+s)*A+ns*10**9+at
    if abs(u+F(u*1422818,94694400*10**6)-(ts*A+tn*10**9+ta))>=3: w+=1
print('compared',n,'WRONG',w)
