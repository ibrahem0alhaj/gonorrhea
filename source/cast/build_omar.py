"""Omer. A stitched, skinned heavy body on the game's shared 20-joint rig.

Run python -B source/cast/build_omar.py. The pose modifier offsets the shoulders
and thighs to seat them on this wider torso while preserving the shared bind pose.
"""
from math import pi, tau, sin, cos, sqrt
from pathlib import Path
from random import Random
from build_mannequin import PALETTE, colors, positions, joint_pos, add, export_glb
from build_ibrahim import loft, dot, trim, sweep, surface, uv_map, ellipse, blend

for name, hexcode in {
    "puff": "f87515", "tangerine": "ff9021", "welt": "9e351c", "collar": "e05110",
    "band": "421f2b", "tape": "332334", "edge": "884049", "shine": "ffdb83",
    "knit": "292539", "sweats": "353248", "skin": "df864b", "ear": "ab4c2e",
    "hand": "ea9257", "fade": "431e22", "hair": "321922", "curl": "582420",
    "lock": "3e1d22", "rubber": "312239", "sole": "ddc3aa", "leather": "d7c5ad",
    "clay": "ce4524", "cream": "ffebbd", "canvas": "a9222d", "gold": "ffae20",
}.items():
    PALETTE[name] = tuple((v/255.)**2.2 for v in bytes.fromhex(hexcode)) + (1.,)


def head():
    h = "Head"
    loft([(1.33,.145,.12),(1.48,.158,.132),(1.566,.138,.12)], "Neck", "skin")
    # Pixel landmarks on the front sheet projected onto the cheek and jaw rings.
    rows = [
        (1.377,.062,-.118,.058,1332,106),(1.393,.115,-.154,.08,1287,222),
        (1.419,.164,-.179,.112,1199,333),(1.45,.185,-.187,.146,1090,403),
        (1.481,.198,-.193,.17,988,430),(1.503,.202,-.197,.174,920,434),
        (1.528,.201,-.196,.176,840,434),(1.545,.197,-.198,.178,785,434),
        (1.559,.191,-.195,.179,741,420),(1.567,.189,-.19,.177,715,413),
        (1.577,.186,-.187,.177,684,404),(1.586,.182,-.182,.176,656,401),
        (1.6,.178,-.18,.174,612,401),(1.61,.176,-.18,.174,580,397),
        (1.628,.174,-.18,.173,523,394),(1.649,.174,-.178,.169,457,398),
        (1.675,.17,-.169,.164,373,392),(1.699,.16,-.153,.159,299,381),
        (1.727,.145,-.135,.142,212,348),(1.759,.098,-.084,.101,111,252),
        (1.78,.026,-.036,.035,64,48)]
    count=72
    start=len(positions)
    rings=[]
    for i,(y,w,a,b,v,span) in enumerate(rows):
        circle=[]
        for j in range(count):
            t=tau*j/count
            f=cos(t)
            x=w*f
            z=(b+a)/2+(b-a)/2*ellipse(sin(t),.8)
            if sin(t)<0:
                def bump(cx,cy,rx,ry):
                    return max(0,1-((abs(x)-cx)/rx)**2-((y-cy)/ry)**2)**2
                z-=.048*bump(0,1.573,.049,.032)+.025*bump(0,1.594,.026,.059)
                z-=.013*bump(.034,1.567,.024,.012)
                z-=.018*bump(.109,1.541,.073,.069)
                z+=.008*bump(.064,1.603,.052,.024)
                z-=.012*bump(.071,1.626,.065,.021)
                z-=.009*bump(0,1.456,.071,.033)
                z+=.009*bump(.015,1.421,.13,.022)
            circle.append((x,y,z))
            # Mirror the unprinted back onto warm skin, avoiding stray reflected features.
            if sin(t)<.001:
                uv_map[start+i*count+j]=(1+(574.5-span*f*(.93+.07*f*f))/1149,v/1368)
            else:
                uv_map[start+i*count+j]=(1.015,.105)
        rings.append(circle)
    surface(rings,"skin",[h]*len(rows))
    for s in [-1,1]:
        dot((.182*s,1.549,-.053),(.035,.054,.025),h,"skin",14)
        dot((.19*s,1.55,-.07),(.023,.036,.011),h,"ear")
        sweep([(.184*s,1.524,-.08),(.196*s,1.556,-.084),(.19*s,1.576,-.081),
               (.177*s,1.568,-.08)],[.005,.008,.007,.003],h,"hand")
    # A broad nape and irregular rings of individually swept curls.
    dot((0,1.62,.088),(.183,.178,.123),h,"hair",28)
    dot((0,1.714,-.004),(.192,.112,.196),h,"lock",24)
    rng=Random(730)
    for layer,(r,y,count) in enumerate([(.166,1.685,20),(.154,1.732,17),(.102,1.775,12),(.039,1.808,5)]):
        for k in range(count):
            t=k*tau/count+.17*layer
            x,z=r*cos(t),r*sin(t)
            yy=y+rng.uniform(-.019,.019)-(.092 if layer==0 else .024 if layer==1 else 0)*max(0,1+sin(t))*.59
            size=rng.uniform(.043,.059)
            if layer==0 and sin(t)<-.5: yy=max(yy,1.68)
            curl=["hair","lock","curl","lock"][k%4]
            dot((x,yy,z),(size,size*1.03,size),h,curl,15)
            path=[]
            for j in range(13):
                a=.43*j
                radial=size*(.905-.037*j)
                u=cos(a)*radial
                w=sin(a)*radial
                path.append((x+u*sin(t)+size*.737*cos(t), yy+w,z-u*cos(t)+size*.737*sin(t)))
            sweep(path,[.003,.006,.008,.009,.01,.012,.012,.011,.01,.009,.007,.005,.002],h,"curl" if k%3 else "lock",8)


