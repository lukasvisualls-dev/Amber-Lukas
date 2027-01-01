from pathlib import Path
import zipfile, hashlib, io, json
src = Path(__file__).resolve().parent
out = Path('out')
out.mkdir(exist_ok=True)
files = {}
for stem, prefix, count in [('delta','d',8),('earlier','e',10)]:
    data = b''.join(p.read_bytes() for p in sorted((src/'parts').glob(prefix+'[0-9][0-9]')))
    digest = hashlib.sha256(data).hexdigest()
    if (src/(stem+'.txt')).read_text().splitlines()!=['Amber-Lukas-Win64','0.2.73',str(len(data)),digest]:
        raise ValueError('Invalid package '+stem)
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        assert len(z.infolist())==count and z.testzip() is None
        rows={k:z.read(k) for k in z.namelist()}
    if stem=='delta':
        reference=rows
    else:
        assert all(rows[k]==v for k,v in reference.items())
        assert set(rows)-set(reference)=={'AceShooter_Data/Managed/CR.Player.dll','AceShooter_Data/Managed/CR.Mission.dll'}
    assert rows['Amber.version'].strip()==b'0.2.73'
    dll=rows['AceShooter_Data/Managed/AmberResistance.dll']
    assert b'DockPickup' in dll and b'ChapterTest' not in dll and b'RouteTest' not in dll
    for n in ([68,71,72] if stem=='delta' else range(59,68)):
        name=f'Amber-Lukas-0.2.{n}-para-0.2.73-Win64.zip'
        (out/name).write_bytes(data)
        files[name]=['sha256:'+digest,len(data)]
print(json.dumps(files))
