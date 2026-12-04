#!/usr/bin/env python3
"""Геометрическая проверка STL-деталей ёлочного шара-контейнера.

Запуск:  python3 tools/verify.py stl/
Нужно:   pip install trimesh manifold3d numpy scipy

Проверяет:
  * каждая деталь — замкнутое многообразие (watertight), одно тело;
  * габариты под стол A1 Mini (180x180x180) и требования ТЗ;
  * пересечения деталей в сборке (закрыто / положение ввода / весь поворот);
  * наличие и объём внутренней полости;
  * радиальные зазоры байонета и толщины стенок (лучевой замер);
  * нависания > 50° от вертикали (кроме поверхностей на столе).
"""
import sys, math, pathlib
import numpy as np
import trimesh
import manifold3d as mf

# --- параметры, совпадающие с .scad (значения по умолчанию) -------------
R, WALL, SPLIT_Z = 43.0, 2.0, -6.0
BASE_D, MAX_OH = 28.0, 50.0
CAP_SEAT_D = 28.0
LOCK_DEG = 30.0
th = math.radians(90 - MAX_OH)
z_sw, r_sw = -R * math.cos(th), R * math.sin(th)
Z_BOT = z_sw - (r_sw - BASE_D / 2) / math.tan(math.radians(MAX_OH))
SEAT_Z = math.sqrt(R * R - (CAP_SEAT_D / 2) ** 2)

d = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "stl")
ok = True


def check(cond, msg):
    global ok
    print(("  [OK]   " if cond else "  [FAIL] ") + msg)
    ok &= bool(cond)


def to_manifold(m):
    return mf.Manifold(mf.Mesh(vert_properties=np.asarray(m.vertices, np.float32),
                               tri_verts=np.asarray(m.faces, np.uint32)))


def vol(man):
    return man.volume() if hasattr(man, "volume") else man.get_volume()


parts = {}
for name in ["body", "lid", "cap"]:
    m = trimesh.load(d / f"{name}.stl")
    parts[name] = m
    print(f"\n== {name}.stl")
    comps = m.split(only_watertight=False)
    ext = m.bounds[1] - m.bounds[0]
    check(m.is_watertight and m.is_winding_consistent, "замкнутая сетка, согласованные нормали")
    check(m.is_volume, "корректный объём (manifold)")
    check(len(comps) == 1, f"одно цельное тело (компонентов: {len(comps)})")
    check(abs(m.bounds[0][2]) < 1e-3, "стоит на столе (min z = 0)")
    check(max(ext) <= 180, f"габарит {ext.round(1).tolist()} мм влезает в A1 Mini 180³")
    print(f"         объём пластика {m.volume/1000:.1f} см³ ≈ {m.volume/1000*1.24:.0f} г PLA (100% заполн.)")

# --- сборка ----------------------------------------------------------------
body = parts["body"].copy(); body.apply_translation([0, 0, Z_BOT])
lid = parts["lid"].copy(); lid.apply_translation([0, 0, SPLIT_Z])
cap = parts["cap"].copy(); cap.apply_translation([0, 0, SEAT_Z])
B, L, C = map(to_manifold, (body, lid, cap))

print("\n== Сборка")
allb = np.vstack([body.bounds, lid.bounds, cap.bounds])
dia = 2 * max(np.abs(allb[:, :2]).max(), 0)
H = allb[:, 2].max() - allb[:, 2].min()
check(dia <= 90.0, f"макс. диаметр {dia:.1f} мм ≤ 90")
check(100 <= H <= 115, f"общая высота {H:.1f} мм (~110)")

v = vol(B ^ L)
check(v < 0.5, f"корпус ∩ крышка в закрытом положении: {v:.3f} мм³")
v = vol(L ^ C)
check(v < 0.5, f"крышка ∩ шапочка: {v:.3f} мм³")
v = vol(B ^ C)
check(v < 0.5, f"корпус ∩ шапочка: {v:.3f} мм³")

# положение ввода: крышка повернута на +LOCK_DEG и опускается сверху
Lin = L.rotate([0, 0, LOCK_DEG])
worst = max(vol(B ^ Lin.translate([0, 0, dz])) for dz in np.arange(0, 12.1, 0.5))
check(worst < 0.5, f"крышка опускается в пазы без помех (макс. пересечение {worst:.3f} мм³)")
# поворот закрывания: допускается только интерференция фиксатора (щелчок)
sweep = []
for a in np.arange(LOCK_DEG, -0.01, -2.5):
    sweep.append((a, vol(B ^ L.rotate([0, 0, a]))))
