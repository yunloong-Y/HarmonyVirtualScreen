#!/usr/bin/env python3
"""
带完整世界矩阵变换的 OSGJS → OBJ 转换器。
修复原版 osgjs_convert.py 忽略 MatrixTransform 导致部件散架/躺倒的问题。
"""
import json, re, sys, math
from pathlib import Path
sys.path.insert(0, '/tmp/sfcli')
import osgjs_convert as oc

WD = Path('/tmp/sfcli/downloads/AITO_M9_(2026)-c53a55e1')
scene = json.loads((WD / 'file.osgjs').read_text(encoding='utf-8'))
bins = oc._load_bins(WD)

# ---------- 4x4 矩阵工具（osgjs Matrix 为列主序） ----------
def mat_identity():
    return [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]

def mat_mul(a, b):
    # 列主序：结果 = a * b（先 b 后 a）
    r = [0.0]*16
    for c in range(4):
        for row in range(4):
            s = 0.0
            for k in range(4):
                s += a[k*4+row] * b[c*4+k]
            r[c*4+row] = s
    return r

def mat_apply(m, x, y, z):
    # 点变换（列主序，w=1）：out = m * [x,y,z,1]
    ox = m[0]*x + m[4]*y + m[8]*z  + m[12]
    oy = m[1]*x + m[5]*y + m[9]*z  + m[13]
    oz = m[2]*x + m[6]*y + m[10]*z + m[14]
    return ox, oy, oz

def mat_apply_dir(m, x, y, z):
    # 法线用左上 3x3（忽略平移）
    ox = m[0]*x + m[4]*y + m[8]*z
    oy = m[1]*x + m[5]*y + m[9]*z
    oz = m[2]*x + m[6]*y + m[10]*z
    return ox, oy, oz

# 最终矫正：模型整体需要绕 X 轴 -90° 才能直立（实测验证）
# rotX(-90): (x,y,z) -> (x, z, -y)
def final_fix(x, y, z):
    return x, z, -y

def final_fix_dir(x, y, z):
    return x, z, -y

# ---------- 遍历节点树，累积世界矩阵，收集 (geom, world_matrix) ----------
geoms_with_mat = []
seen = set()

def walk(node, parent_mat, name_path=''):
    if isinstance(node, list):
        for v in node:
            walk(v, parent_mat, name_path)
        return
    if not isinstance(node, dict):
        return

    # 处理 MatrixTransform（两种表示：嵌套 osg.MatrixTransform / 节点自带 Matrix+Children）
    cur_mat = parent_mat
    if 'osg.MatrixTransform' in node:
        mt = node['osg.MatrixTransform']
        m = mt.get('Matrix')
        if isinstance(m, list) and len(m) == 16:
            cur_mat = mat_mul(parent_mat, m)
    elif 'Matrix' in node and 'Children' in node:
        m = node.get('Matrix')
        if isinstance(m, list) and len(m) == 16:
            cur_mat = mat_mul(parent_mat, m)

    # 收集 Geometry（带当前世界矩阵）
    if 'osg.Geometry' in node:
        g = node['osg.Geometry']
        gid = id(g)
        if gid not in seen and g.get('VertexAttributeList') and not oc._is_wireframe_geom(g):
            seen.add(gid)
            geoms_with_mat.append((g, cur_mat[:], name_path))

    # RigGeometry 的 SourceGeometry
    if 'osg.RigGeometry' in node:
        rg = node['osg.RigGeometry']
        src = rg.get('SourceGeometry') or {}
        if isinstance(src, dict):
            for k, v in src.items():
                if k.startswith('osg.') and isinstance(v, dict) and v.get('VertexAttributeList'):
                    gid = id(v)
                    if gid not in seen and not oc._is_wireframe_geom(v):
                        seen.add(gid)
                        geoms_with_mat.append((v, cur_mat[:], name_path))
                    break

    # 递归子节点：用累积后的 cur_mat
    # 情况1：嵌套 osg.MatrixTransform —— Children 在 mt 里
    if 'osg.MatrixTransform' in node:
        mt = node['osg.MatrixTransform']
        if isinstance(mt, dict):
            for ck, cv in mt.items():
                if ck != 'Matrix':
                    walk(cv, cur_mat, name_path)
        return
    # 情况2：节点自带 Children + Matrix —— Children 用 cur_mat，其他键用 parent_mat
    if 'Children' in node and 'Matrix' in node:
        for ck, cv in node.items():
            if ck == 'Children':
                walk(cv, cur_mat, name_path)
            elif ck not in ('UniqueID', 'Name', 'Matrix'):
                walk(cv, cur_mat, name_path)
        return
    # 通用：所有值用当前矩阵
    for k, v in node.items():
        if k in ('osg.Geometry', 'osg.RigGeometry'):
            continue
        walk(v, cur_mat, name_path)

