"""Decode rendered footage and check that frames continue to change."""
import subprocess, json, sys
from pathlib import Path
for name in sys.argv[1:]:
    movie = Path(name)
    data = json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0',
        '-show_entries','stream=width,height,nb_frames,r_frame_rate,duration','-of','json',movie]))['streams'][0]
    hashes = subprocess.check_output(['ffmpeg','-v','error','-i',movie,'-map','0:v:0','-f','framemd5','-']).decode()
    records = [row.rsplit(',',1)[1].strip() for row in hashes.splitlines() if not row.startswith('#')]
    assert len(records)==int(data['nb_frames'])
    print(movie.name, data, len(set(records)), 'distinct decoded frames')
    assert len(set(records)) >= len(records)*.95
