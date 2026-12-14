import numpy as np, ascii as A
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F=A.FONT; cw,ch,fs=5,8,8
font=ImageFont.truetype(F,fs); bx=font.getbbox("M"); gw=bx[2]-bx[0]+1; gh=int(fs*1.25)
R=" .,:;-=+*cxoeaO#%@"
def sprite(im,dim=1.0,ring=1,floor=0.3,sat=1.1):
    a=np.asarray(im).astype(np.float32)/255; rows,cols=im.height//ch,im.width//cw
    a=a[:rows*ch,:cols*cw]; col=a.reshape(rows,ch,cols,cw,3).mean((1,3))
    m=(np.asarray(im.convert('L'))[:rows*ch,:cols*cw]>16).reshape(rows,ch,cols,cw).mean((1,3))>0.4
    pad=lambda x:np.pad(x,ring)
    m=pad(m); col=np.pad(col,((ring,ring),(ring,ring),(0,0))); rows+=2*ring; cols+=2*ring
    dil=m.copy()
    for dy in range(-ring,ring+1):
        for dx in range(-ring,ring+1): dil|=np.roll(np.roll(m,dy,0),dx,1)
    lum=col@np.array([.299,.587,.114]); lo,hi=np.percentile(lum[m],2),np.percentile(lum[m],99.5)
    v=np.clip((lum-lo)/(hi-lo),0,1)**0.7
    img=Image.new('RGBA',(cols*gw,rows*gh),(0,0,0,0)); d=ImageDraw.Draw(img)
    for r in range(rows):
        for c in range(cols):
            if not dil[r,c]: continue
            d.rectangle([c*gw,r*gh,c*gw+gw-1,r*gh+gh-1],fill=(0,0,0,255))
            if not m[r,c]: continue
            cc=col[r,c]; mm=cc.mean(); cc=np.clip(mm+(cc-mm)*sat,0,1); vv=min(1,floor+v[r,c]*1.2)
            cc=np.clip(cc/(cc.max()+1e-4)*(0.1+0.85*vv)*dim,0,1)
            d.rectangle([c*gw,r*gh,c*gw+gw-1,r*gh+gh-1],fill=tuple(int(x*255*0.08) for x in cc)+(255,))
            d.text((c*gw,r*gh),R[min(len(R)-1,int(vv*(len(R)-1)))],font=font,fill=tuple(int(x*255) for x in cc)+(255,))
    return img

def trim(im,thr=12):
    a=np.asarray(im.convert('L')); ys,xs=np.where(a>thr); return im.crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
A.convert('v7/bb_src.png','/tmp/bb_a.png',cw=5,ch=8,fs=8,ramp=R,edges=False,sat=1.0,bg=0.08,gamma=1.0,vivid=0.25,void=0.02,auto=1,lift=0.85)
B=Image.open('/tmp/bb_a.png').convert('RGB'); print(B.size)
E=trim(Image.open('v7/enemy_src.png').convert('RGB')); eh=900; E=E.resize((int(E.width*eh/E.height),eh),Image.LANCZOS)
B=Image.open('v7/battle_ascii.png').convert('RGB'); dB=ImageDraw.Draw(B)
mk=Image.new('L',(1536,1024),0); am=np.asarray(E.convert('L'))>14; mk.paste(Image.fromarray((am*255).astype(np.uint8)),(768-E.width//2,70))
rows,cols=1024//ch,1536//cw; mc=np.asarray(mk)[:rows*ch,:cols*cw].reshape(rows,ch,cols,cw).mean((1,3))>110
dil=mc.copy()
for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)): dil|=np.roll(np.roll(mc,dy,0),dx,1)
for r,c in zip(*np.where(dil&~mc)): dB.rectangle([c*gw,r*gh,c*gw+gw-1,r*gh+gh-1],fill=(0,0,0))
Bn=np.asarray(B).astype(np.float32); g=Bn.mean(-1,keepdims=True); Dn=(g+(Bn-g)*0.55)*0.72
keep=np.asarray(Image.fromarray(((dil)*255).astype(np.uint8)).resize(B.size,Image.NEAREST))[...,None]>0
B=Image.fromarray(np.where(keep,Bn,Dn).clip(0,255).astype(np.uint8))
src=Image.open('v9/party_back_src.png').convert('RGB')
boxes=[(0,0,680,1024),(620,60,1110,1024),(1100,60,1536,1024)]
th=470
for i,(b,cx) in enumerate(zip(boxes,[300,640,1500])):
    h=trim(src.crop(b)); h=h.resize((int(h.width*th/h.height),th),Image.LANCZOS)
    s=sprite(h,1.0 if i==0 else 0.93,ring=1,floor=0.5,sat=1.6)
    x=(cx-s.width//2)//gw*gw; y=(B.height-s.height+40)//gh*gh; B.paste(s,(x,y),s)
B.save('v7/battle_ascii_party.png'); print('ok')
