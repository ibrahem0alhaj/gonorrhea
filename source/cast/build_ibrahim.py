"""Ibrahim • sculpted, vertex-painted 20-joint character, metres, Y up, -Z forward.
Rebuild with Python 3: python source/cast/build_ibrahim.py
The router, glasses and sprung keyboard are animated props in the game.
"""
from math import sin, cos, pi, tau, sqrt, dist, copysign
from pathlib import Path
from build_mannequin import (PALETTE, add, sub, unit, cross, scale, positions,
                             indices, joint_pos, rigid, vertex, oval, export_glb)

INKS = {
    "face": "c78250", "warm": "ebaa6c", "nose": "dc8550", "ear": "a24c32",
    "lip": "aa5439", "skin": "c77b4e", "blush": "cb7149", "hair": "301e25",
    "lock": "41272b", "curl": "533336", "shine": "6d4540", "side": "432933",
    "beard": "342129", "shadow": "764339", "line": "241924", "brow": "29191c",
    "sclera": "f9e5cc", "iris": "573a2a", "pupil": "130f1b", "white": "fff8e7",
    "hood": "116965", "chest": "176662", "cuff": "0c444d", "hoodlit": "1d7370",
    "crease": "11565b", "stitch": "43b3a4", "cord": "c6e4cd", "tan": "ffb333",
    "zip": "4b5261", "strap": "292838", "bag": "393646", "trim": "555464",
    "pant": "423f50", "knee": "4a4552", "seam": "2e2a3e", "rib": "262638",
    "shoe": "f0e7d3", "sole": "b6b1ae", "lace": "fff5dd", "green": "269991",
    "team": "63d6c6", "pip": "6ffff0",
}
for name, code in INKS.items():
    rgb = tuple((v/255)**2.2 for v in bytes.fromhex(code))
    PALETTE[name] = (*rgb, .45 if name == "team" else 1.)


uv_map = {}


def ellipse(v, n):
    return copysign(abs(v)**n, v)


def skin(joint):
    return rigid(joint) if isinstance(joint, str) else joint


def surface(rows, colors, bindings, closed=True):
    # Outward normals from the longitudinal and circumferential tangents.
    n = len(rows[0])
    start = len(positions)
    for i, row in enumerate(rows):
        for j, pt in enumerate(row):
            lon = sub(rows[min(i+1,len(rows)-1)][j], rows[max(i-1,0)][j])
            lat = sub(row[(j+1)%n],row[(j-1)%n]) if closed else sub(row[min(j+1,n-1)],row[max(0,j-1)])
            normal = cross(lon, lat)
            if sum(k*k for k in normal) < 1e-19:
                normal = (0,1,0)
            color = colors(i,j) if callable(colors) else colors
            material = colors if isinstance(colors,str) else ""
            if material in ("lock","hair","side","curl"):
                uv_map[len(positions)] = (.012+.475*j/n if n>20 else (.29+.064*(.5+.5*cos(tau*j/n))),.518+.462*i/(len(rows)-1))
            vertex(pt, normal, color, skin(bindings[i]))
            if i and (closed or j<n-1):
                a = start+(i-1)*n+j
                b = start+(i-1)*n+(j+1)%n
                indices.extend((a,a+n,b,b,a+n,b+n))


def loft(profiles, joint, color, n=20, power=1.0, sculpt=None):
    # Rows are height, half width, half depth, centre Z and centre X.
    rows, bindings = [], []
    for i, data in enumerate(profiles):
        y,w,d,z,x = (*data,0,0)[:5]
        row = []
        for j in range(n):
            t = j*tau/n
            pt = (x+w*ellipse(cos(t),power),y,z+d*ellipse(sin(t),power))
            row.append(sculpt(pt,i,t) if sculpt else pt)
        rows.append(row)
        bindings.append(joint(y) if callable(joint) else joint)
    surface(rows, color, bindings)
    for top, sign in ((0,-1),(-1,1)):
        k=len(positions)
        for j,pt in enumerate(rows[top]):
            ink=color(top%len(rows),j) if callable(color) else color
            vertex(pt,(0,sign,0),ink,skin(bindings[top]))
        for j in range(1,n-1):
            indices.extend((k,k+j,k+j+1) if sign < 0 else (k,k+j+1,k+j))


