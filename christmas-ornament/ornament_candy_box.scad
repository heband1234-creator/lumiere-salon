// =====================================================================
//  Ёлочный шар-контейнер для конфет  (Christmas ornament candy box)
//  Параметрическая модель для FDM-печати PLA на Bambu Lab A1 Mini
//
//  Детали (печатаются БЕЗ поддержек, каждая в рабочей ориентации):
//    1. body  – нижняя чаша с плоским основанием и байонетной горловиной
//    2. lid   – верхняя крышка (купол) с ушком для подвешивания
//    3. cap   – декоративная «шапочка», надевается на ушко сверху
//               (можно печатать другим цветом, например золотым)
//
//  Механизм: байонет (3 выступа на горловине корпуса, Г-образные пазы
//  в крышке) + щелчок-фиксатор. Закрыть: совместить, нажать и повернуть
//  крышку ПО ЧАСОВОЙ стрелке (вид сверху) на ~35° до щелчка.
//
//  Экспорт деталей из командной строки:
//    openscad -D 'part="body"' -o body.stl ornament_candy_box.scad
//    openscad -D 'part="lid"'  -o lid.stl  ornament_candy_box.scad
//    openscad -D 'part="cap"'  -o cap.stl  ornament_candy_box.scad
//  part = "assembly" | "body" | "lid" | "cap" | "lid_with_cap"
//         | "plate_lid_cap" | "section"
// =====================================================================

/* [Что показывать] */
part = "assembly"; // [assembly, section, body, lid, cap, lid_with_cap, plate_lid_cap]

/* [Основные размеры, мм] */
ball_d          = 86;     // диаметр гладкой сферы (с рельефом ≈ ball_d + 2*relief_h)
wall            = 2.0;    // толщина стенки
split_z         = -6;     // высота разъёма относительно центра шара (<0 = ниже экватора)

/* [Основание (печать без поддержек)] */
base_d          = 28;     // диаметр плоского «пятачка» снизу
max_overhang    = 50;     // макс. нависание нижней части, ° от вертикали

/* [Байонет] */
clearance       = 0.25;   // радиальный зазор посадки (на сторону)
spigot_t        = 2.0;    // толщина стенки горловины корпуса
joint_extra     = 2.4;    // утолщение кромки крышки внутрь (под пазы)
joint_h         = 8;      // высота посадочного пояса крышки
lug_count       = 3;      // число выступов байонета
lug_w_deg       = 15;     // угловая ширина выступа
lug_depth       = 1.0;    // насколько выступ торчит наружу
lug_h           = 3.0;    // высота выступа (вкл. фаску 45° снизу)
lug_z0          = 2.5;    // нижний край выступа над плоскостью разъёма
lock_deg        = 30;     // угол поворота при закрывании
slot_clear_deg  = 1.5;    // угловой зазор в пазах (упор)
entry_clear_deg = 3.0;    // доп. зазор входных пазов — крышка легко находит вход
lead_in         = 1.2;    // заходная фаска 45° на кромке крышки, мм
detent          = true;   // щелчок-фиксатор в закрытом положении
detent_h        = 0.35;   // высота бугорка фиксатора (интерференция = detent_h - clearance): лёгкий щелчок
detent_w        = 1.4;    // ширина бугорка, мм

/* [Облегчение крышки] */
lid_hollow         = true;  // кольцевая выемка под куполом крышки (стенка 2 мм вместо сплошного конуса)
lid_inner_overhang = 50;    // макс. нависание потолка выемки, ° от вертикали (45–55)

/* [Шапочка и ушко] */
cap_seat_d      = 28;     // диаметр плоской площадки под шапочку
cap_d           = 25;     // диаметр шапочки
cap_flange_d    = 27.5;   // диаметр нижнего бортика
cap_h           = 9.5;    // высота шапочки
cap_flutes      = 16;     // число вертикальных канавок
tab_w           = 12;     // ширина ушка
tab_t           = 4.5;    // толщина ушка
tab_top_z       = 66;     // верх ушка (от центра шара) → общая высота ~110 мм
hole_d          = 5;      // отверстие для ленточки/крючка (каплевидное)
cap_fit         = 0.15;   // зазор паза шапочки по ушку

