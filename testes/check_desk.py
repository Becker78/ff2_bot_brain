"""Inspect the administrator's uncompressed BSP. Never install on a TF2 server."""
import collections, hashlib, io, lzma, math, re, struct, sys, zipfile
from pathlib import Path

data = Path(sys.argv[1]).read_bytes()
assert data[:4] == b"VBSP"
def lump(i):
    offset,size,_,_=struct.unpack_from("<4I",data,8+i*16)
    raw=data[offset:offset+size]
    if raw[:4]==b'LZMA':
        size,packed=struct.unpack_from("<II",raw,4)
        raw=lzma.decompress(raw[12:17]+struct.pack('<Q',size)+raw[17:17+packed],format=lzma.FORMAT_ALONE)
    return raw
ents=[dict(re.findall(r'"([^"]*)"\s*"([^"]*)"',s)) for s in re.findall(r'{([^{}]+)}',lump(0).decode('latin1'))]
def rows(key):
    return [e for e in ents if e.get('classname')==key]
def xyz(e):
    return tuple(map(float,e['origin'].split()))
alias="maps/vsh_2fortdesk_v8.nav"
with zipfile.ZipFile(io.BytesIO(lump(40))) as z:
    nav=z.read(alias)
print("BSP sha256",hashlib.sha256(data).hexdigest())
print(alias,"sha256",hashlib.sha256(nav).hexdigest())
if len(sys.argv)>2:
    assert nav==Path(sys.argv[2]).read_bytes()
hurts=rows('trigger_hurt')
print("hurt volumes",len(hurts),"parented",sum(bool(e.get("parentname")) for e in hurts))
pit=next(e for e in hurts if e.get("damage")=="5000")
assert any(e["targetname"]==pit["filtername"] and e["TeamNum"]=="2" and e["Negated"]=="0" for e in rows("filter_activator_tfteam"))
bounds=struct.unpack_from("<6f",lump(14),int(pit['model'][1:])*48)
print("RED pit top",xyz(pit)[2]+bounds[5],"damage",pit["damage"])
assert xyz(pit)[2]+bounds[5]==-512
at=0
def get(fmt="I"):
    global at
    ret=struct.unpack_from("<"+fmt,nav,at)
    at+=struct.calcsize("<"+fmt)
    return ret[0] if len(ret)==1 else ret
sig,version,sub,_,_,places=get("4IBH")
assert (sig,version,sub)==(0xfeedface,16,2)
for _ in range(places):
    size=get("H")
    at+=size
at+=1
centers={}
edges={}
for _ in range(get()):
    n=get()
    _,x,y,z,X,Y,Z,u,v=get("I8f")
    centers[n]=(x,y,(z+Z+u+v)/4.,X,Y)
    edges[n]=[get() for direction in range(4) for k in range(get())]
    size=get("B")
    at+=17*size
    for i in range(get()):
        at+=10
        size=get("B")
        at+=5*size
    at+=2
    for i in range(2):
        size=get()
        at+=4*size
    at+=24
    size=get()
    at+=size*5+8
assert len(edges)==238 and sum(map(len,edges.values()))==945
def nearest(e):
    x,y,z=xyz(e)
    return min((math.hypot(max(a-x,x-d,0),max(b-y,y-f,0),z-c),n) for n,(a,b,c,d,f) in centers.items())
def reach(n):
    todo=[n]
    seen=set(todo)
    for k in todo:
        for t in edges[k]:
            if t not in seen:
                todo.append(t)
                seen.add(t)
    return seen
starts=[nearest(e)[1] for e in rows("info_player_teamspawn") if e.get("TeamNum")=="2"]
assert starts
print("RED spawns",len(starts),"distinct nearest areas",len(set(starts)))
for name,count in [("item_ammopack_small",20),("item_healthkit_small",10)]:
    points=[nearest(e) for e in rows(name)]
    maxdiff=max(d for d,n in points)
    assert len(points)==count and maxdiff<2
    covered=[sum(n in reach(s) for d,n in points) for s in set(starts)]
    print(name,"count",count,"max offset %.3f HU"%maxdiff,"reachable per RED spawn",min(covered),"to",max(covered))
    assert min(covered)>0
print("BSP geometry and graph only. No physical movement or match simulated.")
