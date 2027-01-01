"""Turns Google Sans Flex (semi-bold, fully rounded, Open Font License) into the bitmap fonts Connect IQ uses.
python fonts.py <font.ttf> <app folder>"""
import sys,os
from PIL import Image,ImageDraw,ImageFont
ttf,app=sys.argv[1:3]
FONTS={'time':(121,'0123456789:'),'ampm':(31.46,'APM'),'day':(33,' 0123456789/-\u00b0ADEFHIMNORSTUW'),'top':(36,'0123456789%-'),'large':(37,'0123456789,-.:'),'small':(33,'0123456789,-.k:')}
K=8 # draw large, then shrink, for smooth edges
# Each screen's folder and its scale against the 454 pixel design.
for q,sc in [(f'round-{w}x{w}',w/454) for w in(466,454,416,390,360,280,260,240,218)]+[('rectangle-448x486',1.04),('rectangle-320x360',.74)]:
    d=os.path.join(app,'resources-'+q,'fonts');os.makedirs(d,exist_ok=True);xml='<fonts>\n'
    for n,(z,chars) in FONTS.items():
        z*=sc;f=ImageFont.truetype(ttf,z*K);base=round(-f.getbbox('0',anchor='ls')[1]/K);low=0;G=[]
        for c in chars:
            x0,y0,x1,y1=f.getbbox(c,anchor='ls');l=int(x0//K)-1;t=int(y0//K)-1;r=int(-(-x1//K))+1;b=int(-(-y1//K))+1
            im=Image.new('L',((r-l)*K,(b-t)*K),0);ImageDraw.Draw(im).text((-l*K,-t*K),c,font=f,fill=255,anchor='ls')
            G.append((c,im.resize((r-l,b-t),Image.LANCZOS),l,t,f.getlength(c)/K));low=max(low,b)
        W=512 if z>60 else 256;x=y=1;rh=0;P=[]
        for g in G:
            w,h=g[1].size
            if x+w+1>W:x=1;y+=rh+1;rh=0
            P.append((x,y));x+=w+1;rh=max(rh,h)
        H=y+rh+1;sheet=Image.new('L',(W,H),0)
        for g,p in zip(G,P):sheet.paste(g[1],p)
        sheet.save(os.path.join(d,n+'.png'))
        o=[f'info face="{n}" size={round(z)} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
           f'common lineHeight={base+low} base={base} scaleW={W} scaleH={H} pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0',f'page id=0 file="{n}.png"',f'chars count={len(G)}']
        for (c,im,l,t,adv),(px,py) in zip(G,P):
            o.append(f'char id={ord(c)} x={px} y={py} width={im.width} height={im.height} xoffset={l} yoffset={base+t} xadvance={round(adv)} page=0 chnl=15')
        open(os.path.join(d,n+'.fnt'),'w',newline='\n').write('\n'.join(o)+'\n')
        xml+=f'  <font id="{n}" filename="{n}.fnt" antialias="true"/>\n'
        print(q,n,round(z,1),'cap',base,'sheet',W,H)
    open(os.path.join(d,'fonts.xml'),'w',newline='\n').write(xml+'</fonts>\n')
