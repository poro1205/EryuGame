"""Read-only checks of source image coverage, mesh data and HUD font glyphs."""
from pathlib import Path
import csv, hashlib, struct
from fontTools.ttLib import TTFont
from PIL import Image
game = Path(__file__).resolve().parents[1] / 'game'
art = game / 'art'
groups={}
for row in csv.reader((art/'anchors.txt').open()):
    name, frame, x, y, w, h, px, py, height = row
    assert 0<=float(px)<=1 and 0<=float(py)<=1 and float(height)>0
    frames = groups.setdefault(name,[])
    assert int(frame)==len(frames)
    frames.append(tuple(map(int,(x,y,w,h))))
assert len(groups)==11 and sum(map(len,groups.values()))==180
for name,cols,rows,w,h in [('cut',4,4,160,240),('arc',6,4,320,480),
      ('sigil',4,4,384,384),('eruption',8,4,400,480),('impact',4,3,160,160),('ignite',4,4,96,160)]:
    assert Image.open(art/(name+'.png')).size==(cols*w,rows*h)
    groups[name]=[(i*w,j*h,w,h) for j in reversed(range(rows)) for i in range(cols)]
for name,frames in groups.items():
    seen=set()
    with Image.open(art/(name+'.png')) as image:
        for x,y,w,h in frames:
            assert 0<=x<x+w<=image.width and 0<=y<y+h<=image.height
            piece=image.crop((x,image.height-y-h,x+w,image.height-y))
            assert piece.getchannel('A').getextrema()[1]>0
            seen.add(hashlib.sha256(piece.tobytes()).digest())
        assert len(seen)==len(frames)
        print(name,len(seen),'distinct in-bounds nonempty cells')
for name in ['Icons','Meadow','Stone','Grove']:
    with Image.open(art/(name+'.png')) as image:image.verify()
print(sum(map(len,groups.values())),'cells in',len(groups),'animation sheets + 4 environment and HUD sheets')
with (art/'Hollow.bytes').open('rb') as bank:
    chunks,obstacles=struct.unpack('<II',bank.read(8))
    bank.read(12*obstacles)
    verts=tris=0
    for _ in range(chunks):
        name,n,indices=struct.unpack('<16sII',bank.read(24))
        bank.read(20*n)
        assert indices%3==0 and max(struct.unpack('<%dI'%indices,bank.read(4*indices)))<n
        verts+=n
        tris+=indices//3
    assert not bank.read(1)
    print(chunks,'surfaces,',verts,'vertices,',tris,'triangles,',obstacles,'obstacles')
chars={ord(c) for c in (game/'ui/Hud.gd').read_text() if c.isprintable()}
missing=chars-set(TTFont(game/'ui/WisteriaSC.otf').getBestCmap())
assert not missing, [chr(ch) for ch in missing]
print('HUD glyph coverage OK')
