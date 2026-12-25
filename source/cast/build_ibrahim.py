"""Launch the Blender export for Ibrahim. Omer still imports the shape helpers below."""
from math import sin, cos, tau, copysign
from pathlib import Path
from build_mannequin import (PALETTE, add, sub, unit, cross, scale, positions,
                             indices, rigid, vertex, oval)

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


if __name__ == "__main__":
    import os
    import shutil
    import subprocess

    source = Path(__file__).resolve().parent
    blender = os.getenv("BLENDER") or shutil.which("blender")
    if not blender and os.name == "nt":
        default = Path(os.environ["ProgramFiles"]) / "Blender Foundation/Blender 5.3/blender.exe"
        if default.is_file():
            blender = default
    if not blender:
        raise SystemExit("Set BLENDER to your Blender executable or add it to PATH.")
    subprocess.run([
        blender, "--background", "--factory-startup", "--disable-autoexec", source / "ibrahim.blend",
        "--python-exit-code", "1", "--python", source / "export_ibrahim.py",
    ], check=True, stdin=subprocess.DEVNULL)
