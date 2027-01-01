"""Worst-case fit of every row on every screen, from the face's own fonts and icons and FaceView.mc's arithmetic: python fit.py (needs numpy and Pillow)"""
import os,re,math,itertools,datetime
import numpy as np
from PIL import Image
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../')
SC=[(f'round-{w}x{w}',w,w) for w in(466,454,416,390,360,280,260,240,218)]+[('rectangle-448x486',448,486),('rectangle-320x360',320,360)]
rnd=lambda n:math.floor(n+.5)
class F:
    def __init__(s,p):
        t=open(p).read();s.base=int(re.search(r'base=(\d+)',t)[1]);sh=np.array(Image.open(p[:-3]+'png').convert('L'));s.g={}
        for m in re.finditer(r'char id=(\d+) x=(\d+) y=(\d+) width=(\d+) height=(\d+) xoffset=(-?\d+) yoffset=(-?\d+) xadvance=(\d+)',t):
            i,x,y,w,h,xo,yo,a=map(int,m.groups());ys,xs=np.nonzero(sh[y:y+h,x:x+w]>60);s.g[chr(i)]=(xs+xo,ys+yo,a)
    def w(s,t):return sum(s.g[c][2] for c in t)
    def wide(s):return max('0123456789',key=lambda c:s.g[c][2])
class S:
    def __init__(s,q,W,H):
        s.q,s.W,s.H=q,W,H;s.k=W/454;s.near=s.far=0
        if W!=H:s.k=1.04 if W>400 else .74;s.near,s.far=11.5,21.2
        s.top0=(H-454*s.k)/2;s.f={n:F(f'{A}resources-{q}/fonts/{n}.fnt') for n in('time','ampm','day','large','small','top')};s.ic={}
    def px(s,u):return rnd(u*s.k)
    def line(s,u):return rnd(s.top0+u*s.k)
    def icon(s,n):
        if n not in s.ic:
            a=np.array(Image.open(f'{A}resources-{s.q}/drawables/{n}.png').convert('L'));ys,xs=np.nonzero(a>60);s.ic[n]=(xs,ys)
        return s.ic[n]
    def room(s,xs,ys):
        """Pixels between the furthest lit pixel and the edge of the glass."""
        if s.W==s.H:
            c=(s.W-1)/2;return s.W/2-np.hypot(xs-c,ys-c).max()
        return min(xs.min(),s.W-1-xs.max(),ys.min(),s.H-1-ys.max())
    def txt(s,f,t,x,y,m):
        # Only the outer glyphs can be nearest the edge.
        for c in t[:-2]:x+=f.g[c][2]
        for c in t[-2:]:
            X,Y,a=f.g[c];x+=a
            if len(X):m=min(m,s.room(X+x-a,Y+y))
        return m
K={'heart':('200','heart'),'steps':('n','steps'),'body':('100','body_full'),'stress':('100','stress_high'),'calories':('n','calories'),'minutes':('m','minutes'),
 'floors':('nnn','floors'),'distance':('d','distance'),'breathing':('nn','breathing'),'oxygen':('100','oxygen'),'recovery':('nn','recovery'),'sleep':('100','sleep'),'rain':('100','rainchance'),'sun':('sun','sunrise')}
LONG={'steps','calories','minutes','distance','sun'}
def texts(f,k,small):
    d=f.wide();v=K[k][0]
    if v=='n':return ['--',d+','+d*3]+([d*2+'.'+d+'k',d*3+'k'] if small else [d*2+','+d*3])
    if v=='m':return ['--',d+','+d*3]
    if v=='d':return ['--',d*2+'.'+d,d*3]
    if v=='sun':return ['--',d*2+':'+d*2]
    return ['--',v.replace('n',d)] if 'n' in v else ['--',v,d*3]
