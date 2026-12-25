"""World brushes plus seven mock flat floors around Crevice pads.
These planes stand in only for ground displacements absent in the brush tracer.
"""
from pathlib import Path
import sys
pads=[(384,0,-2043),(-352,0,-2043),(-2144,384,-2043),(1280,-448,-2011),(-3968,-1344,-2043),(-2368,-384,-2051),(-1356,2432,-1275)]
data=Path(sys.argv[1]).read_text()
for x,y,z in pads:
    data+=f'1 6\n-1 0 0 {224-x} 0\n1 0 0 {x+224} 0\n0 -1 0 {224-y} 0\n0 1 0 {y+224} 0\n0 0 -1 {20-z} 0\n0 0 1 {z+3} 0\n'
Path(sys.argv[2]).write_text(data)
