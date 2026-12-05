#!/bin/bash
# usage: dump.sh in.tcl out.png
rm -f /tmp/fb.txt
timeout 14 tclsh $1 >/dev/null 2>&1
python3 - "$2" << 'PY'
import sys
try:
    lines=open('/tmp/fb.txt').read().split()
    W,H=int(lines[0]),int(lines[1])
    from PIL import Image
    im=Image.new('RGB',(W,H)); px=im.load()
    for i,v in enumerate(lines[2:]):
        v=int(v);px[i%W,H-1-i//W]=(v&255,(v>>8)&255,(v>>16)&255)
    im.save(sys.argv[1])
except Exception as e:
    print(e)
PY
