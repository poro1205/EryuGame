# Analyze the source alpha channels. Writes only crop/anchor metadata.
import numpy as np
from PIL import Image
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'game'/'art'
def breaks(a,count=4):
 n=len(a)
 return [0]+[min(range(int((k-.3)*n/count),int((k+.3)*n/count)),key=lambda p:a[p]+abs(p-k*n/count)*.045) for k in range(1,count)]+[n]
with (root/'anchors.txt').open('w') as data:
 for sheet in 'East South Southeast Northeast North Fall Kitsune Gilded Bloom Stride Rally'.split():
  a=np.asarray(Image.open(root/(sheet+'.png')))[:,:,3]>110
  h,w=a.shape
  nrows=5 if sheet=="Stride" else 4
  rows=breaks(a.sum(axis=1),nrows)
  for r in range(nrows):
   top,bottom=rows[r:r+2]
   cols=breaks(a[top:bottom].sum(axis=0))
   for j in range(4):
    l,right=cols[j:j+2]; mask=a[top:bottom,l:right]
    y,x=np.nonzero(mask)
    # Footline ignores tiny stray flecks. Centre by visual mass, not sword length.
    foot=top+int(np.percentile(y,99.75))
    mid=l+int(np.median(x))
    print(sheet,r*4+j,l,h-bottom,right-l,bottom-top,round((mid-l)/(right-l),5),round((bottom-foot)/(bottom-top),5),round((w+h)/(4+nrows),2),sep=',',file=data)
    if mask[:,0].sum()>10 or mask[0].sum()>10:print(sheet,r*4+j,mask[:,0].sum(),mask[0].sum())
