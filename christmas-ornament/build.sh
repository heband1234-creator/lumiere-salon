#!/usr/bin/env bash
# Экспорт всех деталей в STL (параллельно). Использование: ./build.sh [доп. -D параметры]
set -e
cd "$(dirname "$0")"
mkdir -p stl
for p in body lid cap lid_with_cap; do
  openscad -D "part=\"$p\"" -D '$fn=128' -D fn_relief=32 "$@" -o "stl/$p.stl" ornament_candy_box.scad > "stl/$p.log" 2>&1 &
done
wait
grep -h -E "ERROR|WARNING" stl/*.log && exit 1 || echo "STL готовы в ./stl"
