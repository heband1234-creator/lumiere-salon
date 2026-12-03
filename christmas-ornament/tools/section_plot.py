#!/usr/bin/env python3
"""Чертёж-разрез собранного шара плоскостью XZ (через выступ байонета).
python3 tools/section_plot.py stl/ section.png
"""
import sys, pathlib
import numpy as np
import trimesh
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon

d = pathlib.Path(sys.argv[1]); out = sys.argv[2]
Z_BOT, SPLIT_Z, SEAT_Z = -44.3851, -6.0, 40.6571
LUG_MID = 7.5  # середина выступа (угол, °) — разрез проходит через него
parts = [("body", Z_BOT, "#b3132b", "корпус"), ("lid", SPLIT_Z, "#d9d2c0", "крышка"),
         ("cap", SEAT_Z, "#d4a72c", "шапочка")]

fig, axes = plt.subplots(1, 2, figsize=(14, 8.5), gridspec_kw={"width_ratios": [1.25, 1]})
for ax, zoom in zip(axes, [False, True]):
    for name, dz, col, label in parts:
        m = trimesh.load(d / f"{name}.stl"); m.apply_translation([0, 0, dz])
        m.apply_transform(trimesh.transformations.rotation_matrix(np.radians(-LUG_MID), [0, 0, 1]))
        sec = m.section(plane_origin=[0, 0, 0], plane_normal=[0, 1, 0])
        if sec is None:
            continue
        for i, poly in enumerate(sec.discrete):
            ax.add_patch(Polygon(poly[:, [0, 2]], closed=True, fc=col, ec="k", lw=0.4,
                                 label=label if i == 0 else None))
    ax.set_aspect("equal"); ax.grid(alpha=0.3)
    if zoom:
        ax.set_xlim(33, 46); ax.set_ylim(-16, 6)
        ax.set_title("Байонет: выступ корпуса в пазу крышки (закрыто)")
    else:
        ax.set_xlim(-50, 50); ax.set_ylim(-48, 70)
        ax.set_title("Разрез XZ собранного шара")
        ax.legend(loc="upper right")
    ax.set_xlabel("мм"); ax.set_ylabel("мм")
plt.tight_layout(); plt.savefig(out, dpi=110)
print("saved", out)
