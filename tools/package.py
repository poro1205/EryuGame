"""Pack only the release player and runtime data. Run after a Windows export."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
import sys,hashlib
root=Path(__file__).resolve().parents[1]
def write(zip_path,items):
    zip_path.parent.mkdir(parents=True,exist_ok=True)
    with ZipFile(zip_path,'w',ZIP_DEFLATED,compresslevel=6) as out:
        for target,source in items.items():
            if isinstance(source,Path):out.write(source,target)
            else:out.writestr(target,source)
    with ZipFile(zip_path) as out:
        assert out.testzip() is None
    print(hashlib.sha256(zip_path.read_bytes()).hexdigest(),zip_path.name)

def batch(content):
    return content.replace('\n','\r\n').encode('ascii')
folder=Path(sys.argv[1])
payload={n:folder/n for n in ['Wisteria.exe','Wisteria.pck']}
assert payload['Wisteria.exe'].read_bytes()[:2]==b'MZ'
assert payload['Wisteria.pck'].read_bytes()[:4]==b'GDPC'
for name in ['Godot-COPYRIGHT.txt','Godot-LICENSE.txt','Font-LICENSE.txt']:
    payload[name]=root/name
payload['打开试玩版.txt']=(root/'docs/打开试玩版.txt').read_text().replace('\n','\r\n').encode('utf-8-sig')
payload['Compatibility.cmd']=batch('''@echo off
cd /d "%~dp0"
start "" "Wisteria.exe" --rendering-method gl_compatibility --resolution 1280x720
''')
payload['Verify.cmd']=batch('''@echo off
cd /d "%~dp0"
echo Testing controls. Please do not interact with the window.
start "" /wait "Wisteria.exe" --log-file "%~dp0checks.txt" --disable-vsync --fixed-fps 60 -- controls
if errorlevel 1 goto failed
findstr /C:"26 checks, 0 failures" checks.txt || goto failed
echo Collecting frame times in a separate process.
start "" /wait "Wisteria.exe" --log-file "%~dp0performance.txt" --disable-vsync -- performance
if errorlevel 1 goto failed
findstr /C:"PERFORMANCE" performance.txt || goto failed
echo Done. See checks.txt and performance.txt.
pause
exit /b 0
:failed
echo Check failed. Inspect the player logs.
pause
exit /b 1
''')
write(root/'downloads/Wisteria-Godot6-Win64.zip',{'Wisteria/'+k:v for k,v in payload.items()})
