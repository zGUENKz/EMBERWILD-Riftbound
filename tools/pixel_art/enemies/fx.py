from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
import random, math, os, shutil
exec(open('/tmp/models/anims.py').read().split('# sprite sheets')[0])
E=['scav','gunner','rifted','crawler','radio','guard','foreman','warden']
DEATH={'rifted':'rift','crawler':'rift','radio':'rift','scav':'ember','gunner':'ember','guard':'ember','foreman':'wreck','warden':'wreck'}
SPAWN={'rifted':'tear','crawler':'tear','radio':'tear','scav':'rise','gunner':'rise','guard':'drop','foreman':'drop','warden':'drop'}
NS,ND=14,18
def floor(k,w): return int(w/2+(1.4 if k in boss else .7 if k=='crawler' else .98)*.883*160/2.3)
def chunks(im,rnd,s=3):
    out=[]; bb=im.getbbox()
    for y in range(bb[1],bb[3],s):
        for x in range(bb[0],bb[2],s):
            t=im.crop((x,y,x+s,y+s))
            if t.getbbox(): out.append((x,y,t,rnd.random()))
    return out,bb
def tint(t,col,a,al=1.0):
    r=Image.blend(t.convert('RGB'),Image.new('RGB',t.size,col),a).convert('RGBA')
    r.putalpha(t.split()[3].point(lambda v:int(v*al))); return r
def put(c,t,x,y):
    x,y=int(x),int(y)
    if 0<=x<c.width-t.width and 0<=y<c.height-t.height: c.alpha_composite(t,(x,y))
