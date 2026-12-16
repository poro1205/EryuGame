"""Read-only project input checks. Requires Python 3 + Pillow. Does not import Unity."""
import csv, json, re
from collections import defaultdict
from hashlib import sha256
from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[1]
assets = root / 'Assets'
art = assets / 'Art'
sheets = defaultdict(list)
with (assets/'Resources/Cells.csv').open() as data:
    for name,number,left,bottom,w,h,x,y,unit in csv.reader(data):
        assert int(number)==len(sheets[name])
        assert 0<=float(x)<=1 and 0<=float(y)<=1 and float(unit)>0
        sheets[name].append(tuple(map(int,(left,bottom,w,h))))
assert set(sheets)==set('East South North Southeast Northeast Fall Kitsune Gilded Bloom'.split())
for name,cells in sheets.items():
    assert len(cells)==16
configs={'arc':(6,4,320,480),'cut':(4,4,160,240),'impact':(4,3,160,160),
         'ignite':(4,4,96,160),'eruption':(8,4,400,480),'sigil':(4,4,384,384)}
for name,(cols,rows,w,h) in configs.items():
    assert Image.open(art/(name+'.png')).size==(w*cols,h*rows)
    for r in reversed(range(rows)):
        for c in range(cols):
            sheets[name].append((w*c,h*r,w,h))
count=0
for name,cells in sheets.items():
    with Image.open(art/(name+'.png')) as pic:
        assert pic.mode=='RGBA' and max(pic.size)<=4096
        hashes=set()
        for left,bottom,w,h in cells:
            assert w>0 and h>0 and left>=0 and bottom>=0 and left+w<=pic.width and bottom+h<=pic.height
            data=pic.crop((left,pic.height-bottom-h,left+w,pic.height-bottom))
            assert data.getchannel('A').getextrema()[1]>0
            hashes.add(sha256(data.tobytes()).digest())
        assert len(hashes)==len(cells),name
        count+=len(cells)
        print(f"{name:12} {pic.width:4} x {pic.height:4}    {len(hashes):2} distinct, nonempty, in-bounds cells")
for name in ['Meadow','Stone','Grove','Icons']:
    with Image.open(art/(name+'.png')) as pic:
        assert max(pic.size)<=4096
        pic.verify()
assert len(list(art.glob('*.png')))==19
print(f'{count} cells verified. 19 PNG files.')
guids={}
for path in sorted(assets.rglob('*')):
    if path.suffix=='.meta' or path.name.startswith('.'):continue
    meta=Path(str(path)+'.meta').read_text()
    guid=re.search('^guid: ([a-f0-9]{32})$',meta,re.M)[1]
    assert guid not in guids.values()
    guids[path.name if path.name in ('GardenDemo.cs','Shrine.unity') else str(path)]=guid
assert guids['GardenDemo.cs'] in (assets/'Shrine.unity').read_text()
assert guids['Shrine.unity'] in (root/'ProjectSettings/EditorBuildSettings.asset').read_text()
manifest=json.loads((root/'Packages/manifest.json').read_text())['dependencies']
assert manifest['com.unity.render-pipelines.universal']==manifest['com.unity.shadergraph']=='17.0.4'
graph=(assets/'Shaders/Gilt.shadergraph').read_text()
nodes=[json.loads(block) for block in graph.strip().split('\n\n')]
ids={node['m_ObjectId'] for node in nodes}
assert len(ids)==len(nodes)
assert all(ref in ids for ref in re.findall('"m_Id": "([a-f0-9]+)"',graph))
print('Unique asset GUIDs, scene and boot script references, manifest pins and graph object links checked.')
print('Static checks only. Unity import, shader compilation and rendering still require the Editor.')
