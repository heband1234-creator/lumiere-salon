#!/usr/bin/env python3
"""Собирает проект Bambu Studio (.3mf) для A1 Mini из STL-деталей.

python3 tools/make_3mf.py stl ornament_A1mini.3mf

Стол 1: корпус (body). Стол 2: крышка (lid) + шапочка (cap).
Каждой детали заданы свои настройки печати (стенки, заполнение, без поддержек),
так что разные цвета/филаменты можно выбрать на каждый стол отдельно.
"""
import sys, zipfile, pathlib, io
import numpy as np
import trimesh

src = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "stl")
out = sys.argv[2] if len(sys.argv) > 2 else "ornament_A1mini.3mf"

BED = 180.0
PLATE_STRIDE = BED * 1.2          # Bambu Studio: столы идут по X с зазором 1/5 ширины

# (имя файла, отображаемое имя, стол, центр X/Y на столе, настройки)
COMMON = {"enable_support": "0", "wall_loops": "3", "top_shell_layers": "4",
          "bottom_shell_layers": "4", "sparse_infill_pattern": "gyroid",
          "layer_height": "0.2", "brim_type": "no_brim", "seam_position": "back"}
PARTS = [
    ("body", "Ornament body (корпус)", 1, (90, 90), {**COMMON, "sparse_infill_density": "15%"}),
    ("lid",  "Ornament lid (крышка)",  2, (75, 90), {**COMMON, "sparse_infill_density": "15%"}),
    ("cap",  "Ornament cap (шапочка)", 2, (152, 90), {**COMMON, "sparse_infill_density": "20%"}),
]


def mesh_xml(m):
    b = io.StringIO()
    b.write("<mesh><vertices>")
    for x, y, z in m.vertices:
        b.write(f'<vertex x="{x:.4f}" y="{y:.4f}" z="{z:.4f}"/>')
    b.write("</vertices><triangles>")
    for a, c, d in m.faces:
        b.write(f'<triangle v1="{a}" v2="{c}" v3="{d}"/>')
    b.write("</triangles></mesh>")
    return b.getvalue()


objs, items, cfg_objs, plates = [], [], [], {}
for i, (fn, name, plate, (cx, cy), settings) in enumerate(PARTS, start=1):
    m = trimesh.load(src / f"{fn}.stl")
    c = (m.bounds[0] + m.bounds[1]) / 2
    m.apply_translation([-c[0], -c[1], -m.bounds[0][2]])  # центр XY в 0, низ на z=0
    ext = m.bounds[1] - m.bounds[0]
    assert ext[0] <= BED and ext[1] <= BED, f"{fn} не влезает"
    objs.append(f'<object id="{i}" name="{name}" type="model">{mesh_xml(m)}</object>')
    tx = cx + (plate - 1) * PLATE_STRIDE
    items.append(f'<item objectid="{i}" transform="1 0 0 0 1 0 0 0 1 {tx:.3f} {cy:.3f} 0" printable="1"/>')
    meta = "".join(f'<metadata key="{k}" value="{v}"/>' for k, v in settings.items())
    cfg_objs.append(f'<object id="{i}"><metadata key="name" value="{name}"/>'
                    f'<metadata key="extruder" value="1"/>{meta}'
                    f'<part id="1" subtype="normal_part"><metadata key="name" value="{name}"/></part></object>')
    plates.setdefault(plate, []).append(i)
    print(f"{fn}: стол {plate}, габарит {ext.round(1).tolist()} мм")

model = ('<?xml version="1.0" encoding="UTF-8"?>\n'
         '<model unit="millimeter" xml:lang="en-US" '
         'xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
         '<metadata name="Application">ornament_candy_box make_3mf.py</metadata>'
         '<metadata name="Title">Christmas ornament candy box</metadata>'
         f'<resources>{"".join(objs)}</resources><build>{"".join(items)}</build></model>')

plate_xml = ""
for p, ids in sorted(plates.items()):
    inst = "".join(f'<model_instance><metadata key="object_id" value="{oid}"/>'
                   f'<metadata key="instance_id" value="0"/></model_instance>' for oid in ids)
    plate_xml += (f'<plate><metadata key="plater_id" value="{p}"/>'
                  f'<metadata key="plater_name" value="{"Body" if p == 1 else "Lid + Cap"}"/>'
                  f'<metadata key="locked" value="false"/>{inst}</plate>')
settings = ('<?xml version="1.0" encoding="UTF-8"?>\n<config>' + "".join(cfg_objs) + plate_xml + '</config>')

content_types = ('<?xml version="1.0" encoding="UTF-8"?>\n'
                 '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
                 '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
                 '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>'
                 '<Default Extension="config" ContentType="text/xml"/></Types>')
rels = ('<?xml version="1.0" encoding="UTF-8"?>\n'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Target="/3D/3dmodel.model" Id="rel0" '
        'Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/></Relationships>')

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    z.writestr("[Content_Types].xml", content_types)
    z.writestr("_rels/.rels", rels)
    z.writestr("3D/3dmodel.model", model)
    z.writestr("Metadata/model_settings.config", settings)
print("saved", out, f"{pathlib.Path(out).stat().st_size/1e6:.1f} MB")