def sweep(points, widths, joint, color, n=8, height=1., axis=(0,0,1)):
    if isinstance(widths,(int,float)):
        widths = [widths]*len(points)
    rows=[]
    for i,center in enumerate(points):
        direction=unit(sub(points[min(i+1,len(points)-1)],points[max(0,i-1)]))
        u=cross(direction,axis)
        if sum(a*a for a in u)<.00001:
            u=cross(direction,(0,1,0))
        u=unit(u)
        v=cross(u,direction)
        rows.append([add(center,scale(add(scale(u,cos(t*tau/n)),scale(v,height*sin(t*tau/n))),widths[i])) for t in range(n)])
    surface(rows,color,[joint]*len(rows))


def dot(pos, size, joint, color, n=12):
    oval(pos,size,joint,color,n)


def trim(pos, dims, joint, color):
    x,y,z=pos
    w,h,d=(a*.5 for a in dims)
    loft([(y+h*t,w*f,d*f,z,x) for t,f in [(-1,.8),(-.72,1.),(.72,1.),(1,.8)]],joint,color,12,.31)


def blend(a,b,t):
    return [(a,1-t),(b,t)]


def face():
    """Anatomical rings from chin to crown. Facial landmarks map to the painted albedo."""
    h = "Head"
    loft([(1.39,.077,.067),(1.544,.061,.065)],"Neck","skin")
    # y, radius x, front z, rear z, painted row, half-width on the face sheet
    section = [
        (1.423,.024,-.113,-.075,1180,74),(1.429,.048,-.123,-.053,1161,109),
        (1.44,.068,-.132,-.028,1122,153),(1.461,.088,-.137,.014,1069,206),
        (1.478,.108,-.136,.046,1019,250),(1.491,.117,-.135,.072,977,278),
        (1.501,.122,-.138,.09,946,294),(1.507,.125,-.136,.10,928,300),
        (1.515,.127,-.138,.108,907,304),(1.53,.131,-.133,.121,861,312),
        (1.539,.134,-.131,.129,837,316),(1.546,.136,-.132,.136,818,321),
        (1.553,.137,-.133,.14,800,323),(1.561,.139,-.133,.143,771,326),
        (1.57,.141,-.132,.145,742,330),(1.585,.142,-.129,.147,690,332),
        (1.594,.143,-.127,.149,658,333),(1.605,.143,-.127,.15,625,334),
        (1.612,.143,-.126,.151,603,334),(1.623,.143,-.126,.151,568,334),
        (1.635,.145,-.13,.152,531,336),(1.649,.146,-.13,.153,488,338),
        (1.663,.146,-.129,.155,441,344),(1.678,.147,-.128,.157,394,350),
        (1.693,.148,-.127,.156,352,352),(1.707,.147,-.123,.153,310,357),
        (1.72,.143,-.118,.15,271,357),(1.738,.136,-.107,.141,213,348),
        (1.759,.119,-.091,.125,154,310),(1.778,.086,-.065,.103,108,236),
        (1.799,.026,-.008,.055,69,65)]
    count=80
    rings, uv_rows=[], []
    for y,w,front,back,row,width in section:
        ring, coords = [], []
        for j in range(count):
            t = tau*j/count
            x=w*cos(t)
            z=(back+front)*.5+(back-front)*.5*ellipse(sin(t),.76)
            ax=abs(x)
            def bulge(cx,cy,rx,ry):
                return max(0,1-((ax-cx)/rx)**2-((y-cy)/ry)**2)**2
            if sin(t)<0:
                z-=.035*bulge(0,1.56,.031,.026)+.026*bulge(0,1.581,.024,.058)
                z-=.012*bulge(.019,1.552,.018,.015)
                z+=.006*bulge(.062,1.611,.052,.027)
                z-=.006*bulge(.059,1.606,.037,.014)
                z-=.008*bulge(.051,1.64,.061,.021)
                z-=.007*bulge(.079,1.573,.053,.026)
                z-=.006*bulge(.012,1.515,.056,.026)
                z-=.005*bulge(.0,1.472,.054,.031)
            ring.append((x,y,z))
            # Remain inside the painted silhouette through the temple turn.
            u=cos(t)
            f=u*(.835+.165*u*u)
            coords.append((1+(627-width*f)/1254,row/1254))
        rings.append(ring)
        uv_rows.append(coords)
    first=len(positions)
    surface(rings,"face",[h]*len(rings))
    for i,coords in enumerate(uv_rows):
        for j,uv in enumerate(coords):
            uv_map[first+i*count+j]=uv
    # Soft nape. The ears sit in front of the rear scalp and have their own helix.
    dot((0,1.605,.065),(.143,.149,.102),h,"hair",28)
    for s in [-1,1]:
        dot((s*.139,1.572,.005),(.035,.046,.026),h,"nose",18)
        dot((s*.149,1.578,-.009),(.022,.032,.012),h,"ear")
        sweep([(s*.135,1.552,-.024),(s*.148,1.568,-.025),(s*.142,1.594,-.021),
               (s*.161,1.591,-.022),(s*.155,1.565,-.021)],
              [.003,.008,.006,.004,.001],h,"face",9)
    # One controlled hairline. Each raised comb ridge flows over the crown
    # into the nape. Short overlapping strands are modelled along the sides.
    def hairline(p,i,t):
        x,y,z=p
        f=(1-sin(t))*.5
        edge=1.49+.195*f**1.6+.025*abs(cos(t))-.016*max(0.,1-abs(x)/.056)
        return x,edge+(y-1.49)*(1.-(edge-1.49)/.319),z
    loft([(1.49,.144,.143,.014),(1.53,.153,.154,.017),(1.61,.158,.159,.019),
          (1.67,.155,.153,.021),(1.73,.147,.143,.021),(1.785,.109,.119,.022),
          (1.809,.036,.044,.025)],h,"hair",40,.92,hairline)
    for j in range(-5,6):
        u=j/5
        x=u*.126
        base=1.686+.026*abs(u)-.02*u**4
        z=-.117+.071*u*u
        height=1.833-.069*u*u
        lock=[(x*.75-.004,base,z-.004),(x*.91,base+.017,z-.018),
              (x+.009,height-.078,z-.024),(x+.02,height-.05,z-.016),
              (x+.023,height-.02,-.061),(x+.023,height-.015,.006),
              (x+.014,height-.031,.079),(x*.9,height-.057,.112-.012*u*u),
              (x*.8,1.684,.153-.035*u*u),(x*.68,1.594,.153-.026*u*u)]
        sweep(lock,[.003,.014,.023,.025,.025,.026,.022,.018,.01,.002],h,
              ["hair","lock","curl","lock"][j%4],14,.76,(1,0,0))
    for s in (-1,1):
        sweep([(s*.134,1.537,-.038),(s*.139,1.59,-.041),(s*.132,1.67,-.053)],
              [.003,.014,.019],h,"side",12,1.3)
        for j in range(5):
            y=1.597+.028*j
            sweep([(s*.123,y,-.063),(s*.141,y+.02,-.068),(s*(.149+.001*j),y+.043,-.022),
                   (s*.145,y+.052,.054),(s*.121,y+.013,.105),(s*.091,1.556+.018*j,.118)],
                  [.003,.013,.017,.021,.018,.002],h,["hair","lock","side"][j%3],12,1.,(1,0,0))


