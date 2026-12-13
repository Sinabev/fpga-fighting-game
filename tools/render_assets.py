"""Render documentation illustrations from the actual sprite ROMs (not HDL screenshots)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'media'
BG=(230,255,247)
INK='#15273b'; SUB='#486273'; RED='#d43738'; GRAY='#737d86'; LINE='#d1dae0'

def font(size,bold=False):
    try:return ImageFont.truetype('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf',size)
    except OSError:return ImageFont.load_default(size=size)

def rom(path,w,h):
    codes=[int(x,16) for x in (ROOT/path).read_text().split()]
    assert len(codes)==w*h,(path,w,h,len(codes))
    im=Image.new('RGBA',(w,h))
    im.putdata([(255*(x&1),255*((x>>1)&1),255*((x>>2)&1),0 if x==7 else 255) for x in codes])
    return im

def sprite(name,p):
    names={'Idle':('idle',97,160),'Startup':('attack_1',129,112),'Active':('attack_2',177,92),'Directional':('directional_attack',117,156),'Block':('block',97,112),'Hit reaction':('hit',97,144)}
    base,w,h=names[name]
    return rom(f'ss_images/ss_{base}_{p}.txt',w,h)

def paste(im,s,x,y):im.paste(s,(x,y),s)

def title(d,text,sub):
    d.text((34,22),text,font=font(30,True),fill=INK)
    d.text((34,65),sub,font=font(18),fill=SUB)

def sheet():
    im=Image.new('RGB',(1260,565),'#f8fbfc');d=ImageDraw.Draw(im)
    title(d,'Sprite ROM atlas','Original 3-bit assets  |  both fighters  |  transparent pixels shown on the arena background')
    states=['Idle','Startup','Active','Directional','Block','Hit reaction']
    for i,name in enumerate(states):
        x=24+i*205
        d.rounded_rectangle((x,108,x+195,519),radius=10,fill=BG,outline=LINE,width=2)
        d.text((x+10,118),name,font=font(17,True),fill=INK)
        for j,p in enumerate([1,2]):
            s=sprite(name,p); yy=302+180*j
            paste(im,s,x+(195-s.width)//2,yy-s.height)
            d.line((x+9,yy,x+186,yy),fill='#a8c9bc',width=1)
            d.text((x+10,yy+4),f'P{p} · {s.width}×{s.height}',font=font(15),fill=SUB)
    im.save(OUT/'sprite-atlas.png')

def geometry():
    im=Image.new('RGB',(1230,620),'#f8fbfc');d=ImageDraw.Draw(im)
    title(d,'Collision geometry: hit, miss and block','Normal active attack — 177×92 sprite, 50×30 attack rectangle; original ROM art')
    d.line((35,106,65,106),fill=RED,width=4);d.text((75,96),'Attack hitbox',font=font(17),fill=INK)
    d.line((270,106,300,106),fill=GRAY,width=4);d.text((310,96),'Defender hurtbox',font=font(17),fill=INK)
    cases=[('MISS',300,False,'No overlap','3 hearts · 3 shields'),('HIT',245,False,'Overlap; no guard','2 hearts · 3 shields'),('BLOCK',245,True,'Overlap; guard + shield','3 hearts · 2 shields')]
    for i,(label,p2,block,detail,outcome) in enumerate(cases):
        x0=22+i*404; y0=132
        d.rounded_rectangle((x0,y0,x0+390,580),radius=12,fill='white',outline=LINE,width=2)
        d.text((x0+16,y0+16),label,font=font(25,True),fill=RED if label=='HIT' else INK)
        d.text((x0+16,y0+51),detail,font=font(17),fill=SUB)
        # True coordinates of a 640 x 480 raster are cropped to [65:420, 300:480].
        arena=Image.new('RGB',(355,180),BG); a=ImageDraw.Draw(arena)
        p1=100; paste(arena,sprite('Active',1),p1-65,388-300);paste(arena,sprite('Idle',2),p2-65,320-300)
        a.rectangle((p2-65,20,p2-65+96,179),outline=GRAY,width=2)
        a.rectangle((227-65,150,276-65,179),outline=RED,width=2)
        if label!='MISS':
            x1=max(227,p2)-65;x2=min(277,p2+97)-65-1
            for yy in range(150,180,4):a.line((x1,yy,x2,yy),fill='#e69037',width=1)
        im.paste(arena,(x0+17,y0+93));d.rectangle((x0+17,y0+93,x0+372,y0+273),outline=LINE)
        d.text((x0+16,y0+292),'Defender after contact',font=font(17,True),fill=INK)
        hearts=2 if label=='HIT' else 3;shields=2 if label=='BLOCK' else 3
        for k,(n,q) in enumerate([('heart',hearts),('shield',shields)]):
            s=rom(f'hearts_and_shields/{n}_{q}.txt',{2:124,3:196}[q],44)
            # HUD icons from the ROM, scaled to fit the outcome panel.
            s=s.resize((int(s.width*.7),31),Image.Resampling.NEAREST);paste(im,s,x0+17,y0+320+k*37)
        d.text((x0+16,y0+399),outcome,font=font(17,True),fill=INK)
    d.text((30,592),'Illustration from ROM data and RTL geometry, not a simulator capture. Orange stripes mark the overlap.',font=font(16),fill=SUB)
    im.save(OUT/'collision-geometry.png')

def menu():
    im=Image.new('RGB',(640,480),BG)
    for path,w,h,x,y in [('menu_title',300,210,170,30),('P1_not_selected',100,100,170,280),('P2selected',100,100,370,280)]:paste(im,rom(f'menu_sprites/{path}.txt',w,h),x,y)
    im.save(OUT/'menu-rom-preview.png')

def timing():
    im=Image.new('RGB',(1150,400),'#f8fbfc');d=ImageDraw.Draw(im)
    title(d,'Attack finite-state timing','The 25 MHz clock drives the same state transitions in both game modes.')
    palette=['#587fa0','#ce4f46','#a0b0bd'];start=210;scale=2.0
    for y,name,ms,steps in [(133,'Normal',[83.333,33.333,266.667],[5,2,16]),(250,'Directional',[66.667,50.0,250.0],[4,3,15])]:
        d.text((35,y+9),name,font=font(20,True),fill=INK);x=start
        for i,(t,n) in enumerate(zip(ms,steps)):
            width=t*scale;d.rectangle((int(x),y,int(x+width)-2,y+52),fill=palette[i])
            d.text((x+6,y+7),f'{t:.1f} ms',font=font(16,True),fill='white' if i!=2 else INK)
            d.text((x+5,y+29),f'{n} steps',font=font(15),fill='white' if i!=2 else INK);x+=width
        d.text((start,y+63),'Startup',font=font(16),fill=SUB);d.text((start+ms[0]*scale,y+63),'Active',font=font(16),fill=SUB);d.text((start+sum(ms[:2])*scale,y+63),'Recovery',font=font(16),fill=SUB)
    d.text((34,365),'Only the active phase can register a hit. The attack latch permits one contact per attack.',font=font(16),fill=SUB)
    im.save(OUT/'attack-timing.png')

if __name__=='__main__':
    OUT.mkdir(exist_ok=True);sheet();geometry();menu();timing()