def row(s,ks,outer):
    small=len(ks)==3 or(outer and any(k in LONG for k in ks));f=s.f['small' if small else 'large'];p='s_' if small else ''
    icon=s.px(33*39/37 if small else 39);lead=s.px(33*1.22 if small else 37*1.33);gap=s.px(33*.55 if small else 37*.8);y=s.line(358.4+s.far if outer else 301.6+s.near)
    T=[max(texts(f,k,small),key=f.w) for k in ks];tot=lead*len(ks)+gap*(len(ks)-1)+sum(map(f.w,T));x=int((s.W-tot)/2);ty=y+int((icon-f.base)/2)
    X,Y=s.icon(p+K[ks[0]][1]);m=s.room(X+x,Y+y);e=x+tot-f.w(T[-1]);m=s.txt(f,T[-1],e,ty,m)
    # Gap between a number and the next icon, in lit pixels.
    g=99;cx=x
    for i,k in enumerate(ks):
        ix=s.icon(p+K[k][1])[0];c=T[i][0];g=min(g,lead+f.g[c][0].min()-ix.max()-1);end=cx+lead+f.w(T[i])
        if i+1<len(ks):g=min(g,gap+s.icon(p+K[ks[i+1]][1])[0].min()+f.g[T[i][-1]][2]-f.g[T[i][-1]][0].max()-1)
        cx=end+gap
    return m,g,T
for q,W,H in SC:
    s=S(q,W,H);out=[]
    for outer in(False,True):
        n=0;best=(999,);tight=(999,)
        sl=[list(K)]*(2 if outer else 3)
        for c in itertools.product(*[x+[None] for x in sl]):
            ks=[k for k in c if k]
            if not ks or len(set(ks))<len(ks) or sum(k in LONG for k in ks)>1:continue
            n+=1;m,g,T=row(s,ks,outer);best=min(best,(m,ks,T));tight=min(tight,(g,ks))
        out.append(f"{'bottom' if outer else 'under'} {n} combos, edge {best[0]:.1f} {'+'.join(best[1])}, inner gap {tight[0]} {'+'.join(tight[1])}")
    f=s.f['day'];d=f.wide();icon,lead,gap=s.px(39),s.px(33*1.33),s.px(33*.6);y=s.line(113.4-s.near);ty=y+int((icon-f.base)/2);mn=dm=999
    dates=set()
    for i in range(3653):
        t=datetime.date(2027,1,1)+datetime.timedelta(i)
        for a in(t.strftime('%d/%m/%y'),t.strftime('%m/%d/%y'),t.strftime('%y-%m-%d')):dates.add((a,t.strftime('%a').upper()))
    for day in('SUN','MON','TUE','WED','THU','FRI','SAT'):
        for a in sorted({a for a,b in dates if b==day},key=f.w)[-4:]:
            for warm in('-40\u00b0','120\u00b0','--','9\u00b0','-29\u00b0'):
                tot=f.w(a)+gap+f.w(day)+gap+lead+f.w(warm);x=int((W-tot)/2);X,Y,_=f.g[a[0]];m=s.txt(f,warm,x+tot-f.w(warm),ty,s.room(X+x,Y+ty));mn=min(mn,m)
                if W*H>300*300:
                    for j in range(0,1440,1):
                        dx=9*math.sin(j*math.pi/10);dy=12*math.sin(j*math.pi/14)
                        if j>=140:break
                        dm=min(dm,s.room(X+x+rnd(dx*s.k),Y+ty+rnd(dy*s.k)))
    b,a=s.f['time'],s.f['ampm'];tm=999
    for h in range(24):
        for mi in range(60):
            for t,hf in((f'{h%12 or 12:02d}:{mi:02d}','AM' if h<12 else 'PM'),(f'{h:02d}:{mi:02d}','')):
                g=s.px(8.5) if hf else 0;w=b.w(t);x=W/2-(w+g+a.w(hf))/2;base=rnd(H/2+b.base/2);X,Y,_=b.g[t[0]];tm=min(tm,s.room(X+rnd(x),Y+base-b.base))
                tm=s.txt(a,hf,rnd(x+w+g),base-a.base,tm) if hf else s.txt(b,t,rnd(x),base-b.base,tm)
    f=s.f['top'];icon,lead,gap=s.px(38),s.px(36*1.33),s.px(36*.8);y=s.line(57.4-s.far);ty=y+int((icon-f.base)/2);tp=[]
    for c in('99','999'):
        tot=lead*2+gap+f.w(c)+f.w('100%');x=int((W-tot)/2);X,Y=s.icon('bell');tp.append(s.txt(f,'100%',x+tot-f.w('100%'),ty,s.room(X+x,Y+y)))
    print(q,*out,f'date {mn:.1f} dimmed+drift {dm:.1f} | time {tm:.1f} | top 2-digit {tp[0]:.1f} 3-digit {tp[1]:.1f}',sep='\n   ')
