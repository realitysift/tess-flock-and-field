import json,hashlib,struct,pathlib
path=pathlib.Path('assets/manifest.json')
data={'version':1,'assets':[]}
speeds={'walk':1.25,'trot':2.8,'run':5,'sprint':7.5,'crouch':.85}
for file in sorted(path.parent.glob('*.glb')):
    raw=file.read_bytes()
    obj=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    access=obj['accessors']
    entry=dict(id=file.stem,path=str(file),source=f'tools/art/source/{file.stem}.blend',license='AJ Labs original game asset. All rights reserved.',triangles=sum(access[p['indices']]['count']//3 for m in obj['meshes'] for p in m['primitives']),materials=[m['name'] for m in obj['materials']],clips={},sha256=hashlib.sha256(raw).hexdigest())
    for a in obj.get('animations',[]):
        name=a['name']
        dur=max(access[s['input']]['max'][0] for s in a['samplers'])
        speed=speeds.get(name,0) if file.stem=='tess' else {'walk':1.25,'run':3.2}.get(name,0)
        entry['clips'][name]=dict(duration=round(dur,6),stride=round(speed*dur,6),speed=speed,loop=name not in ('bark','nip','celebrate'))
    data['assets'].append(entry)
tile=path.parent/'sward.png'
data['textures']=[dict(id='sward',path=str(tile),source='tools/art/sward.py',
                       license='AJ Labs original game asset. All rights reserved.',
                       sha256=hashlib.sha256(tile.read_bytes()).hexdigest())]
path.write_text(json.dumps(data,indent=2)+'\n')
