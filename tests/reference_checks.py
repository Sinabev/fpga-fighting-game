"""Independent checks of the intended geometry, damage rules, LFSR and VGA counts.
These are mathematical/software checks, not RTL execution.
"""
from pathlib import Path
from random import Random
import json
ROOT=Path(__file__).resolve().parents[1]

def overlap(a,b):
    x,y,w,h=a; X,Y,W,H=b
    return x<X+W and X<x+w and y<Y+H and Y<y+h

def pixels(a):
    x,y,w,h=a
    return {(i,j) for i in range(x,x+w) for j in range(y,y+h)}

def hitbox(player,x,active):
    w,h,hw,hh=(177,92,50,30) if active=='normal' else (117,156,96,102)
    return (x+w-hw if player==1 else x,480-hh,hw,hh)

def damage(hearts,shields,contact,blocking,used):
    if not contact or used:return hearts,shields,used
    return (hearts,shields-1,True) if blocking and shields else (max(0,hearts-1),shields,True)

def main():
    rng=Random(2025); count=0
    # Pixel-set intersection is independent of the inequality implementation.
    for player in [1,2]:
        for kind in ['normal','directional']:
            for i in range(250):
                x=rng.randint(0,400); target=(max(0,x+rng.randint(-130,190)),rng.randint(300,470),rng.randint(1,100),rng.randint(1,160))
                box=hitbox(player,x,kind)
                assert overlap(box,target)==bool(pixels(box)&pixels(target));count+=1
    assert not overlap(hitbox(1,100,'normal'),(277,320,97,160))
    assert overlap(hitbox(1,100,'normal'),(276,320,97,160))
    assert overlap(hitbox(2,160,'normal'),(100,320,97,160))
    n=0
    for hearts in range(1,4):
        for shields in range(4):
            for contact in [False,True]:
                for block in [False,True]:
                    for used in [False,True]:
                        h,s,u=damage(hearts,shields,contact,block,used)
                        assert 0<=h<=hearts and 0<=s<=shields
                        assert (hearts-h)+(shields-s)==int(contact and not used)
                        assert damage(h,s,contact,block,u)==(h,s,u)
                        n+=1
    # Complete nonzero period of the specified primitive LFSR.
    x=0xACE1;seen=set();action_counts=[0]*8
    for _ in range(65535):
        assert x and x not in seen;seen.add(x);action_counts[x&7]+=1
        feedback=((x>>15)^(x>>13)^(x>>12)^(x>>10))&1;x=((x<<1)&65535)|feedback
    assert x==0xACE1 and len(seen)==65535 and action_counts==[8191]+[8192]*7
    # Direct counts over one raster; 25 MHz / (800*525) = 59.5238 Hz.
    hsync=vsync=active=0
    for v in range(525):
        for h in range(800):
            hsync+=656<=h<752;vsync+=490<=v<492;active+=h<640 and v<480
    assert (hsync,vsync,active)==(50400,1600,307200)
    print(f'PASS: {count} rectangle/pixel-set comparisons, 3 edge cases, {n} damage-rule cases, 65,535 LFSR states and 420,000 raster positions.')
    print('Independent reference checks only; run tests/run_hdl.py for RTL simulation.')

if __name__=='__main__':main()