/* [Декор] */
relief_h        = 0.8;    // высота рельефа
relief_steps    = 4;      // ступени фаски рельефа (печать без нависаний)
flake_d_lid     = 19;     // снежинки на крышке
flake_d_body    = 21;     // снежинки на корпусе
star_d          = 10;     // звёзды
flake_arm_w     = 2.0;    // ширина луча снежинки (не тоньше 2 мм!)
n_flakes        = 6;      // снежинок в ряду
belts           = true;   // декоративные пояски у шва
belt_w          = 1.8;
belt_gap        = 3.5;    // расстояние пояска от шва

/* [Качество] */
$fn             = 96;
fn_relief       = 32;

// ---------------------------------------------------------------------
// Производные величины
// ---------------------------------------------------------------------
R    = ball_d / 2;
Ri   = R - wall;
eps  = 0.01;

function r_at(rad, z) = sqrt(max(0, rad*rad - z*z));

ro_s   = r_at(R,  split_z);        // внешний радиус на разъёме
ri_s   = r_at(Ri, split_z);        // внутренний радиус на разъёме
bore_r = ri_s - joint_extra;       // внутренний радиус кромки крышки
sp_ro  = bore_r - clearance;       // горловина корпуса, наружн. радиус
sp_ri  = sp_ro - spigot_t;         // горловина, внутр. радиус = отверстие
sp_h   = joint_h - 0.6;            // высота горловины
lug_ro = sp_ro + lug_depth;
grv_ro = lug_ro + clearance;       // радиус дна паза в крышке
lz1    = split_z + lug_z0;         // низ выступа
lz2    = lz1 + lug_h;              // верх выступа
grv_top= lz2 + clearance + lug_depth + clearance; // верх паза (с фаской)

// Низ шара: сфера до угла max_overhang, далее конус до base_d
th_sw   = 90 - max_overhang;                     // полярный угол от низа
z_sw    = -R * cos(th_sw);
r_sw    = R * sin(th_sw);
z_bot   = z_sw - (r_sw - base_d/2) / tan(max_overhang);

// Верх крышки
seat_z  = r_at(R, cap_seat_d/2);   // плоская площадка под шапочку
cone_apex_max = seat_z - 2.6;      // потолок внутренней полости

lug_angles = [for (i=[0:lug_count-1]) i*360/lug_count];

echo(str("Габарит: Ø", 2*(R+relief_h), " x H ", tab_top_z - z_bot, " мм"));
echo(str("Отверстие горловины: Ø", 2*sp_ri, " мм"));
echo(str("Низ z=", z_bot, "  площадка шапочки z=", seat_z));

// ---------------------------------------------------------------------
// Общие примитивы
// ---------------------------------------------------------------------
module outer_solid() {
    // сфера + конус-основание (тело вращения)
    rotate_extrude($fn=$fn)
        union() {
            intersection() {
                circle(r=R);
                translate([0, z_sw]) square([R+1, 2*R]);
            }
            polygon([[0, z_bot], [base_d/2, z_bot], [r_sw, z_sw], [0, z_sw]]);
        }
}

module zslab(z0, z1) { translate([-200,-200,z0]) cube([400,400,z1-z0]); }

// Проекция 2D-узора на сферу радиуса Rs (лучи из центра), высота h,
// направление: широта lat, долгота lon. Ступенчатая фаска 45°.
module on_sphere(lat, lon, Rs=R, h=relief_h) {
    r0 = Rs * 0.55;
    rotate([0, 0, lon]) rotate([0, 90 - lat, 0])
    for (i = [0 : relief_steps-1]) {
        ro = Rs + (i+1) * h / relief_steps;
        intersection() {
            difference() {
                sphere(r = ro, $fn = 2*fn_relief*2);
                sphere(r = Rs - 0.4, $fn = 2*fn_relief*2);
            }
            translate([0, 0, r0])
                linear_extrude(height = ro + 1 - r0, scale = (ro + 1) / r0)
                    scale(r0 / Rs)
                        offset(delta = -i * h / relief_steps)
                            children();
        }
    }
}

