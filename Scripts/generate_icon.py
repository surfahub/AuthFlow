#!/usr/bin/env python3
"""Original geometric mark: concentric jade and ivory keyhole rings."""
from pathlib import Path
import math, struct, zlib, json
n=1024; rows=[]
for y in range(n):
    row=bytearray([0])
    for x in range(n):
        d=math.hypot(x-512,y-512)
        rgb=(16,55,42)
        if d < 330: rgb=(43,113,87)
        if d < 286: rgb=(16,55,42)
        if math.hypot(x-512,y-445) < 100: rgb=(238,245,222)
        if abs(x-512)<45 and 450<y<650: rgb=(238,245,222)
        row.extend(rgb)
    rows.append(row)
def c(t,d):return struct.pack('!I',len(d))+t+d+struct.pack('!I',zlib.crc32(t+d)&0xffffffff)
png=b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('!2I5B',n,n,8,2,0,0,0))+c(b'IDAT',zlib.compress(b''.join(rows),9))+c(b'IEND',b'')
root=Path(__file__).resolve().parent.parent/'AuthFlow/Resources/Assets.xcassets'; app=root/'AppIcon.appiconset'
(app/'Icon.png').write_bytes(png)
(root/'Contents.json').write_text(json.dumps({'info':{'author':'xcode','version':1}},indent=2)+'\n')
(app/'Contents.json').write_text(json.dumps({'images':[{'filename':'Icon.png','idiom':'universal','platform':'ios','size':'1024x1024'}],'info':{'author':'xcode','version':1}},indent=2)+'\n')
