import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os
FONT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","game","assets","fonts","JetBrainsMono-Bold.ttf")
RAMP=" .:-=+*x#%@"
def convert(src,out,cw=4,ch=6,fs=14,grade=None,torch=None,gamma=1.0,sat=1.0,edges=True,bg=0.22,crop=None,scale=1,vivid=0.0,void=0.0,ramp=None,auto=0,lift=1.0):
    im=Image.open(src).convert('RGB')
    if crop: im=im.crop(crop)
    if scale!=1: im=im.resize((im.width*scale,im.height*scale),Image.NEAREST)
    if auto:
        from PIL import ImageOps; im=ImageOps.autocontrast(im,cutoff=auto)
    if lift!=1.0: im=im.point(lambda x:int(255*((x/255)**lift)))
    a=np.asarray(im).astype(np.float32)/255
    H,W=a.shape[:2]; rows,cols=H//ch,W//cw
    a=a[:rows*ch,:cols*cw]
    cell=a.reshape(rows,ch,cols,cw,3).mean((1,3))
    lum=cell@np.array([.299,.587,.114])
    g=np.asarray(im.convert('L')).astype(np.float32)[:rows*ch,:cols*cw]/255
    gx=np.zeros_like(g); gy=np.zeros_like(g)
    gx[:,1:-1]=g[:,2:]-g[:,:-2]; gy[1:-1]=g[2:]-g[:-2]
    gxc=gx.reshape(rows,ch,cols,cw).mean((1,3)); gyc=gy.reshape(rows,ch,cols,cw).mean((1,3))
    mag=np.hypot(gxc,gyc); ang=(np.degrees(np.arctan2(gyc,gxc))+180)%180
    # lighting
    yy,xx=np.mgrid[0:rows,0:cols]
    light=np.ones_like(lum)
    if torch:
        light=np.zeros_like(lum)+torch.get('ambient',0.15)
        for (tx,ty,r,col) in torch['lights']:
            d=np.hypot((xx-tx*cols)*cw,(yy-ty*rows)*ch)/(r*W)
            light+=np.clip(1-d,0,1)**1.6
        light=np.clip(light,0,1.25)
    col=cell.copy()
    m=col.mean(-1,keepdims=True); col=m+(col-m)*sat
    if torch:
        warm=np.array([1.0,0.78,0.5]); col=col*(1-0.35*np.clip(light,0,1)[...,None])+col*warm*0.35*np.clip(light,0,1)[...,None]
    v=np.clip(lum*light,0,1)**gamma
    col=np.clip(col*light[...,None],0,1)
    # brighten glyph colour so thin strokes read
    mx=col.max(-1,keepdims=True)+1e-4; col=np.clip(col/mx*np.clip(mx*1.6,0,1),0,1)
    if vivid>0:
        mx=col.max(-1,keepdims=True)+1e-4; col=np.clip(col/mx*np.clip(vivid+(1-vivid)*mx*1.4,0,1),0,1)
    font=ImageFont.truetype(FONT,fs); bx=font.getbbox("M"); gw=bx[2]-bx[0]+1; gh=int(fs*1.25)
    img=Image.new('RGB',(cols*gw,rows*gh),(0,0,0)); d=ImageDraw.Draw(img)
    for r in range(rows):
        for c in range(cols):
            L=v[r,c]
            if lum[r,c]<void: continue
            if bg>0:
                cc=tuple(int(x*255*bg) for x in col[r,c]); d.rectangle([c*gw,r*gh,c*gw+gw-1,r*gh+gh-1],fill=cc)
            if L<0.04: continue
            if edges and mag[r,c]>0.09 and L>0.12:
                t=ang[r,c]; chr_= '|' if (t<22 or t>158) else ('-' if 68<t<112 else ('/' if t<68 else '\\'))
            else:
                R=ramp or RAMP; chr_=R[min(len(R)-1,int(L*(len(R)-1)))]
            if chr_==' ': continue
            d.text((c*gw,r*gh),chr_,font=font,fill=tuple(int(x*255) for x in col[r,c]))
    if grade=='glow':
        glow=img.filter(ImageFilter.GaussianBlur(6)); img=Image.blend(img,Image.eval(Image.composite(glow,img,glow.convert('L')),lambda x:x),0.0)
        from PIL import ImageChops; img=ImageChops.add(img,glow.point(lambda x:int(x*0.55)))
    img.save(out); print(out,img.size,rows,cols)
if __name__=="__main__":
    convert(sys.argv[1],sys.argv[2])