walk(scene, mat_identity())
print(f'收集到 {len(geoms_with_mat)} 个带世界矩阵的几何体', flush=True)

# ---------- 解码并应用世界矩阵，写 OBJ ----------
tex_map = {}
import json as _j
manifest = _j.load(open(WD / 'textures' / 'textures_manifest.json', encoding='utf-8'))
for fname in manifest['files']:
    p = WD / 'textures' / fname
    tex_map[fname] = p
    if len(fname) >= 32: tex_map[fname[:32]] = p
    name_only = fname[33:] if len(fname) > 33 and fname[32] == '_' else fname
    tex_map[name_only] = p

obj_lines = ['# AITO M9 - matrix-corrected export']
mtl_name = 'AITO_M9_fixed.mtl'
obj_lines.append(f'mtllib {mtl_name}')
mat_textures = {}  # matname -> tex_rel
v_off = 0
vt_off = 0
vn_off = 0
geom_idx = 0

for g, wm, npath in geoms_with_mat:
    try:
        user = oc.parse_user_data(g.get('UserDataContainer'))
        valist = g.get('VertexAttributeList') or {}
        if 'Vertex' not in valist or not valist['Vertex'].get('Array'):
            continue
        prims = g.get('PrimitiveSetList') or []
        idxs = []
        predict = None
        for prim in prims:
            try:
                idx, mode = oc.decode_indices(prim, user, bins)
            except Exception:
                continue
            if predict is None:
                predict = list(idx)
            if mode == 'TRIANGLE_STRIP':
                idxs.extend(oc.strip_to_triangles(idx))
            elif mode == 'TRIANGLES':
                idxs.extend(idx)
        if not idxs:
            continue
        positions, _ = oc.decode_vertex_attr('Vertex', valist['Vertex'], user, bins, predict)
        nv = len(positions) // 3
        if nv <= 0:
            continue
        idxs = oc._filter_tris(idxs, nv)
        idxs = oc.filter_spike_tris(positions, idxs, max_edge_factor=80.0)
        if not idxs:
            continue

        # 法线
        normals = None
        if 'Normal' in valist and valist['Normal'].get('Array'):
            try:
                normals, _ = oc.decode_vertex_attr('Normal', valist['Normal'], user, bins, predict)
                if not normals or len(normals) < nv*3: normals = None
                else: normals = normals[:nv*3]
            except Exception:
                normals = None
        # UV
        uvs = None
        if 'TexCoord0' in valist and valist['TexCoord0'].get('Array'):
            try:
                uvs, _ = oc.decode_vertex_attr('TexCoord0', valist['TexCoord0'], user, bins, predict)
                if not uvs or len(uvs) < nv*2: uvs = None
                else: uvs = uvs[:nv*2]
            except Exception:
                uvs = None

        # 应用世界矩阵到顶点和法线
        pos_t = []
        for i in range(nv):
            x, y, z = positions[i*3], positions[i*3+1], positions[i*3+2]
            wx, wy, wz = mat_apply(wm, x, y, z)
            pos_t.append(final_fix(wx, wy, wz))
        norm_t = None
        if normals:
            norm_t = []
            for i in range(nv):
                x, y, z = normals[i*3], normals[i*3+1], normals[i*3+2]
                nx, ny, nz = mat_apply_dir(wm, x, y, z)
                nx, ny, nz = final_fix_dir(nx, ny, nz)
                l = math.sqrt(nx*nx+ny*ny+nz*nz) or 1
                norm_t.append((nx/l, ny/l, nz/l))

        # 材质：每个几何体用唯一材质名，确保 MTL 里都有定义
        base_name = oc._extract_material_name(g, '')
        mat_name = (re.sub(r'[^\w\-]+', '_', base_name)[:50] if base_name else '')
        mat_name = f'm{geom_idx}_{mat_name}' if mat_name else f'm{geom_idx}'
        tex_ref = oc._extract_diffuse_texture(g)
        tex_rel = oc._resolve_texture_file(tex_ref or '', WD, tex_map, material_name=base_name)
        # 兜底：按材质名模糊匹配 base color 贴图（优先 tinted/base，排除 AO/mr/palette 通道图）
        if not tex_rel and base_name:
            bn = re.sub(r'[^a-z0-9]+', '', base_name.lower())
            tokens = [t for t in re.sub(r'[|_\- ]+', '_', base_name.lower()).split('_') if len(t) >= 4]
            best = None
            for p in (WD / 'textures').iterdir():
                if not p.is_file(): continue
                pn = p.name.lower()
                if any(x in pn for x in ('@channels', 'palette_', '_ao_', '_mr_', '_n.', '_n_', 'spec', 'rough')):
                    continue
                if not any(x in pn for x in ('base_', 'tinted', '_d_', '_d.')):
                    continue
                score = sum(1 for t in tokens if t in pn)
                if score > 0 and (best is None or score > best[0]):
                    best = (score, p)
            if best:
                tex_rel = str(best[1].relative_to(WD)).replace('\\', '/')
        mat_textures[mat_name] = tex_rel  # 可能为 None，但材质一定记录

        obj_lines.append(f'o geom_{geom_idx}')
        obj_lines.append(f'usemtl {mat_name}')
        for p in pos_t:
            obj_lines.append(f'v {p[0]:.6f} {p[1]:.6f} {p[2]:.6f}')
        if uvs:
            for i in range(nv):
                obj_lines.append(f'vt {uvs[i*2]:.6f} {uvs[i*2+1]:.6f}')
        if norm_t:
            for n in norm_t:
                obj_lines.append(f'vn {n[0]:.6f} {n[1]:.6f} {n[2]:.6f}')
        has_vt = uvs is not None
        has_vn = norm_t is not None
        for i in range(0, len(idxs), 3):
            a, b, c = idxs[i], idxs[i+1], idxs[i+2]
            a1, b1, c1 = a+v_off+1, b+v_off+1, c+v_off+1
            if has_vt and has_vn:
                obj_lines.append(f'f {a1}/{a+vt_off+1}/{a+vn_off+1} {b1}/{b+vt_off+1}/{b+vn_off+1} {c1}/{c+vt_off+1}/{c+vn_off+1}')
            elif has_vt:
                obj_lines.append(f'f {a1}/{a+vt_off+1} {b1}/{b+vt_off+1} {c1}/{c+vt_off+1}')
            elif has_vn:
                obj_lines.append(f'f {a1}//{a+vn_off+1} {b1}//{b+vn_off+1} {c1}//{c+vn_off+1}')
            else:
                obj_lines.append(f'f {a1} {b1} {c1}')
        v_off += nv
        if uvs: vt_off += nv
        if norm_t: vn_off += nv
        geom_idx += 1
    except Exception as e:
        print(f'  geom {geom_idx} skip: {e}', flush=True)

obj_path = WD / 'AITO_M9_fixed.obj'
obj_path.write_text('\n'.join(obj_lines) + '\n', encoding='utf-8')
print(f'写入 {obj_path} size={obj_path.stat().st_size} verts={v_off} mats={len(mat_textures)}', flush=True)

# MTL
mtl_lines = ['# AITO M9 fixed']
tex_count = 0
for mn, tr in mat_textures.items():
    mtl_lines.append(f'newmtl {mn}')
    mtl_lines.append('Kd 0.55 0.5 0.48')  # 默认棕灰，避免纯白塑料感
    if tr:
        mtl_lines.append(f'map_Kd {tr}')
        tex_count += 1
(WD / mtl_name).write_text('\n'.join(mtl_lines) + '\n', encoding='utf-8')
print(f'MTL 写入，{len(mat_textures)} 个材质，{tex_count} 个带贴图', flush=True)
