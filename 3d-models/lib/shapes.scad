// =============================================================
// lib/shapes.scad — 角丸の箱・面取りなどの基本形状
// =============================================================
// 読み込み方（プロジェクトの .scad から）:
//   use <../../lib/shapes.scad>
//
// すべて単位は mm。原点は特記なき限り「底面の左手前の角」(center=false)。
// 底面の面取り (bottom_chamfer) はエレファントフット対策用。
// PETG では 0.3〜0.5mm を目安に指定する。
// =============================================================

_EPS = 0.01;

// -------------------------------------------------------------
// rounded_square_2d(size, r)
//   2D の角丸長方形。r=0 なら普通の長方形。
//   size = [x, y]、原点は左下の角。
// -------------------------------------------------------------
module rounded_square_2d(size, r = 0) {
    if (r <= 0) {
        square(size);
    } else {
        translate([r, r]) offset(r = r) square([size[0] - 2 * r, size[1] - 2 * r]);
    }
}

// -------------------------------------------------------------
// rounded_box(size, r=1, bottom_chamfer=0, top_chamfer=0, center=false)
//   縦の4辺を半径 r で丸めた直方体（中身の詰まった塊）。
//   底面・上面の外周を 45° で面取りできる。
//   例: rounded_box([40, 30, 10], r = 3, bottom_chamfer = 0.4);
// -------------------------------------------------------------
module rounded_box(size, r = 1, bottom_chamfer = 0, top_chamfer = 0, center = false) {
    assert(bottom_chamfer + top_chamfer < size[2], "rounded_box: 面取りの合計が高さを超えています");
    translate(center ? -size / 2 : [0, 0, 0])
    hull() {
        // 底面（面取り分だけ内側に縮めた輪郭）
        linear_extrude(_EPS)
            offset(delta = -bottom_chamfer) rounded_square_2d([size[0], size[1]], r);
        // 側面の本体
        translate([0, 0, bottom_chamfer])
            linear_extrude(size[2] - bottom_chamfer - top_chamfer)
                rounded_square_2d([size[0], size[1]], r);
        // 上面
        translate([0, 0, size[2] - _EPS])
            linear_extrude(_EPS)
                offset(delta = -top_chamfer) rounded_square_2d([size[0], size[1]], r);
    }
}

// -------------------------------------------------------------
// chamfered_cube(size, bottom_chamfer=0, top_chamfer=0, center=false)
//   角の丸めなしで、底面・上面外周だけ面取りした直方体。
//   例: chamfered_cube([20, 10, 3], bottom_chamfer = 0.4);
// -------------------------------------------------------------
module chamfered_cube(size, bottom_chamfer = 0, top_chamfer = 0, center = false) {
    rounded_box(size, r = 0, bottom_chamfer = bottom_chamfer,
                top_chamfer = top_chamfer, center = center);
}

// -------------------------------------------------------------
// rounded_tray(size, r=3, wall=1.6, floor=1.2, bottom_chamfer=0.4)
//   上が開いた角丸の箱（容器）。size は外寸。
//   内側の角半径は r - wall（最小 0）。
//   例: rounded_tray([60, 40, 25], r = 4, wall = 1.6, floor = 1.2);
// -------------------------------------------------------------
module rounded_tray(size, r = 3, wall = 1.6, floor = 1.2, bottom_chamfer = 0.4) {
    assert(wall >= 1.2, "rounded_tray: 肉厚は 1.2mm 以上にしてください");
    difference() {
        rounded_box(size, r = r, bottom_chamfer = bottom_chamfer);
        translate([wall, wall, floor])
            rounded_box([size[0] - 2 * wall, size[1] - 2 * wall, size[2]],
                        r = max(r - wall, 0));
    }
}

// -------------------------------------------------------------
// chamfered_cylinder(h, d, bottom_chamfer=0, top_chamfer=0, center=false)
//   底面・上面の縁を 45° で面取りした円柱。
//   ピンの先端（差し込みやすくする）や、底面のエレファントフット対策に。
//   $fn は呼び出し側で指定する。
//   例: chamfered_cylinder(h = 5, d = 4, top_chamfer = 0.3, $fn = 48);
// -------------------------------------------------------------
module chamfered_cylinder(h, d, bottom_chamfer = 0, top_chamfer = 0, center = false) {
    r = d / 2;
    translate([0, 0, center ? -h / 2 : 0])
    rotate_extrude()
        polygon([
            [0, 0],
            [r - bottom_chamfer, 0],
            [r, bottom_chamfer],
            [r, h - top_chamfer],
            [r - top_chamfer, h],
            [0, h]
        ]);
}

// -------------------------------------------------------------
// hole_bottom_chamfer(d, chamfer=0.4)
//   ベッド面（z=0）から開いている穴の入口を広げる、引き算用の形状。
//   1層目が内側にはみ出して穴が狭くなる（エレファントフット）のを防ぐ。
//   例: difference() { plate(); translate([x, y, 0]) hole_bottom_chamfer(5.5); }
// -------------------------------------------------------------
module hole_bottom_chamfer(d, chamfer = 0.4) {
    translate([0, 0, -_EPS])
        cylinder(h = chamfer + _EPS, d1 = d + 2 * chamfer + 2 * _EPS, d2 = d);
}
