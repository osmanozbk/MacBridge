"""Collect exact upstream notices for the optional native WebRTC bundle."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

root=Path(__file__).resolve().parent.parent
source=root/'build/browser-rtc-source'
openssl=Path(sys.argv[1])
files=[source/'LICENSE', source/'deps/libjuice/LICENSE', source/'deps/libsrtp/LICENSE',
       source/'deps/usrsctp/LICENSE.md',source/'deps/plog/LICENSE',source/'deps/json/LICENSE.MIT',openssl/'LICENSE.txt']
text='MacBridge browser transport components\nlibdatachannel v0.25.0: https://github.com/paullouisageneau/libdatachannel/tree/af4d275e6a61ba3da7ed83dec8d2edb63f51a2bc\nUpstream source is unmodified; submodule revisions are pinned by this commit.\n\n'
for path in files:
    if not path.is_file(): raise SystemExit('Missing license: '+str(path))
    text+=str(path.relative_to(source) if path.is_relative_to(source) else Path('openssl')/path.name)+'\n'+path.read_text()+'\n\n'
output=root/'build/browser-rtc-native'
(output/'ThirdPartyNotices-BrowserRTC.txt').write_text(text)
manifest={'libdatachannel':'af4d275e6a61ba3da7ed83dec8d2edb63f51a2bc',
          'submodules':subprocess.check_output(['git','-C',str(source),'submodule','status','--recursive'],text=True).splitlines(),
          'opensslVersion':subprocess.check_output([str(openssl/'bin/openssl'),'version'],text=True).strip(),
          'opensslSHA256':{name:hashlib.sha256((openssl/'lib'/name).read_bytes()).hexdigest() for name in ['libssl.a','libcrypto.a']}}
(output/'dependency-build.json').write_text(json.dumps(manifest,indent=2)+'\n')