def glow(c,cx,cy,rx,ry,col,a):
    g=Image.new('RGBA',c.size); d=ImageDraw.Draw(g)
    d.ellipse((cx-rx,cy-ry,cx+rx,cy+ry),outline=col+(a,),width=2); d.ellipse((cx-rx*.55,cy-ry*.55,cx+rx*.55,cy+ry*.55),fill=col+(a//3,))
    c.alpha_composite(g)

def death(k,d):
    w=F[k,'idle',d,0].width; kind=DEATH[k]; fy=floor(k,w); rnd=random.Random(hash((k,d))&0xffff)
    pre=[F[k,'hurt',d,0],F[k,'hurt',d,1]]+[F[k,'death',d,i] for i in (1,2,3,4)]
    src=pre[-1]; ch,bb=chunks(src,rnd,4 if k in boss else 3); cx=(bb[0]+bb[2])/2; cy=(bb[1]+bb[3])/2
    vel=[(rnd.uniform(-1,1),rnd.uniform(-1,1),rnd.random()) for _ in ch]
    out=[p.copy() for p in pre]
    for f in range(ND-len(pre)):
        T=(f+1)/(ND-len(pre)); c=Image.new('RGBA',(w,w))
        if kind=='wreck':
            if f<5: glow(c,cx,cy,12+f*18,9+f*13,(255,170,70),max(0,230-f*45))
        else:
            col=(190,110,255) if kind=='rift' else (255,130,50)
            glow(c,cx,fy,(bb[2]-bb[0])*.55,11,col,int(120*(1-T)))
        for (x,y,t,r),(vx,vy,u) in zip(ch,vel):
            if kind=='wreck':
                dx=(x-cx)/max(1,bb[2]-bb[0]); age=f
                X=x+(dx*10+vx*3.2)*age; Y=y+(-4-u*6)*age+1.15*age*age
                ground=fy-3+vy*9
                if Y>ground: Y=ground; X=x+(dx*10+vx*3.2)*min(age,7)
                tt=tint(t,(20,22,28),min(.55,T*.6),1 if T<.65 else max(0,1-(T-.65)/.35))
                put(c,tt,X,Y)
                if u>.93 and f<8: put(c,Image.new('RGBA',(2,2),(255,205,100,255)),x+vx*16*f,y+(vy*14-6)*f+1.4*f*f)
            else:
                # release from the top down, ragged by noise
                rel=((y-bb[1])/max(1,bb[3]-bb[1]))*.45+r*.22
                a=T-rel
                if a<=0:
                    col=(215,160,255) if kind=='rift' else (255,170,60)
                    edge=max(0,1+a/.14)
                    body=t if kind=='rift' else tint(t,(28,24,26),min(.7,T*1.3))
                    put(c,tint(body,col,edge*.9),x,y); continue
                life=1-a/.42
                if life<=0 or u<.25: continue
                if kind=='rift':
                    X=x+math.sin(a*14+u*6)*9*a*3+vx*14*a; Y=y-a*(70+u*70)
                    tt=tint(t,(170,90,250) if u<.85 else (235,225,255),min(1,a*5),min(1,life*1.4))
                else:
                    X=x+a*(60+u*60)+vx*12*a; Y=y-a*(40+vy*30+u*30)
                    tt=tint(t,(255,150,50) if a<.1 else (90,82,80),.85,min(1,life*1.4))
                if life<.5: tt=tt.crop((0,0,2,2))
                put(c,tt,X,Y)
        out.append(c)
    return out

def spawn(k,d):
    w=F[k,'idle',d,0].width; kind=SPAWN[k]; fy=floor(k,w); rnd=random.Random(hash((d,k))&0xffff)
    idle=[F[k,'idle',d,i] for i in range(4)]; src=idle[0]; ch,bb=chunks(src,rnd,4 if k in boss else 3)
    cx=(bb[0]+bb[2])/2; hw=(bb[2]-bb[0])/2; hh=bb[3]-bb[1]; out=[]
    for f in range(NS):
        c=Image.new('RGBA',(w,w)); dr=ImageDraw.Draw(c)
        if kind=='tear':
            col=(190,110,255)
            glow(c,cx,fy,hw*(.4+min(1,f/4)*.6),12,col,170 if f<11 else 60)
            if f<9:
                op=math.sin(min(1,(f+1)/9)*math.pi); H=hh*min(1,(f+2)/4)
                mid=fy-hh*.55
                pts=[(cx+math.sin(i*2.3+f)*3+op*13*(1-abs(i-4)/4),mid-H/2+H*i/8) for i in range(9)]+[(cx+math.sin(i*2.3+f)*3-op*13*(1-abs(i-4)/4),mid-H/2+H*i/8) for i in range(8,-1,-1)]
                dr.polygon(pts,fill=(34,10,58,235),outline=(215,165,255,255))
            if f>=3:
                if f<10:
                    for x,y,t,r in ch:
                        a=min(1,max(0,((f-3)/7-r*.35)/.65)); 
                        if a<=0: continue
                        e=1-(1-a)**3; ang=r*40; R=(1-e)*(40+r*50)
                        put(c,tint(t,(205,150,255),1-e),x+math.cos(ang)*R,y+math.sin(ang)*R*.6-(1-e)*20)
                else:
                    c.alpha_composite(tint(idle[(f-10)%4],(255,245,255),[.85,.45,.15,0][f-10]))
        elif kind=='rise':
            col=(63,208,224)
            glow(c,cx,fy,hw*(.5+min(1,f/3)*.6),13,col,190 if f<10 else max(0,190-(f-9)*45))
            u=min(1,max(0,(f-3)/7)); e=1-(1-u)**2
            if u>0:
                sink=int((1-e)*(hh+6)); im=idle[f%4] if f>=10 else src
                part=im.crop((0,0,w,max(1,fy+4-sink)))
                c.alpha_composite(tint(part,col,(1-e)*.6),(0,sink))
            if 2<=f<=10:
                rr=random.Random(7)
                for i in range(22):
                    ph=(f*.13+rr.random())%1; X=cx+rr.uniform(-hw,hw)*1.1; Y=fy-ph*(20+rr.random()*40)+rr.uniform(-4,6)
                    s=1+int((1-ph)*3); dr.rectangle((X,Y,X+s,Y+s),fill=rr.choice([(90,98,108,255),(64,72,84,255),(63,208,224,255)]))
        else:
            fall=6
            if f<fall:
                p=(f+1)/fall
                sh=Image.new('RGBA',c.size); ImageDraw.Draw(sh).ellipse((cx-hw*p,fy-11*p,cx+hw*p,fy+11*p),fill=(0,0,0,int(170*p))); c.alpha_composite(sh)
                glow(c,cx,fy,hw*1.15,14,(255,80,60),230 if f%2==0 else 110)
                if f>=2:
                    up=int((1-((f-2)/(fall-2))**2)*(fy+10))
                    if up<fy: c.alpha_composite(src.crop((0,up,w,w)),(0,0))
                    for i in (-1,0,1): dr.line((cx+i*hw*.6,fy-up-hh-30,cx+i*hw*.6,fy-up-hh-4),fill=(200,215,230,200))
            else:
                a=f-fall
                if a<6:
                    glow(c,cx,fy,hw*(1.1+a*.35),13+a*4,(230,220,200),max(0,220-a*40))
                im=src if a<5 else idle[(a-5)%4]
                sq=[.84,.9,1.05,1.02,1][a] if a<5 else 1
                body=im.crop((0,0,w,fy+6)).resize((w,int((fy+6)*sq)),Image.NEAREST)
                c.alpha_composite(tint(body,(255,255,255),.7) if a==0 else body,(0,fy+6-body.height))
                if a<6:
                    rr=random.Random(3)
                    for i in range(34):
                        side=rr.choice((-1,1)); X=cx+side*(hw*.6+a*(5+rr.random()*9)); Y=fy+rr.uniform(-9,8)-a*rr.random()*4
                        s=max(1,6-a-rr.randint(0,2)); dr.rectangle((X,Y,X+s,Y+s),fill=rr.choice([(141,153,163,255),(95,107,120,255),(63,74,88,255)]))
        out.append(c)
    return out

S={(k,n,d):(spawn if n=='spawn' else death)(k,d) for k in E for n in ('spawn','shatter') for d in range(8)}
os.makedirs('fxsheets',exist_ok=True)
for k in E:
    for n,N in (('spawn',NS),('shatter',ND)):
        w=S[k,n,0][0].width; sh=Image.new('RGBA',(w*N,w*8))
        for d in range(8):
            for i,im in enumerate(S[k,n,d]): sh.paste(im,(i*w,d*w))
        sh.save(f'fxsheets/{k}_{n}.png',optimize=True)
open('fxsheets/README.txt','w').write(f'Rows: 8 directions. spawn: {NS} frames, shatter: {ND} frames (frames 0-5 are hit and fall). About 80 ms per frame.\n')
shutil.make_archive('/home/claude/emberwild-fx-sheets','zip','fxsheets')

f=ImageFont.truetype(B,15); f2=ImageFont.truetype(B,11)
def scene(n,N,title,hold):
    frames=[]
    for t in range(N+hold):
        i=min(t,N-1)
        c=Image.new('RGBA',(720,520),'#101a2b'); dr=ImageDraw.Draw(c)
        dr.text((10,6),title,font=f,fill='#d9b36a')
        for j,k in enumerate(E):
            x=(j%4)*180; y=20+(j//4)*250
            dr.line((x+8,y+212,x+172,y+212),fill='#223250')
            im=S[k,n,1][i]
            if n=='spawn' and t>=N: im=F[k,'idle',1,(t-N)%4]
            w=im.width; fy=floor(k,w)
            cell=Image.new('RGBA',(180,250)); cell.alpha_composite(im.crop((w//2-90,fy-210,w//2+90,fy+40)))
            c.alpha_composite(cell,(x,y))
            dr.text((x+90,y+240),f'{k.upper()} · {(SPAWN if n=="spawn" else DEATH)[k]}',font=f2,fill='#8d99a3',anchor='mm')
        frames.append(c.convert('RGB').resize((1440,1040),Image.NEAREST))
    frames[0].save(f'/home/claude/emberwild-{n}.gif',save_all=True,append_images=frames[1:],duration=85,loop=0,optimize=True)
    return frames
a=scene('spawn',NS,'SPAWN',10); b=scene('shatter',ND,'DEATH + SHATTER',5)
for fr,ids,name in ((a,(3,6,9),'chk_s.png'),(b,(3,9,12),'chk_x.png')):
    o=Image.new('RGB',(720*3,520))
    for n,i in enumerate(ids): o.paste(fr[i].resize((720,520),Image.NEAREST),(n*720,0))
    o.save(name)
