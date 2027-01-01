from pathlib import Path as P
import hashlib,zipfile,shutil,subprocess
def check(name,sha):
 assert hashlib.sha256(P(name).read_bytes()).hexdigest()==sha,name
for tag,name in [('d','delta.zip'),('b','bridge.zip')]:
 P(name).write_bytes(b''.join(f.read_bytes() for f in sorted(P('pieces').glob(tag+'*'))))
subprocess.run(['curl.exe','-fsSL','--retry','3','https://github.com/lukasvisualls-dev/Amber-Lukas/releases/download/v0.2.63/Amber-Lukas-0.2.63-Dados-Win64.zip','-o','data63'],check=True)
check("data63","7779fbbfd71899612adb730b9257b9b18017b6bcc018bf2ed897ecafd91406f0")
from Repair import packed
with zipfile.ZipFile('data63') as z,zipfile.ZipFile('delta.zip') as d:
 assert d.testzip()==None and d.read('Amber.version')==b'0.2.65\n' and len(d.namelist())==7
 files={n:z.read(n) for n in z.namelist() if not n.startswith('AmberUpdate-')}
 files.update({n:d.read(n) for n in d.namelist()})
 packed("repair.bin",files)
for line in P("checks.txt").read_text().splitlines():
 h,f=line.split();check(f,h)
P("out").mkdir()
for n in [56,58,*range(59,65)]:
 shutil.copyfile('bridge.zip' if n<59 else 'delta.zip',f'out/Amber-Lukas-0.2.{n}-para-0.2.65-Win64.zip')
shutil.copyfile('repair.bin','out/Amber-Lukas-0.2.65-Dados-Win64.zip')
with zipfile.ZipFile("bridge.zip") as z:
 P('out/Amber-Lukas-0.2.65-Atualizar.exe').write_bytes(z.read('AmberUpdate-0.2.65.exe'))
