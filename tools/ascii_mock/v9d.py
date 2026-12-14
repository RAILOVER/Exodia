import sys, numpy as np, ascii as A
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
P=float(sys.argv[1]); OUT=sys.argv[2]; QN=int(sys.argv[3]); LT=float(sys.argv[4]); F=A.FONT
def trim(im,thr=12):
    a=np.asarray(im.convert('L')); ys,xs=np.where(a>thr); return im.crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
def bmask(im,thr=14):
    a=np.asarray(im.convert('L')); return Image.fromarray(((a>thr)*255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
import os; src=Image.open(os.environ.get('SRC','v9/map_src.png')).convert('RGB')
H=Image.open('v7/heroes_src.png').convert('RGB')
heroes=[trim(H.crop((100,180,520,820))),trim(H.crop((600,180,950,820))),trim(H.crop((1080,180,1420,820)))]
th=230; heroes=[h.resize((int(h.width*th/h.height),th),Image.LANCZOS) for h in heroes]
pos=[(760,400),(690,590),(800,770)]
comp=src.copy(); hm=Image.new('L',src.size,0)
for h,(x,y) in zip(heroes,pos):
    m=bmask(h); x-=h.width//2; comp.paste(h,(x,y),m); hm.paste(m,(x,y),m)
cw,ch,fs=5,8,8
Hh,Ww=comp.height,comp.width; rows,cols=Hh//ch,Ww//cw
def cellmean(a):
    a=a[:rows*ch,:cols*cw]; return a.reshape(rows,ch,cols,cw,*a.shape[2:]).mean((1,3))
a=np.asarray(comp).astype(np.float32)/255; col=cellmean(a)
hmc=cellmean(np.asarray(hm).astype(np.float32)/255)>0.4
sm=np.asarray(comp.filter(ImageFilter.MedianFilter(11)).convert('L')).astype(np.float32)/255
gx=np.zeros_like(sm); gy=np.zeros_like(sm); gx[:,2:-2]=sm[:,4:]-sm[:,:-4]; gy[2:-2]=sm[4:]-sm[:-4]
g=np.hypot(gx,gy); gc=cellmean(g); gxc=cellmean(gx); gyc=cellmean(gy)
ang=(np.degrees(np.arctan2(gyc,gxc))+180)%180
lum=col@np.array([.299,.587,.114])
lo,hi=np.percentile(lum,2),np.percentile(lum,99.7); v=np.clip((lum-lo)/(hi-lo),0,1)**0.62
t1=np.percentile(gc,P); t0=np.percentile(gc,P-6)
dil=np.zeros_like(hmc)
for dy in (-1,0,1):
    for dx in (-1,0,1): dil|=np.roll(np.roll(hmc,dy,0),dx,1)
ring=dil&~hmc
cim=Image.fromarray((cellmean(np.asarray(comp.filter(ImageFilter.MedianFilter(9))).astype(np.float32))).astype(np.uint8))
q=cim.quantize(colors=QN,method=Image.Quantize.MEDIANCUT).filter(ImageFilter.ModeFilter(5))
lab=np.asarray(q); pal=np.array(q.getpalette()[:QN*3]).reshape(-1,3)/255; ll=pal@np.array([.299,.587,.114])
bd=np.zeros_like(hmc)
DK=float(os.environ.get('DK','0'))
if DK>0:
    L=src.convert('L'); sl=np.asarray(L).astype(np.float32)/255
    cl=np.asarray(L.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))).astype(np.float32)/255
    bd|=cellmean(((cl-sl)>DK).astype(np.float32))>0.3

for dy,dx in ((0,1),(1,0)):
    o=np.roll(np.roll(lab,-dy,0),-dx,1); diff=(lab!=o)&(np.abs(ll[lab]-ll[o])>LT)
    bd|=diff

m_=col.mean(-1,keepdims=True); col=np.clip(m_+(col-m_)*1.2,0,1)
font=ImageFont.truetype(F,fs); bx=font.getbbox("M"); gw=bx[2]-bx[0]+1; gh=int(fs*1.25)
img=Image.new('RGB',(cols*gw,rows*gh)); d=ImageDraw.Draw(img)
R=" .,:;-=+*cxoeaO#%@"
for r in range(rows):
    for c in range(cols):
        if ring[r,c]: continue
        cc=col[r,c]; vv=v[r,c]; hero=hmc[r,c]
        if hero:
            mm=cc.mean(); cc=np.clip(mm+(cc-mm)*1.3,0,1); vv=min(1,0.3+vv*1.3)
        mx=cc.max()+1e-4; cc=np.clip(cc/mx*(0.22+0.9*vv),0,1)
        if not hero and (gc[r,c]>t1 or bd[r,c]): continue          # strong contour -> void line
        if vv<0.05: continue
        if not hero and gc[r,c]>t0:
            t=ang[r,c]; chx='|' if (t<22 or t>158) else ('-' if 68<t<112 else ('/' if t<68 else '\\')); cc=cc*0.8
        else: chx=R[min(len(R)-1,int(vv*(len(R)-1)))]
        d.rectangle([c*gw,r*gh,c*gw+gw-1,r*gh+gh-1],fill=tuple(int(x*255*0.08) for x in cc))
        if chx!=' ': d.text((c*gw,r*gh),chx,font=font,fill=tuple(int(x*255) for x in cc))
glow=img.filter(ImageFilter.GaussianBlur(4)); img=ImageChops.add(img,glow.point(lambda x:int(x*0.3)))
ui=ImageFont.truetype(F,18); W=img.width
out=Image.new('RGB',(W,img.height+48)); out.paste(img,(0,0)); d=ImageDraw.Draw(out)
d.line([0,img.height,W,img.height],fill=(110,30,28),width=2)
d.text((18,img.height+13),"COUR DES PORTES   ·   meneur : ALDRIC   ·   torche 41%",font=ui,fill=(210,195,165))
d.text((W-520,img.height+13),"[E] examiner   [Tab] fiches   [Échap] menu",font=ui,fill=(130,125,115))
out.save(OUT); w,h=out.size; out.crop((w//2-350,h//2-330,w//2+250,h//2+70)).save(OUT.replace('.png','_z.png')); print(OUT,out.size)
