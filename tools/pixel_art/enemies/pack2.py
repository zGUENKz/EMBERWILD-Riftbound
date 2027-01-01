import math,os,json,random,re,sys
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance
N=['sky_porter','cherub','valet','auctioneer','appraiser','magnate','diver','angler','dredger','tidebell','stalker','acolyte','twin','threshold']
BOSS=('appraiser','magnate','dredger','tidebell','twin','threshold')
DEATH={'sky_porter':'feather','cherub':'feather','valet':'coins','auctioneer':'coins','appraiser':'coins','magnate':'coins','diver':'bubble','angler':'bubble','dredger':'bubble','tidebell':'bubble','stalker':'void','acolyte':'void','twin':'void','threshold':'void'}
SPAWN={k:('drop' if k in BOSS else 'rise' if DEATH[k] in('coins','bubble') else 'tear') for k in N}
DIM={'magnate':.74,'appraiser':.82,'dredger':.9,'tidebell':.86,'cherub':.82,'sky_porter':.86,'auctioneer':.94}
AN={'idle':4,'walk':8,'attack':6,'hurt':3,'death':8}
F={}
for k in N:
    raw={}
    for a,n in AN.items():
        for d in range(8):
            for i in range(n):
                im=Image.open(f'/tmp/models/anim2/{k}_{a}_{d}_{i}.png').convert('RGBA'); al=im.split()[3].point(lambda v:255 if v>127 else 0)
                rgb=ImageEnhance.Contrast(ImageEnhance.Brightness(im.convert('RGB')).enhance(DIM.get(k,1))).enhance(1.12); raw[a,d,i]=(rgb,al)
    px=[c for (a,d,i),(rgb,al) in raw.items() if d in(0,2,4) and a!='hurt' for c,m in zip(rgb.getdata(),al.getdata()) if m]
    s=Image.new('RGB',(512,len(px)//512+1),px[0]); s.putdata(px+[px[0]]*(512*s.height-len(px))); pal=s.quantize(32,method=Image.MEDIANCUT)
    for key,(rgb,al) in raw.items():
        q=(rgb if key[0]=='hurt' and key[2]==0 else rgb.quantize(palette=pal,dither=Image.NONE).convert('RGB')).convert('RGBA'); q.putalpha(al)
        dil=rgb.filter(ImageFilter.MinFilter(3)).point(lambda v:int(v*.18)+4).convert('RGBA'); dil.putalpha(al.filter(ImageFilter.MaxFilter(3))); dil.alpha_composite(q); F[(k,)+key]=dil
    print('px',k,flush=True)
clip={(k,a) for (k,a,d,i),im in F.items() if im.getbbox() and (im.getbbox()[0]<=0 or im.getbbox()[1]<=0 or im.getbbox()[2]>=im.width or im.getbbox()[3]>=im.height)}
print('clipped',sorted(clip))
def floor(k,w): return int(w/2+(1.4 if k in BOSS else .7 if k=='stalker' else .98)*.883*160/2.3)
fx=open('/tmp/models/fx.py').read()
helpers=fx[fx.index('NS,ND=14,18'):fx.index('def death(k,d):')].replace('def floor(k,w): return int(w/2+(1.4 if k in boss else .7 if k==\'crawler\' else .98)*.883*160/2.3)\n','')
body=fx[fx.index('def death(k,d):'):fx.index('S={(k,n,d)')]
boss=BOSS
exec(helpers)
# district death styles replace the ember/rift particle branch
new='''        elif kind in ('feather','coins','bubble','void'):
            if kind=='bubble': glow(c,cx,fy,(bb[2]-bb[0])*(.4+T*.5),8+T*14,(90,220,210),int(190*(1-T)))
            if kind=='void':
                if f<9: glow(c,cx,cy,max(4,(bb[2]-bb[0])*.7*(1-f/9)),max(3,(bb[3]-bb[1])*.5*(1-f/9)),(200,130,255),230)
                else: glow(c,cx,cy,(f-8)*(bb[2]-bb[0])*.16,(f-8)*9,(230,200,255),max(0,240-(f-9)*45))
            for (x,y,t,r),(vx,vy,u) in zip(ch,vel):
                rel=r*.3 if kind!='bubble' else (1-(y-bb[1])/max(1,bb[3]-bb[1]))*.2+r*.2
                a=T-rel
                if a<=0: put(c,t,x,y); continue
                life=1-a/.7
                if life<=0 or u<.2: continue
                ground=fy-3+vy*9
                if kind=='coins':
                    X=x+vx*70*a; Y=min(ground,y-a*(80+u*90)+a*a*380)
                    col=(255,214,90) if int(u*10+f)%3 else (255,244,190)
                    tt=tint(t,col,min(1,a*6),min(1,life*2))
                elif kind=='feather':
                    X=x+math.sin(a*11+u*7)*13*a*2+vx*34*a; Y=min(ground,y-a*40+a*a*150)
                    tt=tint(t,(244,248,255) if u<.75 else (140,190,230),min(.9,a*5),min(1,life*1.8))
                    if u>.55: tt=tt.resize((5,2),Image.NEAREST)
                elif kind=='bubble':
                    if u<.6:
                        X=x+vx*60*a; Y=min(ground,y-a*60+a*a*300)
                        tt=tint(t,(70,190,190),min(.9,a*4),min(1,life*1.6))
                    else:
                        X=x+math.sin(a*16+u*9)*5; Y=y-a*(60+u*70)
                        tt=Image.new('RGBA',(5,5)); ImageDraw.Draw(tt).ellipse((0,0,4,4),outline=(190,255,240,int(255*min(1,life*1.5))))
                else:
                    k_=min(1,a/.32)
                    if k_<1:
                        ang=a*9*(1 if u>.5 else -1); dx=x-cx; dy=y-cy
                        X=cx+(dx*math.cos(ang)-dy*math.sin(ang))*(1-k_); Y=cy+(dx*math.sin(ang)+dy*math.cos(ang))*(1-k_)
                        tt=tint(t,(150,70,230),min(.9,k_*1.4))
                    else:
                        b=a-.32; ang=u*40
                        X=cx+math.cos(ang)*b*(120+u*120); Y=cy+math.sin(ang)*b*(70+u*70)
                        tt=tint(t,(235,215,255),.9,max(0,1-b/.3)).crop((0,0,2,2))
                put(c,tt,X,Y)
        else:
'''
body=body.replace("        else:\n            col=(190,110,255) if kind=='rift'",new+"            col=(190,110,255) if kind=='rift'",1)
body=body.replace("for (x,y,t,r),(vx,vy,u) in zip(ch,vel):\n            if kind=='wreck':","for (x,y,t,r),(vx,vy,u) in zip(ch if kind in('rift','ember','wreck') else [],vel):\n            if kind=='wreck':")
# the wreck/ember/rift loop must sit under the last branch only
exec(body)
def shelf(items,W):
    order=sorted(range(len(items)),key=lambda i:-items[i][1].height); x=y=rh=0; pos=[None]*len(items)
    for i in order:
        w,h=items[i][1].size
        if x+w+1>W: x=0; y+=rh+1; rh=0
        pos[i]=(x,y); x+=w+1; rh=max(rh,h)
    a=Image.new('RGBA',(W,(y+rh+4)//4*4))
    for (k,im),p in zip(items,pos): a.paste(im,p)
    return a,pos
OUT='/home/claude/emberwild-riftbound/assets/sprites/'
def pack(name,k,anims,dirs,get):
    items=[];meta=[]
    for a,n in anims:
        for d in dirs:
            for i in range(n):
                im=get(a,d,i); bb=im.getbbox() or (0,0,1,1); items.append(((a,d,i),im.crop(bb))); meta.append((bb,im.width))
    W=1024
    while True:
        atlas,pos=shelf(items,W)
        if atlas.height<=W*1.25 or W>=4096: break
        W*=2
    fr={}
    for ((a,d,i),im),(bb,w),p in zip(items,meta,pos):
        fr.setdefault(a,{}).setdefault(str(d),[]).append([p[0],p[1],im.width,im.height,bb[0]-w//2,bb[1]-floor(k,w)])
    atlas.save(OUT+name+'.png',optimize=True)
    json.dump({'dirs':list(dirs),'anims':fr},open(OUT+name+'.json','w'),separators=(',',':'))
    print(name,atlas.size,os.path.getsize(OUT+name+'.png')//1024,'KB',flush=True)
for k in N:
    pack(k,k,list(AN.items()),range(8),lambda a,d,i:F[k,a,d,i])
    S={(n,d):(spawn if n=='spawn' else death)(k,d) for n in('spawn','shatter') for d in(0,2,4,6)}
    pack(k+'_fx',k,[('spawn',14),('shatter',18)],[0,2,4,6],lambda a,d,i:S[a,d][i])
# preview sheet and death gif
from PIL import ImageFont
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',15)
G=[('CLOUDREACH',['sky_porter','cherub'],['foreman','warden']),('GILDED WARD',['valet','auctioneer'],['appraiser','magnate']),('THE UNDERTOW',['diver','angler'],['dredger','tidebell']),('THE RIFT SCAR',['stalker','acolyte'],['twin','threshold'])]
sheet=Image.new('RGB',(900,4*300),'#101a2b'); d_=ImageDraw.Draw(sheet)
def frame0(k,d=0):
    if k in N: return F[k,'idle',d,0]
    j=json.load(open(OUT+k+'.json'))['anims']['idle'][str(d)][0]; c=Image.new('RGBA',(448,448))
    c.paste(Image.open(OUT+k+'.png').crop((j[0],j[1],j[0]+j[2],j[1]+j[3])),(224+j[4],floor('magnate',448)+j[5])); return c
for row,(title,mons,big) in enumerate(G):
    y=row*300; d_.rectangle((2,y+2,897,y+297),outline='#b8893e'); d_.text((12,y+8),title,font=f,fill='#d9b36a')
    x=0
    for k,w in zip(mons+big,(170,170,260,300)):
        im=frame0(k); bb=im.getbbox(); c=im.crop(bb)
        if k=='foreman': c=c.resize((int(c.width*.74),int(c.height*.74)),Image.NEAREST)
        sheet.paste(c,(x+(w-c.width)//2,y+272-c.height),c); d_.text((x+w//2,y+286),k.upper().replace('_',' '),font=f,fill='#8d99a3',anchor='mm'); x+=w
sheet.save('/home/claude/emberwild-district-roster.png')
frames=[]
order=['sky_porter','cherub','valet','appraiser','diver','tidebell','stalker','threshold']
seqs={k:death(k,1) for k in order}
for t in range(24):
    c=Image.new('RGBA',(880,460),'#101a2b'); dr=ImageDraw.Draw(c)
    for j,k in enumerate(order):
        x=(j%4)*220; y=(j//4)*230
        im=F[k,'idle',1,t%4] if t<3 else seqs[k][min(17,t-3)]
        w=im.width; fy=floor(k,w); box=300 if k in BOSS else 200
        cell=im.crop((w//2-box//2,fy-box+30,w//2+box//2,fy+30)).resize((210,210),Image.NEAREST)
        c.alpha_composite(cell,(x+5,y))
        dr.text((x+110,y+218),f'{k.upper()} · {DEATH[k]}',font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',11),fill='#8d99a3',anchor='mm')
    frames.append(c.convert('RGB'))
frames[0].save('/home/claude/emberwild-district-deaths.gif',save_all=True,append_images=frames[1:],duration=100,loop=0,optimize=True)
strip=Image.new('RGB',(880,920)); strip.paste(frames[8],(0,0)); strip.paste(frames[14],(0,460)); strip.save('/tmp/models/chk_deaths.png')
