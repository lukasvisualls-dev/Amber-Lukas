from pathlib import Path as P
import hashlib,zipfile,shutil,subprocess
def check(name,sha):
 assert hashlib.sha256(P(name).read_bytes()).hexdigest()==sha,name
for tag,name in [('d','delta.zip'),('b','bridge.zip')]:
 P(name).write_bytes(b''.join(f.read_bytes() for f in sorted(P('pieces').glob(tag+'*'))))
subprocess.run(['curl.exe','-fsSL','--retry','3','https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download/v0.2.65/Amber-Lukas-0.2.65-Dados-Win64.zip','-o','data65'],check=True)
check("data65","4e483bb580c1586fa956e0e996ded427cd4b46cc2971c1f63188932e012b9733")
from Repair import packed
with zipfile.ZipFile('data65') as z,zipfile.ZipFile('delta.zip') as d:
 assert d.testzip()==None and d.read('Amber.version')==b'0.2.66\n' and len(d.namelist())==7
 files={n:z.read(n) for n in z.namelist() if not n.startswith('AmberUpdate-')}
 files.update({n:d.read(n) for n in d.namelist()})
 packed("repair.bin",files)
for line in P("checks.txt").read_text().splitlines():
 h,f=line.split();check(f,h)
P("out").mkdir()
for n in [56,58,*range(59,66)]:
 shutil.copyfile('bridge.zip' if n<59 else 'delta.zip',f'out/Amber-Lukas-0.2.{n}-para-0.2.66-Win64.zip')
shutil.copyfile('repair.bin','out/Amber-Lukas-0.2.66-Dados-Win64.zip')
with zipfile.ZipFile("bridge.zip") as z:
 P('out/Amber-Lukas-0.2.66-Atualizar.exe').write_bytes(z.read('AmberUpdate-0.2.66.exe'))

