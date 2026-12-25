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

def bounds(e):
 if not e.get('model','').startswith('*'):return e.get('origin')
 return tuple(round(a+xyz(e)[k%3]) for k,a in enumerate(struct.unpack_from('<6f',lump(14),48*int(e['model'][1:]))))
# Do not use a dictionary to count outputs. OnTrigger occurs several
# times on the same entity and ordinary dictionary parsing keeps only one.
raw=lump(0).decode('latin1')
if any(e.get('targetname')=='house_door' for e in ents):
    spawn=[xyz(e) for e in rows('info_player_teamspawn') if e.get('TeamNum')=='2']
    assert len(spawn)==11 and all(x<0 for x,y,z in spawn)
    door=next(e for e in rows('func_breakable') if e.get('targetname')=='house_door')
    assert bounds(door)==(-17,448,64,-16,512,160) and door['health']=='0'
    assert 'house_door,Break,,0,-1' in raw and 'house_door,Break,,13,-1' in raw
    shell=next(e for e in rows('func_breakable') if bounds(e)==(2368,736,64,2560,1056,192))
    assert shell['health']=='100'
    print('Minegay checked. RED spawns',len(spawn),'door HU',64,'BLU shell HP',shell['health'])
elif any(e.get('targetname')=='launcher_push-01' for e in ents):
    pushes=[e for e in rows('trigger_push') if e.get('targetname','').startswith('launcher_push-')]
    assert len(pushes)==7
    actual=[]
    for e in pushes:
        a,b,c,d,f,g=bounds(e)
        assert e['StartDisabled']=='1' and float(e['speed'])>=11000
        plates=[p for p in rows('trigger_multiple') if bounds(p)==(a,b,c+6,d,f,c+8)]
        assert len(plates)==1
        part=next(block for block in re.findall(r'{([^{}]+)}',raw)
                  if '"hammerid" "'+plates[0]['hammerid']+'"' in block)
        for output in (',Enable,,0.1,-1',',Disable,,0.5,-1'):
            assert e['targetname']+output in part
        actual.append(((a+d)//2,(b+f)//2,c+5))
    assert set(actual)=={(384,0,-2043),(-352,0,-2043),(-2144,384,-2043),
                         (1280,-448,-2011),(-3968,-1344,-2043),(-2368,-384,-2051),(-1356,2432,-1275)}
    print('Crevice checked. Paired pressure triggers and disabled launchers',len(actual))
else:
    sys.exit('Expected Minegay or Crevice from the offline test package')