def body():
    def bind(y):
        if y<.95: return "Hips"
        if y<1.1: return blend("Hips","Spine",(y-.95)/.15)
        return blend("Spine","Chest",min(1,(y-1.1)/.165))
    loft([(.705,.19,.15),(.761,.292,.245),(.865,.301,.235),(.983,.274,.219)],"Hips","knit",28)
    loft([(.776,.281,.238,-.015),(.801,.303,.247,-.016),(.844,.315,.26,-.026)],"Hips","band",36)
    # Each quilted baffle joins the next one at a recessed welt.
    rings=[(.798,.296,.26,-.032),(.839,.351,.297,-.048),(.91,.407,.333,-.066),
           (.932,.394,.329,-.067),(.95,.414,.351,-.072),(1.019,.433,.368,-.078),
           (1.05,.425,.361,-.075),(1.072,.417,.352,-.074),(1.105,.435,.366,-.067),
           (1.146,.429,.361,-.059),(1.194,.402,.336,-.046),(1.21,.388,.324,-.043),
           (1.232,.399,.329,-.04),(1.287,.383,.306,-.028),(1.33,.354,.268,-.017),
           (1.352,.343,.253,-.012),(1.384,.336,.237,-.009),(1.408,.299,.215,-.008),
           (1.425,.232,.17,-.01),(1.433,.15,.143,0)]
    def ripple(p,i,t):
        x,y,z=p
        dr=.004*sin(t*13.+i*.86)+.003*sin(5*t-i*.23)
        return x+dr*cos(t),y+.013*cos(2*t)+.003*sin(8*t),z+dr*sin(t)
    loft(rings,bind,lambda i,j:"welt" if i in (0,3,7,11,15) else "puff",48,.94,ripple)
    # Same per-row skin weights as the belly for a continuous central zipper.
    for side in [-1,1]:
        chain=[]
        for i,(y,w,d,z) in enumerate(rings[:18]):
            chain.append([(side*.012+dx,y-.013,z-d-.009+.004*sin(k*pi/4))
                          for k,dx in enumerate([.012*cos(j*pi/4) for j in range(8)])])
        surface(chain,"band",[bind(v[0]) for v in rings[:18]])
    for y,w,d,z in rings[1:17]:
        trim((0,y-.01,z-d-.013),(.016,.016,.012),bind(y),"sole")
    trim((0,1.318,-.31),(.039,.059,.021),"Chest","gold")
    trim((0,1.319,-.323),(.018,.027,.01),"Chest","band")
    dot((0,1.387,.126),(.28,.134,.174),"Chest","collar",24)
    for s in (-1,1):
        sweep([(.012*s,1.328,-.297),(.161*s,1.39,-.208),(.219*s,1.439,-.113),
               (.209*s,1.45,.015),(.17*s,1.438,.119),(.012*s,1.421,.21)],
              [.021,.055,.069,.078,.093,.079],"Chest","tangerine",14,1.,(0,1,0))
        sweep([(.011*s,1.349,-.288),(.128*s,1.402,-.218),(.192*s,1.463,-.114),(.177*s,1.481,.046)],
              [.009,.015,.016,.009],"Chest","welt",10,1.,(0,1,0))
        sweep([(.35*s,1.088,-.168),(.309*s,1.187,-.265),(.262*s,1.27,-.271),
               (.244*s,1.35,-.212),(.269*s,1.427,-.113),(.272*s,1.444,.019),
               (.242*s,1.425,.149),(.215*s,1.314,.257)],[.02,.037,.043,.043,.047,.051,.046,.04],
              "Chest","tape",12,.57)
        trim((.264*s,1.265,-.286),(.088,.089,.032),"Chest","edge")
        trim((.264*s,1.269,-.302),(.065,.055,.019),"Chest","band")
        trim((.264*s,1.279,-.316),(.061,.015,.01),"Chest","team")
    # Rounded fabric delivery bag. Rigid details and lid are added on the back socket.
    loft([(.94,.208,.088,.324),(.963,.243,.124,.324),(1.04,.254,.127,.326),
          (1.329,.255,.126,.326),(1.373,.235,.108,.326)],"Chest","canvas",32,.41)


