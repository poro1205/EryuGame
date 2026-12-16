# Analyze the source alpha channels. Writes only crop/anchor metadata.
import numpy as np
from PIL import Image
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'Assets'
def breaks(a):
 n=len(a)
 return [0]+[min(range(int((k-.3)*n/4),int((k+.3)*n/4)),key=lambda p:a[p]+abs(p-k*n/4)*.045) for k in [1,2,3]]+[n]
with (root/'Resources'/'Cells.csv').open('w') as data:
 for sheet in 'East South Southeast Northeast North Fall Kitsune Gilded Bloom'.split():
  a=np.asarray(Image.open(root/'Art'/(sheet+'.png')))[:,:,3]>110
  h,w=a.shape
  rows=breaks(a.sum(axis=1))
  for r in range(4):
   top,bottom=rows[r:r+2]
   cols=breaks(a[top:bottom].sum(axis=0))
   for j in range(4):
    l,right=cols[j:j+2]; mask=a[top:bottom,l:right]
    y,x=np.nonzero(mask)
    # Footline ignores tiny stray flecks. Centre by visual mass, not sword length.
    foot=top+int(np.percentile(y,99.75))
    mid=l+int(np.median(x))
    print(sheet,r*4+j,l,h-bottom,right-l,bottom-top,round((mid-l)/(right-l),5),round((bottom-foot)/(bottom-top),5),round((w+h)/8,2),sep=',',file=data)
    if mask[:,0].sum()>10 or mask[0].sum()>10:print(sheet,r*4+j,mask[:,0].sum(),mask[0].sum())
