from pathlib import Path
import shutil
import xml.etree.ElementTree as ET
root=Path(__file__).resolve().parent.parent
manifest=root/'android/app/src/main/AndroidManifest.xml'
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
tree=ET.parse(manifest)
app=tree.getroot().find('application')
if app is None: raise RuntimeError('Application tag missing')
rootxml=tree.getroot()
if not any(e.get(f'{{{ns}}}name')=='android.permission.INTERNET' for e in rootxml.findall('uses-permission')):
    rootxml.insert(0,ET.Element('uses-permission',{f'{{{ns}}}name':'android.permission.INTERNET'}))
# Local-network pilot only; app rejects non-HTTPS public URLs.
app.set(f'{{{ns}}}usesCleartextTraffic','true')
app.set(f'{{{ns}}}label','به توان مردم')
app.set(f'{{{ns}}}icon','@mipmap/ic_launcher')
app.set(f'{{{ns}}}roundIcon','@mipmap/ic_launcher_round')
tree.write(manifest,encoding='utf-8',xml_declaration=True)
res=root/'android/app/src/main/res'
for src in (root/'tools/launcher').rglob('*'):
    if not src.is_file(): continue
    dest=res/src.relative_to(root/'tools/launcher')
    dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(src,dest)
print('Persian app label and launcher icons applied.')