def outfit():
    hip, mid, chest = "Hips","Spine","Chest"
    loft([(.795,.118,.089),(.841,.186,.124),(.922,.192,.131),(.99,.16,.11)],hip,"pant",24,.77)
    def bind(y):
        if y<.99:
            return hip
        if y<1.125:
            return blend(hip,mid,(y-.99)/.135)
        return blend(mid,chest,min(1.,(y-1.125)/.145))
    # Hoodie sculpt: soft folds, ribbing, folded hood, kangaroo pocket and piping.
    def creases(pt,i,t):
        x,y,z=pt
        f=.004*sin(5*t+i*.78)+.003*cos(9*t+i*.3)
        return x+cos(t)*f,y+.008*sin(t*2+i*.32),z+sin(t)*f
    loft([(.925,.187,.131),(.934,.204,.138),(.973,.206,.14),
          (.983,.201,.137),(.991,.221,.149),(1.015,.224,.156),
          (1.052,.213,.139),(1.076,.209,.146),(1.117,.194,.142),
          (1.193,.22,.139),(1.265,.252,.157),(1.337,.258,.146),
          (1.376,.234,.124),(1.406,.15,.095),(1.418,.095,.068)],
          bind,lambda i,j:"cuff" if i<=2 else ("crease" if i in (3,6) else "hood"),32,.84,creases)
    trim((0,1.055,-.143),(.266,.121,.044),mid,"chest")
    sweep([(-.125,1.011,-.153),(0,1.006,-.166),(.122,1.012,-.155)],.0035,mid,"hoodlit")
    dot((0,1.373,.11),(.198,.108,.112),chest,"crease",24)
    for s in [-1,1]:
        sweep([(s*.011,1.314,-.153),(s*.113,1.358,-.115),(s*.153,1.414,-.052),
               (s*.15,1.423,.033),(s*.113,1.405,.12),(s*.016,1.391,.153)],
               [.013,.048,.062,.067,.068,.05],chest,"hoodlit",12,.79,(0,1,0))
        sweep([(s*.005,1.324,-.169),(s*.124,1.379,-.135),
               (s*.133,1.418,-.07),(s*.1,1.442,.035)],
              [.006,.014,.012,.004],chest,"cuff",10,1.,(0,1,0))
        sweep([(s*.114,1.104,-.164),(s*.135,1.067,-.157),(s*.141,1.029,-.149)],
              [.006,.009,.004],mid,"cuff")
        dot((s*.056,1.325,-.164),(.012,.012,.009),chest,"strap")
        sweep([(s*.055,1.329,-.169),(s*.049,1.264,-.177),(s*.06,1.216+.014*s,-.169)],
              .0055,chest,"cord")
        trim((s*.06,1.21+.014*s,-.169),(.014,.026,.014),chest,"tan")
        sweep([(s*.19,1.09,.047),(s*.201,1.149,-.084),(s*.173,1.254,-.148),
               (s*.178,1.346,-.122),(s*.197,1.407,-.058),(s*.189,1.422,.021),
               (s*.152,1.385,.13),(s*.138,1.311,.165)],
              [.02,.028,.032,.032,.034,.036,.032,.028],chest,"strap",12,.42)
        trim((s*.173,1.262,-.159),(.063,.079,.024),chest,"trim")
        trim((s*.173,1.266,-.174),(.046,.047,.012),chest,"strap")
        trim((s*.173,1.275,-.18),(.04,.011,.009),chest,"team")
    for s,side in ((1,"R"),(-1,"L")):
        arm,lower,hand = ("UpperArm"+side,"Forearm"+side,"Hand"+side)
        def arm_bind(y):
            return blend(lower,arm,min(1,max(0,(y-1.08)/.095)))
        loft([(1.081,.072,.075,0,.349*s),(1.117,.088,.09,0,.34*s),
              (1.144,.084,.081,0,.328*s),(1.169,.096,.097,0,.321*s),
              (1.208,.107,.103,0,.306*s),(1.265,.098,.102,0,.286*s),
              (1.331,.11,.111,0,.252*s),(1.359,.10,.101,0,.242*s),
              (1.388,.079,.076,0,.226*s),(1.401,.04,.055,0,.219*s)],
              arm_bind,lambda i,j:"crease" if i in (0,2,4) else "hood",20)
        # Woven team stripe around sleeve and a thick rolled cuff.
        loft([(1.232,.107,.108,0,.3*s),(1.266,.104,.106,0,.285*s)],arm,"team")
        loft([(1.079,.076,.077,0,.352*s),(1.094,.091,.09,0,.347*s),
              (1.113,.094,.094,0,.343*s),(1.124,.083,.087,0,.337*s)],arm_bind,"cuff")
        loft([(.87,.042,.042,-.025,.402*s),(.904,.044,.044,-.024,.394*s),
              (1.013,.061,.059,-.01,.372*s),(1.066,.07,.067,-.005,.36*s),
              (1.131,.06,.057,0,.342*s)],lower,"skin",16)
        loft([(.887,.05,.049,-.024,.398*s),(.899,.051,.051,-.024,.398*s),
              (.93,.052,.052,-.021,.39*s),(.94,.049,.05,-.02,.39*s)],lower,"strap",16)
        trim((s*.392,.916,-.071),(.052,.034,.013),lower,"team")
        # Local axes match the board. Fingers rest on the keys or wrap the lip.
        def local(dx,dy,dz):
            return add(joint_pos[hand],(dx,dy,dz))
        if s>0:
            dot(local(-.019,.009,-.022),(.051,.028,.047),hand,"face",16)
            dot(local(.0,.0,.0),(.043,.036,.038),hand,"skin",14)
            for i in range(4):
                x=-.059+.021*i
                tip= -.1+.007*(i-1)**2
                sweep([local(x+.012,.015,-.031),local(x,.017,-.063),
                       local(x-.012,.008,tip),local(x-.014,-.018,tip-.009),local(x-.015,-.023,tip-.006)],
                      [.013,.012,.011,.009,.005],hand,"face",10)
                dot(local(x-.011,.012,tip),(.008,.005,.01),hand,"warm",8)
            sweep([local(-.024,0,.004),local(-.061,0,.001),local(-.083,-.013,-.024),
                   local(-.087,-.021,-.039)],[.018,.017,.014,.008],hand,"face",10)
        else:
            dot(local(0.,.008,-.026),(.053,.033,.066),hand,"face",16)
            for i in range(4):
                x=-.035+.023*i
                sweep([local(x,0.,-.051),local(x,.007,-.094),local(x,.024,-.113),
                       local(x,.061,-.119),local(x,.072,-.11)],
                      [.012,.013,.013,.011,.007],hand,"face",10)
            sweep([local(-.037,.006,-.018),local(-.057,.023,-.011),local(-.064,.06,-.008)],
                  [.023,.016,.008],hand,"warm",10)

        leg,shin,foot=("Thigh"+side,"Shin"+side,"Foot"+side)
        def leg_bind(y):
            return blend(shin,leg,min(1,max(0,(y-.408)/.117)))
        loft([(.118,.058,.066,.003,.12*s),(.18,.063,.064,0,.12*s),
              (.211,.064,.067,0,.12*s),(.23,.084,.079,.014,.124*s),
              (.252,.076,.079,.018,.125*s),(.33,.084,.087,.009,.12*s),
              (.404,.078,.072,-.005,.117*s),(.433,.083,.092,-.011,.115*s),
              (.467,.09,.089,-.012,.114*s),(.493,.084,.089,-.008,.114*s),
              (.552,.102,.107,-.002,.114*s),(.638,.103,.107,.004,.111*s),
              (.711,.118,.114,0,.108*s),(.82,.113,.119,.002,.103*s),
              (.881,.094,.093,.001,.102*s)],
              leg_bind,lambda i,j:"rib" if i<3 else ("knee" if i in (5,7,8,11) else "pant"),20,.89)
        trim((s*.212,.673,0),(.056,.19,.186),leg,"pant")
        trim((s*.232,.736,-.004),(.039,.072,.185),leg,"trim")
        trim((s*.239,.682,-.062),(.021,.104,.038),leg,"seam")
        trim((s*.251,.721,-.061),(.009,.014,.034),leg,"tan")
        sweep([(s*.177,.214,-.022),(s*.199,.315,-.026),(s*.184,.449,-.032)],
              .0045,shin,"seam")
        loft([(y,w,d,z,s*.12) for y,w,d,z in [
            (.005,.081,.144,-.058),(.02,.09,.154,-.061),(.05,.09,.155,-.06),
            (.064,.085,.154,-.059),(.093,.086,.142,-.056),(.114,.081,.113,-.034),
            (.152,.074,.088,-.005),(.175,.07,.073,.001)]],foot,
            lambda i,j:["rib","sole","shoe","green","shoe","shoe","green","rib"][i],22,.72)
        trim((s*.12,.097,.081),(.103,.056,.035),foot,"green")
        trim((s*.12,.092,.099),(.062,.017,.006),foot,"lace")
        for i in range(2):
            sweep([(s*.155,.24+i*.16,-.046),(s*.139,.273+i*.16,-.062),(s*.068,.306+i*.16,-.061)],
                  [.002,.008,.001],shin,"knee")
        sweep([(s*.173,.53,-.085),(s*.189,.585,-.067),(s*.192,.66,-.061),
               (s*.204,.758,-.058),(s*.195,.807,-.056)],.003,leg,"seam")
        trim((s*.242,.634,.022),(.005,.052,.075),leg,"bag")
        for i in range(3):
            trim((s*.247,.649-.012*i,.021),(.006,.004,.058),leg,"green")
        for i in [-1,1]:
            sweep([(s*.12+i*.079,.07,-.139),(s*.12+i*.083,.099,-.074),
                   (s*.12+i*.079,.138,-.034),(s*.12+i*.065,.145,.029)],
                  [.005,.013,.016,.007],foot,"green",8,1.,(1,0,0))
        for j in range(4):
            z=-.147+.023*j
            y=.122+.013*j
            sweep([(s*.12-.043,y-.004,z),(s*.12,y+.004,z-.004),(s*.12+.043,y-.004,z)],.006,foot,"lace",6)


if __name__ == "__main__":
    outfit()
    face()
    from build_mannequin import colors
    uvs=[]
    for index,(x,y,z) in enumerate(positions):
        ink=colors[index]
        uv=uv_map.get(index,(0.,0.))
        if ink in [PALETTE[k] for k in ("hood","hoodlit","crease","chest","cuff")]:
            u=.5+.483*sin(x*6.28)
            uv=(.01+.48*max(0,min(1,u)),.012+.476*max(0,min(1,(1.462-y)/.546)))
        if ink in [PALETTE[k] for k in ("pant","knee","seam","bag","trim")]:
            uv=(.51+.48*min(1.,abs(x)/.246),.01+.48*max(0.,min(1.,(.978-y)/.805)))
        uvs.append(uv)
    export_glb(Path(__file__).resolve().parents[2]/"game/cast/ibrahim.glb", "Ibrahim", uvs)
