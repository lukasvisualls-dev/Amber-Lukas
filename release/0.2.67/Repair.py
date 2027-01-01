from pathlib import Path as P
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import hashlib
def sha(x):return hashlib.sha256(x).hexdigest()
def packed(path,files,method=0):
 with ZipFile(path,'w') as z:
  for name,data in sorted(files.items()):
   info=ZipInfo(name,(2027,1,1,12,0,0));info.create_system=0;info.external_attr=32
   z.writestr(info,data,method)
 return P(path).read_bytes()
if __name__=='__main__':
 with ZipFile('data66') as a, ZipFile('delta.zip') as patch:
  files={n:a.read(n) for n in a.namelist() if not n.startswith('AmberUpdate-')}
  files.update({n:patch.read(n) for n in patch.namelist()})
  assert len(files)==12
  data=packed('repair.bin',files)
  print(len(data),sha(data))


