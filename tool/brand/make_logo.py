import math
def star(cx,cy,R,r,rot=-90):
    pts=[]
    for i in range(10):
        a=math.radians(rot+i*36); rr=R if i%2==0 else r
        pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
    return "M"+" L".join(pts)+" Z"
def diamonds(cx,cy,R,n,s):
    out=[]
    for i in range(n):
        a=2*math.pi*i/n
        x=cx+R*math.cos(a); y=cy+R*math.sin(a)
        deg=math.degrees(a)
        out.append(f'<rect x="{x-s/2:.1f}" y="{y-s/2:.1f}" width="{s}" height="{s}" transform="rotate({deg+45:.1f} {x:.1f} {y:.1f})"/>')
    return "\n".join(out)
def frond(cx,cy,length,angle,leaves=7):
    # a single palm frond: curved spine + leaflets
    a=math.radians(angle)
    ex,ey=cx+length*math.cos(a),cy+length*math.sin(a)
    mx,my=cx+length*.55*math.cos(a-0.12),cy+length*.55*math.sin(a-0.12)
    d=f'<path d="M{cx:.1f},{cy:.1f} Q{mx:.1f},{my:.1f} {ex:.1f},{ey:.1f}" fill="none" stroke-width="7" stroke-linecap="round"/>'
    return d
def mark(size=1024, bg=True, pad=0, band=True, k=1.0, scale=1.0):
    c=size/2
    s=size/1024*scale
    g=[]
    g.append(f'''<defs>
<radialGradient id="bg" cx="50%" cy="40%" r="75%"><stop offset="0" stop-color="#14503B"/><stop offset=".55" stop-color="#0A2C22"/><stop offset="1" stop-color="#03130E"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F3DC8F"/><stop offset=".45" stop-color="#D4B25A"/><stop offset="1" stop-color="#9C7A2E"/></linearGradient>
<radialGradient id="glow" cx="50%" cy="45%" r="50%"><stop offset="0" stop-color="#D4B25A" stop-opacity=".28"/><stop offset="1" stop-color="#D4B25A" stop-opacity="0"/></radialGradient>
<mask id="cres"><rect width="{size}" height="{size}" fill="#000"/><circle cx="{c}" cy="{c+30*s*k}" r="{205*s*k}" fill="#fff"/><circle cx="{c}" cy="{c-20*s*k}" r="{190*s*k}" fill="#000"/></mask>
</defs>''')
    if bg:
        g.append(f'<rect width="{size}" height="{size}" rx="{230*size/1024}" fill="url(#bg)"/>')
    g.append(f'<circle cx="{c}" cy="{c}" r="{360*s}" fill="url(#glow)"/>')
    # outer fine ring + diamond band (Chinguetti)
    g.append(f'<circle cx="{c}" cy="{c}" r="{392*s}" fill="none" stroke="url(#gold)" stroke-width="{6*s}"/>')
    if band: g.append(f'<g fill="url(#gold)" opacity=".85">{diamonds(c,c,362*s,36,13*s)}</g>')
    g.append(f'<circle cx="{c}" cy="{c}" r="{334*s}" fill="none" stroke="url(#gold)" stroke-opacity=".55" stroke-width="{2.5*s}"/>')
    # crescent (horns up)
    g.append(f'<rect width="{size}" height="{size}" fill="url(#gold)" mask="url(#cres)"/>')
    # two palm branches framing the crescent, like the seal's palm and millet
    import math as m
    parts=[]
    R=286*s
    for side in (-1,1):
        start, end = 100, 222   # degrees, measured from +x, y down; mirrored for right
        n=9
        pts=[]
        for i in range(n+1):
            t=start+(end-start)*i/n
            ang=m.radians(t if side<0 else 180-t)
            pts.append((c+R*m.cos(ang), c+R*m.sin(ang), ang))
        d="M"+" L".join(f"{x:.1f},{y:.1f}" for x,y,_ in pts)
        parts.append(f'<path d="{d}" fill="none" stroke="url(#gold)" stroke-width="{5*s}" stroke-linecap="round"/>')
        for i,(x,y,ang) in enumerate(pts[1:],1):
            kk=1-i/(n+2)
            L=58*s*(0.55+0.45*kk); W=17*s*(0.6+0.4*kk)
            # direction of travel along the arc (towards the top)
            tx=-m.sin(ang)*(-1 if side<0 else 1); ty=m.cos(ang)*(-1 if side<0 else 1)
            base=m.degrees(m.atan2(ty,tx))
            for off in (38,-38):
                rot=base+off*(1 if side<0 else -1)*(-1)
                ox=x+m.cos(m.radians(rot))*L*0.45; oy=y+m.sin(m.radians(rot))*L*0.45
                parts.append(f'<ellipse cx="{ox:.1f}" cy="{oy:.1f}" rx="{L/2:.1f}" ry="{W/2:.1f}" transform="rotate({rot:.1f} {ox:.1f} {oy:.1f})"/>')
    g.append('<g fill="url(#gold)">'+"".join(parts)+'</g>')
    # star
    g.append(f'<path d="{star(c,c-28*s*k,98*s*k,39*s*k)}" fill="url(#gold)"/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}">'+"\n".join(g)+'</svg>'
open('icon.svg','w').write(mark())
open('mark.svg','w').write(mark(bg=False))
open('launcher.svg','w').write(mark(band=False,k=1.12))
open('launcher_square.svg','w').write(mark(band=False,k=1.12).replace('rx="230.0"','rx="0"'))
open('foreground.svg','w').write(mark(bg=False,band=False,k=1.12,scale=.78))
