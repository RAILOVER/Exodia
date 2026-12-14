import numpy as np, ascii as A
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F=A.FONT
def trim(im,thr=12):
    a=np.asarray(im.convert('L')); ys,xs=np.where(a>thr); return im.crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
def bmask(im,thr=14):
    a=np.asarray(im.convert('L')); return Image.fromarray(((a>thr)*255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
def cells(im,cw,ch):
    a=np.asarray(im).astype(np.float32)/255; H,W=a.shape[:2]; r,c=H//cw and H//ch,W//cw
    a=a[:r*ch,:c*cw]; return a.reshape(r,ch,c,cw,-1).mean((1,3)) if a.ndim==3 else a.reshape(r,ch,c,cw).mean((1,3))
# ================= BATTLE
B=Image.open('v7/battle_ascii_party.png').convert('RGB'); W=B.width
def port(im,box,n=120):
    im=im.crop(box).resize((n,n),Image.LANCZOS); im.save('/tmp/pp.png')
    A.convert('/tmp/pp.png','/tmp/pp_a.png',cw=2,ch=3,fs=6,ramp=" .,:;-=+*cxoeaO#%@",edges=False,sat=1.15,bg=0.12,gamma=0.8,vivid=0.5,void=0.03,auto=1,lift=0.75)
    return Image.open('/tmp/pp_a.png').copy()
p0=Image.open('v6/portrait_src.png').convert('RGB'); w0,h0=p0.size
P=[port(p0,(int(w0*.18),int(h0*.08),int(w0*.82),int(h0*.08)+int(w0*.64))),
   port(Image.open('v8/portraits2_src.png').convert('RGB'),(120,120,680,680)),
   port(Image.open('v8/portraits2_src.png').convert('RGB'),(900,120,1460,680))]
uf=ImageFont.truetype(F,17); sf=ImageFont.truetype(F,14); tf=ImageFont.truetype(F,22)
BONE=(226,212,180); GREY=(120,116,108); DIM=(70,66,62); RED=(200,40,36); BLOOD=(120,18,16); CY=(80,200,205); GOLD=(215,170,90)
d=ImageDraw.Draw(B,'RGBA')
def frame(x0,y0,x1,y1,col,dbl=False,fill=(0,0,0,215),title=None):
    d.rectangle([x0,y0,x1,y1],fill=fill); d.rectangle([x0,y0,x1,y1],outline=col,width=2)
    if dbl: d.rectangle([x0+5,y0+5,x1-5,y1-5],outline=col,width=1)
    if title:
        tw=d.textlength(title,font=sf); d.rectangle([x0+14,y0-9,x0+26+tw,y0+9],fill=(0,0,0,255)); d.text((x0+20,y0-8),title,font=sf,fill=col)
# target submenu next to enemy
tx,ty=1270,330
frame(tx,ty,tx+380,ty+230,BONE,title=" CIBLE ")
parts=[("Tête","62%","coup mortel"),("Bras-lame","78%","désarme"),("Torse","85%",""),("Jambes","80%","ralentit")]
for i,(n,p,e) in enumerate(parts):
    y=ty+26+i*48
    if i==1: d.rectangle([tx+10,y-6,tx+370,y+34],fill=(110,20,18,255))
    d.text((tx+22,y),("▶ " if i==1 else "  ")+n,font=uf,fill=BONE if i==1 else GREY)
    d.text((tx+46,y+20),e,font=sf,fill=(230,150,140) if i==1 else DIM)
d.line([tx,ty+130,1010,300],fill=(200,60,50,160),width=2)
# bottom panel
ph=300; out=Image.new('RGB',(W,B.height+ph)); out.paste(B,(0,0)); d=ImageDraw.Draw(out,'RGBA'); y0=B.height
d.rectangle([0,y0,W,y0+ph],fill=(6,5,5)); d.line([0,y0,W,y0],fill=BLOOD,width=3)
# command box
cx0,cy0=20,y0+24; frame(cx0,cy0,cx0+300,y0+ph-16,BONE,dbl=True,title=" ALDRIC ")
cmds=["Attaquer","Techniques","Parler","Objets","Garde","S'interposer","Fuir"]
for i,cmd in enumerate(cmds):
    y=cy0+20+i*34
    if i==0: d.rectangle([cx0+12,y-4,cx0+288,y+26],fill=(110,20,18,255))
    d.text((cx0+28,y),("▶ " if i==0 else "  ")+cmd,font=uf,fill=BONE if i==0 else GREY)
# hero cards
heroes=[("ALDRIC","Mercenaire",14,20,62,"bras de fer"),("SELKE","Érudite",9,16,41,"peur"),("VARN","Voleur",11,18,88,"")]
cwid=(W-360)//3
for i,(n,cl,hp,mh,hu,st) in enumerate(heroes):
    x0=340+i*cwid; x1=x0+cwid-16; act=i==0
    frame(x0,cy0,x1,y0+ph-16,BONE if act else DIM,dbl=act)
    p=P[i]; s_=(ph-100)/p.height; p=p.resize((int(p.width*s_),int(p.height*s_)),Image.LANCZOS)
    out.paste(p,(x0+12,cy0+14))
    tx_=x0+24+p.width
    d.text((tx_,cy0+16),n,font=tf,fill=BONE if act else (170,160,145)); d.text((tx_,cy0+46),cl,font=sf,fill=GREY)
    d.text((tx_,cy0+84),"PV",font=sf,fill=GREY); n_=round(12*hp/mh); d.text((tx_+40,cy0+80),"█"*n_+"░"*(12-n_),font=sf,fill=RED); d.text((tx_+40,cy0+100),f"{hp}/{mh}",font=sf,fill=GREY)
    d.text((tx_,cy0+134),"HUM",font=sf,fill=GREY); b=round(12*hu/100); d.text((tx_+40,cy0+130),"█"*b+"░"*(12-b),font=sf,fill=CY if hu>50 else ((90,150,155) if hu>30 else (150,80,160)))
    d.text((tx_+40,cy0+150),f"{hu}%",font=sf,fill=GREY)
    if st: d.text((tx_,cy0+190),"◆ "+st,font=sf,fill=(190,130,120))
out.save('v9/battle_ui2.png'); print('battle',out.size)
