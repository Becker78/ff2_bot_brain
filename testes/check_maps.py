"""Compare the SourcePawn route tests with independent reachability checks."""
from pathlib import Path
import struct,os,subprocess,sys,collections
def parse(path):
    b=path.read_bytes()
    at=0
    def get(fmt='I'):
        nonlocal at
        v=struct.unpack_from('<'+fmt,b,at)
        at+=struct.calcsize('<'+fmt)
        return v[0] if len(v)==1 else v
    sig,version,sub,_,_,places=get('4IBH')
    assert (sig,version,sub)==(0xfeedface,16,2)
    for i in range(places):
        size=get('H')
        at+=size
    at+=1
    sizes=get()
    edges={}
    restricted=set()
    for x in range(sizes):
        n=get()
        at+=36
        arcs=[]
        for _ in range(4):
            arcs.extend(get() for _ in range(get()))
        edges[n]=arcs
        size=get('B')
        at+=17*size
        for _ in range(get()):
            at+=10
            size=get('B')
            at+=5*size
        at+=2
        for _ in range(2):
            size=get()
            at+=4*size
        at+=24
        size=get()
        at+=5*size+4
        if get() & 0x8000: restricted.add(n)
    return edges,restricted
def reach(edges,red,src,dst):
    if src==dst: return False
    todo=[src]
    seen={src}
    for n in todo:
        for j in edges[n]:
            if j in seen or j in red:continue
            if j==dst:return True
            todo.append(j)
            seen.add(j)
    return False
def run(f):
    edges,red=parse(f)
    ids=list(edges)
    pairs=[(ids[k],ids[-1-k]) for k in range(0,len(ids)-1,7)]
    ans=''.join('1' if reach(edges,red,a,b) else '0' for a,b in pairs)
    results=''
    for offset in range(0,len(pairs),24):
        v=subprocess.check_output(['./spshell','nav.smx'],env={**os.environ,'NAV_TEST_FILE':str(f),'NAV_START':str(1+7*offset)}).decode().strip()
        results+=v.split('results=')[-1].split()[0]
        assert 'nodes='+str(len(edges))+'\n' in v and 'edges='+str(sum(map(len,edges.values())))+'\n' in v
    false_pos=sum(x=='1' and y=='0' for x,y in zip(results,ans))
    false_neg=sum(x=='0' and y=='1' for x,y in zip(results,ans))
    print(f.name, len(edges),sum(map(len,edges.values())),len(pairs),ans.count('1'),results.count('1'),false_pos,false_neg,'PASS' if results==ans else 'FAIL',flush=True)
    return results==ans
if __name__=='__main__':
    import concurrent.futures as cf
    files=sorted(Path(sys.argv[1]).glob('*.nav'))
    assert files
    print('map nodes edges pairs BFS A* false_positive false_negative status',flush=True)
    with cf.ThreadPoolExecutor(3) as pool:
        ok=list(pool.map(run,files))
        if not all(ok):sys.exit(1)
