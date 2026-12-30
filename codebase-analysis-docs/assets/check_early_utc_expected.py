# Compare with the USNO formulas (tai-utc.dat), using exact fractions.  Usage: euo.py file
import sys,datetime as T
from fractions import Fraction as F
U=[(37300,'1.4228180',37300,'0.001296'),(37512,'1.3728180',37300,'0.001296'),(37665,'1.8458580',37665,'0.0011232'),(38334,'1.9458580',37665,'0.0011232'),(38395,'3.2401300',38761,'0.001296'),(38486,'3.3401300',38761,'0.001296'),(38639,'3.4401300',38761,'0.001296'),(38761,'3.5401300',38761,'0.001296'),(38820,'3.6401300',38761,'0.001296'),(38942,'3.7401300',38761,'0.001296'),(39004,'3.8401300',38761,'0.001296'),(39126,'4.3131700',39126,'0.002592'),(39887,'4.2131700',39126,'0.002592'),(41317,'10',41317,'0')]
U=[(a,F(b),c,F(d)) for a,b,c,d in U]; M0=T.date(1858,11,17).toordinal(); n=w=0; mx=0; A=10**18
for l in open(sys.argv[1]):
    y,m,d,h,mi,s,ns,at,ts,tn,ta=map(int,l.split()); n+=1
    day=T.date(y,m,d).toordinal()-M0; atto=((h*60+mi)*60+s)*A+ns*10**9+at
    p=[u for u in U if u[0]<=day][-1]
    x=(day-37300)*86400*A+atto+(p[1]+(F(day-p[2])+F(atto,86400*A))*p[3])*A
    e=abs(x-(ts*A+tn*10**9+ta)); mx=max(mx,e)
    if e>=1:
        w+=1
        if w<5: print(l.strip(),float(e/A))
print('compared',n,'WRONG',w,'largest difference in attoseconds %.3f'%mx)
