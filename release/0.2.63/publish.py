from pathlib import Path
import hashlib, mmap, json, lzma, shutil, zipfile, struct, io
root=Path(__file__).parent
out=Path("out")
out.mkdir(exist_ok=True)
index=json.loads((root/"index.json").read_text())
def check(file,expected):
    with file.open("rb") as f:
        digest=hashlib.file_digest(f,"sha256").hexdigest()
    if digest!=expected:
        raise ValueError(f"SHA256 mismatch for {file}")
    print(digest,file)
installer=out/"Amber-Lukas-0.2.63-Instalador.exe"
with open('base.exe','rb') as base, io.BytesIO(lzma.decompress((root/'installer.lzma').read_bytes())) as changed, installer.open('wb') as dst:
    for n,offset,size in index['parts']:
        dst.write(changed.read(n))
        base.seek(offset)
        dst.write(base.read(size))
    dst.write(changed.read())
check(installer,index['installer'])
check(root/'updates.bin',index['update'])
check(root/'migration.bin',index['transition'])
for v in [56,58,59,60,61,62]:
    shutil.copyfile(root/('migration.bin' if v<59 else 'updates.bin'),out/f'Amber-Lukas-0.2.{v}-para-0.2.63-Win64.zip')
repair=out/'Amber-Lukas-0.2.63-Dados-Win64.zip'
with installer.open('rb') as f, mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as view:
    p=view.find(b'PK\x03\x04')
    length=struct.unpack_from('<I',view,p-4)[0]
    with zipfile.ZipFile(io.BytesIO(view[p:p+length])) as game, zipfile.ZipFile(root/'updates.bin') as new, zipfile.ZipFile(repair,'w') as z:
        if game.testzip() or len(game.namelist())!=261:raise ValueError("invalid game bundle")
        for name in new.namelist():
            if new.read(name)!=game.read(name):raise ValueError(name)
        files=set(new.namelist())|{'AceShooter.exe','AceShooter_Data/Avisos-de-terceiros.txt','AceShooter_Data/StreamingAssets/Amber/Protocolo-pt-BR.mp4','AceShooter_Data/level6','AceShooter_Data/resources.assets'}
        for name in sorted(files):
            info=zipfile.ZipInfo(name,(2027,1,1,12,0,0))
            info.create_system=0
            info.external_attr=32
            z.writestr(info,game.read(name))
check(repair,index['legacy'])