// --- 2D мотивы -------------------------------------------------------
module snowflake2d(d, w = flake_arm_w) {
    L = d/2;
    offset(r = 0.4, $fn = 12) offset(delta = -0.4)
    union() {
        circle(d = w*2.2, $fn = 6);
        for (a = [0:60:300]) rotate(a) {
            translate([0, -w/2]) square([L - w/2, w]);
            translate([L - w/2, 0]) circle(d = w, $fn = 16);
            // веточки: [позиция на луче, длина] — под 60°, не сливаются с соседями
            for (s = [-1, 1]) for (b = [[0.52, 0.30]])
                translate([L*b[0], 0]) rotate(s*50) {
                    translate([0, -w/2]) square([L*b[1], w]);
                    translate([L*b[1], 0]) circle(d = w, $fn = 16);
                }
        }
    }
}

module star2d(d, n = 5, k = 0.45) {
    offset(r = 0.3, $fn = 10) offset(delta = -0.3)
    polygon([for (i = [0 : 2*n-1])
        let(rr = (i % 2 == 0) ? d/2 : d/2*k, a = 90 + i*180/n)
        [rr*cos(a), rr*sin(a)]]);
}

// Поясок (кольцо с фасками 45°) на высоте zc
module belt(zc, w = belt_w, h = relief_h) {
    rm = r_at(R, zc);
    rotate_extrude($fn = $fn)
        polygon([[rm - 1.5, zc - w/2 - h - 1.5], [rm + h, zc - w/2],
                 [rm + h, zc + w/2], [rm - 1.5, zc + w/2 + h + 1.5]]);
}

// V-фаска по шву (шов выглядит как часть орнамента)
module seam_vgroove(c = 0.6) {
    rotate_extrude($fn = $fn)
        polygon([[ro_s - c, split_z], [ro_s + 2, split_z - c - 2],
                 [ro_s + 2, split_z + c + 2]]);
}

// ---------------------------------------------------------------------
// Декор
// ---------------------------------------------------------------------
module body_decor() {
    for (i = [0 : n_flakes-1]) {
        on_sphere(-27, i*360/n_flakes + 30) snowflake2d(flake_d_body);
        on_sphere(-29, i*360/n_flakes) star2d(star_d);
        on_sphere(-46, i*360/n_flakes + 30) star2d(star_d*0.8);
    }
    if (belts) {
        belt(split_z - belt_gap);
        belt(-R*sin(40));          // нижний поясок
    }
}

module lid_decor() {
    for (i = [0 : n_flakes-1]) {
        on_sphere(22, i*360/n_flakes) snowflake2d(flake_d_lid);
        on_sphere(25, i*360/n_flakes + 30) star2d(star_d*0.9);
        on_sphere(47, i*360/n_flakes + 30) star2d(star_d*0.75);
    }
    if (belts) {
        belt(split_z + belt_gap);
        belt(R*sin(37));           // верхний поясок
    }
}

// ---------------------------------------------------------------------
// Байонет
// ---------------------------------------------------------------------
module lug_profile() {
    polygon([[sp_ro - 0.5, lz1 - 0.5], [sp_ro, lz1], [lug_ro, lz1 + lug_depth],
             [lug_ro, lz2], [sp_ro - 0.5, lz2]]);
}

module lugs() {
    for (a = lug_angles) rotate([0, 0, a])
        rotate_extrude(angle = lug_w_deg, $fn = 360) lug_profile();
}

// профиль паза в крышке: низ — фаска под выступ, верх — фаска 45° (без поддержки)
module groove_profile() {
    c2 = clearance * 1.42;
    polygon([[bore_r - 0.3, lz1 + clearance - c2 - 0.3],
             [grv_ro, lz1 + lug_depth + clearance - c2],
             [grv_ro, lz2 + clearance],
             [bore_r, lz2 + clearance + (grv_ro - bore_r)],
             [bore_r - 0.3, lz2 + clearance + (grv_ro - bore_r)]]);
}
module entry_profile() {
    polygon([[bore_r - 0.3, split_z - 1], [grv_ro, split_z - 1],
             [grv_ro, lz2 + clearance],
             [bore_r, lz2 + clearance + (grv_ro - bore_r)],
             [bore_r - 0.3, lz2 + clearance + (grv_ro - bore_r)]]);
}