def limbs():
    for s,side in [(1,"R"),(-1,"L")]:
        arm,low,hand,leg,calf,foot=[k+side for k in ("UpperArm","Forearm","Hand","Thigh","Shin","Foot")]
        def elbow(y): return blend(low,arm,min(1,max(0,(y-1.058)/.088)))
        loft([(1.039,.074,.081,0,.367*s),(1.083,.094,.096,0,.353*s),(1.125,.094,.093,0,.341*s),
              (1.141,.09,.09,0,.332*s),(1.175,.116,.113,0,.319*s),(1.214,.119,.12,0,.305*s),
              (1.236,.108,.11,0,.298*s),(1.269,.129,.134,0,.282*s),(1.343,.14,.137,0,.244*s),
              (1.393,.132,.121,0,.229*s),(1.429,.087,.081,0,.218*s),(1.451,.042,.038,0,.21*s)],
             elbow,lambda i,j:"welt" if i in (0,3,6) else "puff",24)
        loft([(1.228,.118,.123,0,.304*s),(1.262,.132,.14,0,.289*s)],arm,"team",20)
        loft([(.897,.072,.075,-.023,.396*s),(.936,.088,.09,-.021,.389*s),
              (.977,.092,.098,-.015,.38*s),(1.002,.089,.086,-.013,.374*s),
              (1.047,.105,.113,-.007,.361*s),(1.096,.104,.103,0,.351*s),
              (1.122,.084,.089,0,.342*s)],low,lambda i,j:"welt" if i==3 else "tangerine")
        loft([(.862,.064,.069,-.023,.401*s),(.874,.079,.079,-.023,.4*s),
              (.911,.081,.086,-.023,.393*s),(.924,.078,.079,-.023,.394*s)],low,"tape")
        loft([(.884,.081,.082,-.023,.399*s),(.895,.083,.085,-.023,.398*s)],low,"cream")
        def wrist(x,y,z): return add(joint_pos[hand],(x*s,y,z))
        dot(wrist(0,-.045,-.024),(.065,.067,.066),hand,"hand")
        for k in range(4):
            y=-.086+k*.023
            sweep([wrist(.024,y,-.047),wrist(.018,y,-.08),wrist(-.017,y,-.1),wrist(-.039,y,-.085)],
                  [.016,.017,.015,.01],hand,"hand",10)
        sweep([wrist(-.035,-.012,-.025),wrist(-.059,-.028,-.052),wrist(-.047,-.039,-.08)],
              [.03,.025,.019],hand,"skin")
        def knee(y): return blend(calf,leg,min(1,max(0,(y-.415)/.099)))
        def stripe(i,j): return "cream" if j in ((0,2,30) if s>0 else (16,18,14)) else "sweats"
        loft([(.142,.061,.066,.001,.119*s),(.184,.08,.081,.001,.117*s),
              (.218,.096,.096,0,.116*s),(.255,.087,.089,0,.116*s),(.324,.114,.127,0,.117*s),
              (.394,.121,.12,-.007,.116*s),(.462,.118,.129,-.019,.115*s),(.508,.127,.131,-.014,.116*s),
              (.58,.143,.159,-.007,.113*s),(.71,.161,.18,0,.109*s),(.814,.152,.158,0,.105*s),
              (.867,.125,.15,0,.105*s)],knee,stripe,32)
        x=s*.12
        loft([(.012,.107,.18,-.049,x),(.028,.118,.203,-.052,x),(.064,.118,.203,-.052,x),
              (.08,.109,.198,-.054,x)],foot,lambda i,j:"rubber" if i==0 else "sole",24,.62)
        loft([(.069,.112,.199,-.055,x),(.089,.113,.198,-.054,x),(.123,.109,.179,-.044,x),
              (.149,.1,.122,-.012,x),(.201,.087,.09,.005,x)],foot,"leather",22,.74)
        trim((x,.131,-.127),(.102,.047,.136),foot,"clay")
        for j in range(4):
            y,z=.144+j*.009,-.167+j*.024
            sweep([(x-.058,y-.009,z),(x,y,z-.008),(x+.058,y-.009,z)],.007,foot,"cream",6)
        trim((x,.101,.133),(.119,.039,.02),foot,"clay")
        for k in range(3):
            trim((x+.11*s,.098,-.096+.035*k),(.012,.041,.014),foot,"band")


if __name__ == "__main__":
    body()
    head()
    limbs()
    coords=[]
    for i,(x,y,z) in enumerate(positions):
        uv=uv_map.get(i,(0.,0.))
        c=colors[i]
        if c in [PALETTE[a] for a in ("puff","tangerine","welt","collar")]:
            uv=(.25+.22*x/.57,.012+.472*max(0,min(1,(1.49-y)/.73)))
        if c in [PALETTE[a] for a in ("knit","sweats")]:
            uv=(.52+.45*min(1,abs(x)/.36),.02+.45*min(1,(.99-y)/.91))
        if c==PALETTE["canvas"]:
            uv=(.75+x*.91,.52+.45*(1.374-y)/.435)
        if c in [PALETTE[a] for a in ("lock","hair","curl")] and uv==(0.,0.):
            uv=(.25+x*.87,.52+.45*max(0,min(1,(1.88-y)/.37)))
        coords.append(uv)
    export_glb(Path(__file__).resolve().parents[2]/"game/cast/omar.glb","Omer",coords)
