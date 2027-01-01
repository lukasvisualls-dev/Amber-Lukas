from pathlib import Path
from urllib.request import Request,urlopen
import json,os,hashlib
repo='lukasvisualls-dev/Amber-Lukas'
assert os.environ['GITHUB_REPOSITORY']==repo
target='c1746ebd846b4ea27cf742fa49e4beaaa7bd734a'
def api(route,method='GET',body=None,upload=False):
    host='uploads' if upload else 'api'
    url=f'https://{host}.github.com/repos/{repo}/'+route
    headers={'Authorization':'Bearer '+os.environ['GH_TOKEN'],'Accept':'application/vnd.github+json',
             'Content-Type':'application/zip' if upload else 'application/json'}
    with urlopen(Request(url,data=body,headers=headers,method=method),timeout=90) as r:
        return json.load(r)
def j(obj):return json.dumps(obj).encode()
assert api('branches/main')['commit']['sha']==target
body=Path(__file__).with_name('NOTAS.md').read_text()
rels=api('releases?per_page=30')
release=next((x for x in rels if x['tag_name']=='v0.2.73'),None)
if release is None:
    release=api('releases','POST',j(dict(tag_name='v0.2.73',target_commitish=target,name='Amber Lukas 0.2.73 • Controle de áudio unificado',body=body,draft=True,prerelease=True)))
rid=release['id']
def check_release():
    release=api(f'releases/{rid}')
    assert release['tag_name']=='v0.2.73' and release['prerelease'] and release['draft']
    assert release['target_commitish']==target
    assert api('branches/main')['commit']['sha']==target
    return {a['name']:[a['digest'],a['size']] for a in release['assets']}
existing=check_release()
files=json.loads(Path('expected.json').read_text())
assert len(files)==12
for name,info in files.items():
    if name in existing:
        assert info==existing[name]
        continue
    b=(Path('out')/name).read_bytes()
    assert ['sha256:'+hashlib.sha256(b).hexdigest(),len(b)]==info
    a=api(f'releases/{rid}/assets?name='+name,'POST',b,upload=True)
    assert a['state']=='uploaded' and [a['digest'],a['size']]==info
    print('verified',a['name'],a['digest'])
assert check_release()==files
published=api(f'releases/{rid}','PATCH',j(dict(body=body,draft=False,prerelease=True,make_latest='false')))
print(published['html_url'])
