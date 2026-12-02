#!/usr/bin/env python3
"""从已解密的 osgjs 导出带纹理引用的 OBJ+MTL。"""
import json, sys
from pathlib import Path
sys.path.insert(0, '/tmp/sfcli')
from osgjs_convert import convert_osgjs

wd = Path('/tmp/sfcli/downloads/AITO_M9_(2026)-c53a55e1')
tex_dir = wd / 'textures'

# 从已下载的纹理构建 tex_map（uid/name/fname → path）
manifest = json.load(open(tex_dir / 'textures_manifest.json', encoding='utf-8'))
tex_map = {}
for fname in manifest['files']:
    p = tex_dir / fname
    tex_map[fname] = p
    # uid 前缀
    if len(fname) >= 32:
        tex_map[fname[:32]] = p
    # 去掉 uid 前缀后的名字
    name_only = fname[33:] if len(fname) > 33 and fname[32] == '_' else fname
    tex_map[name_only] = p
print(f'tex_map keys: {len(tex_map)}', flush=True)

print('start OBJ export (with texture_map)', flush=True)
r = convert_osgjs(wd, 'AITO_M9', prefer='obj', texture_map=tex_map)
print(f'wrote {r} size={r.stat().st_size}', flush=True)

mtl = r.with_suffix('.mtl')
if mtl.is_file():
    txt = mtl.read_text(encoding='utf-8', errors='ignore')
    print(f'MTL size={mtl.stat().st_size} map_Kd count={txt.count("map_Kd")}', flush=True)
    # 显示前几个 map_Kd
    for line in txt.splitlines():
        if line.startswith('map_Kd'):
            print('  ', line[:120], flush=True)
            break
