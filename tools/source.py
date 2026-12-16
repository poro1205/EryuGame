"""Produce an editor-ready archive with no Godot import cache or binaries."""
from pathlib import Path
import zipfile,subprocess
root=Path(__file__).resolve().parents[1]
files=subprocess.check_output(['git','ls-files','-z','game','docs','tools','*LICENSE.txt','Godot-COPYRIGHT.txt','evidence/*.txt','.gitignore'],cwd=root).decode().split('\0')
target=root/'downloads/Wisteria-Godot6-Source.zip'
target.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(target,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=4) as archive:
    for name in sorted(filter(None,files)):
        archive.write(root/name,'Wisteria-Godot6/'+name)
    archive.writestr('Wisteria-Godot6/README.md','''# Wisteria Fantasy ARPG

在 Godot 4.8 Stable 导入 game/project.godot，等待导入完成后按 F5。首个场景会在运行时生成。
详见 docs 目录内的中文说明与测试报告。下载 Windows 成品和录屏请访问
https://github.com/poro1205/EryuGame/tree/godot-v6.0
''')
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
    assert 'Wisteria-Godot6/game/project.godot' in archive.namelist()
    assert not any('/.godot/' in name for name in archive.namelist())
    print(target.name,len(archive.namelist()),'entries')