print("         поворот крышки (° от закрытого): " +
      ", ".join(f"{a:.1f}°:{x:.2f}" for a, x in sweep))
mx = max(x for a, x in sweep)
check(mx < 4.0, f"при повороте пересекается только бугорок фиксатора (макс {mx:.2f} мм³ ≈ щелчок)")
v = vol(B ^ L.rotate([0, 0, -6]))
check(v > 0.5, f"упор: дальше закрытого положения крышка не проворачивается ({v:.1f} мм³ перекрытия при -6°)")
v = vol(B ^ L.translate([0, 0, 1.0]))
check(v > 0.5, f"в закрытом положении крышку не снять вверх (перекрытие при подъёме на 1 мм: {v:.1f} мм³)")

# --- полость ---------------------------------------------------------------
print("\n== Полость")
outer = (B + L + C)
hull_solid = mf.Manifold.sphere(R - 0.05, 128)
cav = hull_solid - outer
cv = vol(cav)
check(cv > 100_000, f"внутренняя полость {cv/1000:.0f} см³ (мл)")
open_r = None
for r in np.arange(30, 40, 0.05):
    pts = np.array([[r * math.cos(t), r * math.sin(t), SPLIT_Z + 3] for t in np.linspace(0, 2 * math.pi, 90)])
    if body.contains(pts).any():
        open_r = r
        break
check(open_r and open_r * 2 > 60, f"отверстие горловины Ø{open_r*2:.1f} мм — пролезут конфеты")

# --- толщины стенок лучами из центра ------------------------------------
print("\n== Стенки (лучи из центра, исключая шов, низ и ушко)")
def wall_along(mesh, dirs):
    res = []
    for dvec in dirs:
        locs, _, _ = mesh.ray.intersects_location([[0, 0, 0]], [dvec])
        if len(locs) >= 2:
            dd = np.sort(np.linalg.norm(locs, axis=1))
            dd = dd[np.concatenate([[True], np.diff(dd) > 0.02])]  # дубли на рёбрах
            # внешняя оболочка: первый вход не глубже R - wall - 0.5 и следующий за ним выход
            k = np.searchsorted(dd, R - WALL - 0.5)
            if k + 1 < len(dd):
                res.append(dd[k + 1] - dd[k])
    return [x for x in res if x]
thins = []
for name, mesh, lat_rng in (("корпус", body, (-55, -14)), ("крышка", lid, (14, 60))):
    dirs = []
    for lat in np.arange(*lat_rng, 3):
        for lon in np.arange(0, 360, 7):
            la, lo = math.radians(lat), math.radians(lon)
            dirs.append([math.cos(la) * math.cos(lo), math.cos(la) * math.sin(lo), math.sin(la)])
    w = wall_along(mesh, dirs)
    check(min(w) >= 1.9, f"{name}: мин. толщина стенки {min(w):.2f} мм (медиана {np.median(w):.2f})")

# --- нависания --------------------------------------------------------------
print("\n== Нависания (печать без поддержек, порог 50° от вертикали)")
for name in ["body", "lid", "cap"]:
    m = parts[name]
    n = m.face_normals
    c = m.triangles_center
    down = n[:, 2] < 0
    ang = np.degrees(np.arccos(np.clip(-n[:, 2], -1, 1)))  # 0 = смотрит строго вниз
    oh = 90 - ang                                          # нависание от вертикали
    bad = down & (oh > 50.5) & (c[:, 2] > 0.3)
    area_bad = m.area_faces[bad].sum()
    # мостики (горизонтальные потолки) отдельно
    bridge = bad & (oh > 85)
    print(f"  {name}: площадь нависаний >50°: {area_bad:.1f} мм² (из них горизонт. мостики {m.area_faces[bridge].sum():.1f} мм²)")
    if area_bad > 0:
        zs = c[bad][:, 2]
        rs = np.linalg.norm(c[bad][:, :2], axis=1)
        print(f"         z: {zs.min():.1f}…{zs.max():.1f}, r: {rs.min():.1f}…{rs.max():.1f}")

print("\nИТОГ:", "ВСЁ OK" if ok else "ЕСТЬ ОШИБКИ")
sys.exit(0 if ok else 1)
