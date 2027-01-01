from pathlib import Path
from urllib.request import Request,urlopen
import json,os,hashlib
repo='lukasvisualls-dev/Amber-Lukas'
assert os.environ['GITHUB_REPOSITORY']==repo
target='8405f3594225a330f0086061ce9721788c8a1996'
rid=506920797
def api(route,method='GET',body=None):
    host='uploads' if method=='POST' else 'api'
    url=f'https://{host}.github.com/repos/{repo}/'+route
    headers={'Authorization':'Bearer '+os.environ['GH_TOKEN'],'Accept':'application/vnd.github+json',
             'Content-Type':'application/zip' if method=='POST' else 'application/json'}
    with urlopen(Request(url,data=body,headers=headers,method=method),timeout=90) as r:
        return json.load(r)
def check_release():
    release=api(f'releases/{rid}')
    assert release['tag_name']=='v0.2.71' and release['prerelease'] and release['draft']
    assert release['target_commitish']==target
    assert api('branches/main')['commit']['sha']==target
    return {a['name']:[a['digest'],a['size']] for a in release['assets']}
existing=check_release()
files=json.loads(Path('expected.json').read_text())
assert len(files)==10
for name,info in files.items():
    if name in existing:
        assert info==existing[name]
        continue
    b=(Path('out')/name).read_bytes()
    assert ['sha256:'+hashlib.sha256(b).hexdigest(),len(b)]==info
    a=api(f'releases/{rid}/assets?name='+name,'POST',b)
    assert a['state']=='uploaded' and [a['digest'],a['size']]==info
    print('verified',a['name'],a['digest'])
assert check_release()==files
body=Path(__file__).with_name('NOTAS.md').read_text()
published=api(f'releases/{rid}','PATCH',json.dumps(dict(body=body,draft=False,prerelease=True,make_latest='false')).encode())
print(published['html_url'])