// В закрытом положении выступ корпуса с углом a находится в пазу крышки,
// вход которого смещён на -lock_deg.
module bayonet_slots() {
    for (a = lug_angles) {
        e0 = a - lock_deg - slot_clear_deg;
        rotate([0, 0, e0 - entry_clear_deg])
            rotate_extrude(angle = lug_w_deg + 2*slot_clear_deg + 2*entry_clear_deg, $fn = 360)
                entry_profile();
        rotate([0, 0, e0])
            rotate_extrude(angle = lock_deg + lug_w_deg + 2*slot_clear_deg, $fn = 360)
                groove_profile();
    }
}

module detent_bumps() {
    if (detent)
        for (a = lug_angles) {
            // бугорок сразу «за» выступом в закрытом положении
            ang = a - slot_clear_deg - (detent_w/2 + 0.3) / grv_ro * 180/PI;
            rotate([0, 0, ang])
                translate([grv_ro + 0.2, 0, lz1 + lug_depth + 0.2])
                    linear_extrude(height = lz2 - lz1 - lug_depth - 0.2)
                        polygon([[0, -detent_w/2], [-(detent_h + 0.2), 0], [0, detent_w/2]]);
        }
}

// ---------------------------------------------------------------------
// ДЕТАЛЬ 1: корпус
// ---------------------------------------------------------------------
module body() {
    difference() {
        union() {
            difference() {
                intersection() { outer_solid(); zslab(z_bot - 1, split_z); }
                sphere(r = Ri);
            }
            // внутренний буртик под горловину, снизу фаска 45°
            intersection() {
                outer_solid();
                rotate_extrude($fn = $fn)
                    polygon([[sp_ri, split_z], [sp_ri, split_z - 1],
                             [sp_ri + 9, split_z - 10], [R + 12, split_z - 10], [R + 12, split_z]]);
            }
            // горловина
            rotate_extrude($fn = $fn)
                polygon([[sp_ri, split_z - eps], [sp_ro, split_z - eps],
                         [sp_ro, split_z + sp_h - 0.5], [sp_ro - 0.5, split_z + sp_h],
                         [sp_ri, split_z + sp_h]]);
            lugs();
            intersection() { body_decor(); zslab(z_bot + 2, split_z - 0.8); }
        }
        seam_vgroove();
        // фаска против «слоновьей ноги» на основании
        rotate_extrude($fn = $fn)
            polygon([[base_d/2 - 0.5, z_bot - 1], [base_d/2 + 2, z_bot - 1],
                     [base_d/2 + 2, z_bot + 0.5 + 1.5]]);
    }
}

// ---------------------------------------------------------------------
// ДЕТАЛЬ 2: крышка
// ---------------------------------------------------------------------
module lid_cavity() {
    zb = split_z + joint_h;          // верх посадочного пояса
    c  = zb + bore_r;                // центральный конус 45°: z = c - r
    // кольцевая выемка под куполом: потолок = сфера до нависания lid_inner_overhang,
    // выше — конус 45°, расширяющийся вверх (z = r + k)
    z_ov = Ri * sin(lid_inner_overhang);
    k    = z_ov - Ri * cos(lid_inner_overhang);
    union() {
        translate([0, 0, split_z - 1]) cylinder(r = bore_r, h = joint_h + 1 + eps);
        rotate_extrude($fn = $fn)
        intersection() {
            circle(r = Ri);
            translate([0, zb - eps]) square([Ri + 1, cone_apex_max - zb + eps]);
            union() {
                polygon([[0, zb - 1], [c - zb + 1, zb - 1], [0, c]]);
                if (lid_hollow)
                    polygon([[0, zb - 1], [Ri + 1, zb - 1], [Ri + 1, Ri + 1 + k], [0, k]]);
            }
        }
    }
}

