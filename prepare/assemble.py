import hashlib,zipfile,io,json,bz2,sys,shutil
from pathlib import Path as P
def h(b):return hashlib.sha256(b).hexdigest()
def check(value):
    if not value:raise ValueError('Verification failed')
def num(b):
    n=int.from_bytes(b,'little')
    return -(n&((1<<63)-1)) if n>>63 else n
def delta(data,b):
    check(b[:8]==b'BSDIFF40')
    ctrl,dd,size=(num(b[i:i+8]) for i in (8,16,24))
    ops=io.BytesIO(bz2.decompress(b[32:32+ctrl]))
    diff=io.BytesIO(bz2.decompress(b[32+ctrl:32+ctrl+dd]))
    extra=io.BytesIO(bz2.decompress(b[32+ctrl+dd:]))
    out=bytearray();pos=0
    while len(out)<size:
        row=ops.read(24);check(len(row)==24)
        x,y,z=(num(row[i:i+8]) for i in (0,8,16))
        check(0<=x<=size and 0<=y<=size)
        out.extend((v+(data[i] if 0<=i<len(data) else 0))&255 for i,v in enumerate(diff.read(x),pos))
        out.extend(extra.read(y));pos+=x+z
    check(len(out)==size)
    return bytes(out)
def installer(version,expected):
    b=P('base'+version+'.exe').read_bytes();check(h(b)==expected)
    start=b.index(b'PK\x03\x04');end=b.rindex(b'PK\x05\x06')+22
    z=zipfile.ZipFile(io.BytesIO(b[start:end]))
    if version=='56':
        ico=b[336792216:336792216+220672]
        check(ico[:6]==bytes([0,0,1,0,9,0]))
        P('game.ico').write_bytes(ico)
    target=P('base'+version)
    for n in ['Amber.version','AceShooter.exe','AmberUpdate-0.2.'+version+'.exe','AceShooter_Data/Managed/AmberUpdates.dll','UnityPlayer.dll']:
        z.extract(n,target)
    (target/'Amber.installed').write_bytes(b'Amber-Lukas-Win64')
    shutil.copyfile('game.ico',target/'Amber.ico')
    return z
def packed(name,files,compression=zipfile.ZIP_STORED):
    with zipfile.ZipFile(name,'w') as z:
        for n,b in sorted(files.items()):
            info=zipfile.ZipInfo(n,(2026,12,31,23,0,0)); info.create_system=0; info.external_attr=32
            z.writestr(info,b,compression)
    b=P(name).read_bytes();print(name,len(b),h(b));return b
if __name__=='__main__':
    installer('56','53ed62a1a882085f0efb8c362505a2504a6d1746cb82756ab6dc4c98a3b7718e').close()
    z=installer('58','e77388ab7852e98d07d01fadb8f0367ca7b98029c870eeef007932197e6e12ea')
    meta=json.loads(P('prepare/files.json').read_text())
    expected=meta.pop('data');new={}
    for name,(src,digest) in meta.items():
        b=delta(z.read(src) if src else b'',P('prepare/'+name+'.diff').read_bytes())
        check(h(b)==digest);new[name]=b
    P('dist').mkdir(exist_ok=True)
    panel='AceShooter_Data/Managed/AmberUpdates.dll';tool='AmberUpdate-0.2.60.exe';helper='Amber-Lukas-0.2.60-Atualizar.exe'
    files={n:z.read(n) for n in ['AceShooter.exe','AceShooter_Data/Managed/CR.Mission.dll','AceShooter_Data/Managed/CR.Player.dll','AceShooter_Data/level6','AceShooter_Data/Avisos-de-terceiros.txt','AceShooter_Data/StreamingAssets/Amber/Protocolo-pt-BR.mp4']}
    files.update({'Amber.version':b'0.2.60\n',panel:new['AmberUpdates.dll'],tool:new[tool],'AceShooter_Data/resources.assets':new['resources.assets']})
    files["AceShooter_Data/Managed/CR.Player.dll"]=new["CR.Player.dll"]
    packed("dist/Amber-Lukas-0.2.59-para-0.2.60-Win64.zip",{n:b for n,b in files.items() if n in [panel,tool,"Amber.version","AceShooter_Data/Managed/CR.Player.dll"]},zipfile.ZIP_DEFLATED)
    data=packed('dist/Amber-Lukas-0.2.60-Dados-Win64.zip',files)
    check(h(data)==expected)
    P('dist/'+helper).write_bytes(new[helper])
    trans=packed('dist/Amber-Lukas-0.2.56-para-0.2.60-Win64.zip',{'Amber.version':files['Amber.version'],panel:files[panel],tool:new[helper],'AceShooter.exe':new['AceShooter.exe']},zipfile.ZIP_DEFLATED)
    P('dist/Amber-Lukas-0.2.58-para-0.2.60-Win64.zip').write_bytes(trans)
    for n in sorted(P('dist').iterdir()): print('SHA256',n.name,n.stat().st_size,h(n.read_bytes()))