module hanger_tab() {
    // плоское ушко с каплевидным отверстием (верх отверстия 45° — без поддержки)
    hz = tab_top_z - tab_w/2;
    rotate([90, 0, 0])
    linear_extrude(height = tab_t, center = true)
    difference() {
        hull() {
            translate([-tab_w/2, seat_z - 2]) square([tab_w, 1]);
            translate([0, hz]) circle(d = tab_w, $fn = 48);
        }
        translate([0, hz]) {
            circle(d = hole_d, $fn = 32);
            rotate(45) square(hole_d/2);
        }
    }
}

module lid_shell() {
    difference() {
        union() {
            intersection() { outer_solid(); zslab(split_z, seat_z); }
            intersection() { lid_decor(); zslab(split_z + 0.8, seat_z - 1.5); }
            hanger_tab();
        }
        lid_cavity();
        bayonet_slots();
        seam_vgroove();
        // заходная фаска на кромке: крышка сама центрируется на горловине
        rotate_extrude($fn = $fn)
            polygon([[bore_r - 0.01, split_z - 1], [bore_r + lead_in + 1, split_z - 1],
                     [bore_r - 0.01, split_z + lead_in]]);
    }
    intersection() {
        detent_bumps();
        // бугорок только внутри паза
        rotate_extrude($fn = $fn) polygon([[bore_r, lz1], [grv_ro + 1, lz1], [grv_ro + 1, lz2], [bore_r, lz2]]);
    }
}

module lid() { lid_shell(); }

// ---------------------------------------------------------------------
// ДЕТАЛЬ 3: шапочка (надевается на ушко сверху)
// ---------------------------------------------------------------------
module cap_solid() {
    fl = 1.6;
    rotate_extrude($fn = $fn)
        polygon([[0, 0], [cap_flange_d/2, 0], [cap_flange_d/2, fl],
                 [cap_d/2, fl + (cap_flange_d - cap_d)/2],
                 [cap_d/2, cap_h - 3], [cap_d/2 - 3.5, cap_h], [0, cap_h]]);
}

module cap() {
    fl = 1.6;
    difference() {
        cap_solid();
        // вертикальные канавки (рифление)
        for (i = [0 : cap_flutes-1]) rotate([0, 0, i*360/cap_flutes])
            translate([cap_d/2 + 0.35, 0, fl + 2.2])
                cylinder(r = 1.1, h = cap_h - fl - 2.2 - 3 + 1.0, $fn = 16);
        // кольцевая бусина-канавка
        translate([0, 0, fl + 1.3])
            rotate_extrude($fn = $fn) translate([cap_d/2 + 0.3, 0]) circle(r = 0.6, $fn = 12);
        // паз под ушко
        translate([0, 0, cap_h/2])
            cube([tab_w + 2*cap_fit, tab_t + 2*cap_fit, cap_h + 2], center = true);
        // фаска входа паза снизу
        translate([0, 0, -eps]) linear_extrude(height = 0.6, scale = [ (tab_w+2*cap_fit)/(tab_w+2*cap_fit+1.2), (tab_t+2*cap_fit)/(tab_t+2*cap_fit+1.2) ])
            square([tab_w + 2*cap_fit + 1.2, tab_t + 2*cap_fit + 1.2], center = true);
    }
}

// ---------------------------------------------------------------------
// Вывод
// ---------------------------------------------------------------------
module place_cap() { translate([0, 0, seat_z]) children(); }

if (part == "body")              translate([0, 0, -z_bot]) body();
else if (part == "lid")          translate([0, 0, -split_z]) lid();
else if (part == "cap")          cap();
else if (part == "lid_with_cap") translate([0, 0, -split_z]) union() { lid(); translate([0, 0, -0.3]) place_cap() cap(); }  // -0.3: сплавить с крышкой
else if (part == "plate_lid_cap") {  // крышка + шапочка на одном столе 180x180
    translate([-20, 0, -split_z]) lid();
    translate([ 52, 0, 0]) cap();
}
else if (part == "section") {
    difference() {
        union() {
            color("firebrick") body();
            color("ivory") lid();
            color("gold") place_cap() cap();
        }
        translate([0, -200, -200]) cube(400);
    }
}
else if (part == "assembly") {
    color("firebrick") body();
    color("ivory") lid();
    color("gold") place_cap() cap();
}
