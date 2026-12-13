// =============================================================
// lib/screws.scad — M2 / M2.5 / M3 ネジ用の穴（引き算用の形状）
// =============================================================
// 読み込み方:
//   use <../../lib/screws.scad>
//
// ここのモジュールはすべて「穴の形」を返す。difference() の2番目以降に置く。
//   difference() {
//       cube([20, 20, 5]);
//       translate([10, 10, 0]) screw_hole(3, h = 5);          // M3 通し穴
//       translate([10, 10, 0]) nut_trap(3, depth = 2.4);       // 底面から M3 ナット
//   }
//
// 穴はすべて z=0 から +Z 方向に伸びる（底面 = ベッド面を想定）。
// clearance は「片側」の隙間。プロジェクトの clearance 変数を渡すこと。
// ネジ穴・ナット穴は縦向き（Z軸方向）で印刷する前提の寸法。
// =============================================================

_EPS = 0.01;

// 寸法表（mm）
//   [呼び径, 通し穴径(中), 皿頭径(ISO 7046), ナット二面幅(ISO 4032), ナット厚]
SCREW_TABLE = [
    [2.0, 2.4, 3.8, 4.0, 1.6],
    [2.5, 2.9, 4.7, 5.0, 2.0],
    [3.0, 3.4, 5.5, 5.5, 2.4],
];

// size (2, 2.5, 3) に対応する行を返す
function screw_spec(size) =
    let(i = search([size], SCREW_TABLE)[0])
    assert(i != [] && i != undef, str("screws.scad: 未対応のサイズ M", size))
    SCREW_TABLE[i];

function screw_clear_d(size) = screw_spec(size)[1];   // 通し穴径
function screw_head_d(size)  = screw_spec(size)[2];   // 皿頭径
function nut_af(size)        = screw_spec(size)[3];   // ナット二面幅
function nut_h(size)         = screw_spec(size)[4];   // ナット厚

// -------------------------------------------------------------
// screw_hole(size, h, clearance=0)
//   ネジの通し穴。直径 = 通し穴径 + 2*clearance。
//   通し穴径の表の値にすでに余裕があるので、clearance は通常 0 でよい。
//   例: screw_hole(2.5, h = 4);
// -------------------------------------------------------------
module screw_hole(size, h, clearance = 0, $fn = 32) {
    translate([0, 0, -_EPS])
        cylinder(h = h + 2 * _EPS, d = screw_clear_d(size) + 2 * clearance);
}

// -------------------------------------------------------------
// countersunk_hole(size, h, clearance=0, extra=0.2)
//   皿ネジ用の穴（90°）。皿の部分は z=h（上面）側に作られる。
//   extra: 頭を少し沈めるための追加深さ。
//   例: countersunk_hole(3, h = 4);   // 厚さ4mmの板の上面から M3 皿ネジ
//   ※ ベッド面側に皿を作りたい場合は mirror([0,0,1]) などで反転して使う。
//      その場合、皿の円錐はオーバーハング45°ちょうどになる。
// -------------------------------------------------------------
module countersunk_hole(size, h, clearance = 0, extra = 0.2, $fn = 32) {
    d  = screw_clear_d(size) + 2 * clearance;
    dk = screw_head_d(size) + 2 * clearance;
    depth = (dk - d) / 2;  // 90° の皿の深さ
    screw_hole(size, h, clearance);
    translate([0, 0, h - depth - extra])
        cylinder(h = depth + _EPS, d1 = d, d2 = dk + 2 * _EPS);
    translate([0, 0, h - extra])
        cylinder(h = extra + _EPS, d = dk + 2 * _EPS);
}

// -------------------------------------------------------------
// nut_trap(size, depth=undef, clearance=0.15, slot=0)
//   六角ナットをはめる穴。z=0 から depth の深さ。
//   depth 省略時はナット厚 + 0.2。
//   slot > 0 にすると +X 方向にその長さの差し込み溝を伸ばす（横からナットを入れる用）。
//   例: nut_trap(3);                 // 底面から M3 ナットを押し込む
//       nut_trap(3, slot = 10);      // 横から M3 ナットを差し込む溝
// -------------------------------------------------------------
module nut_trap(size, depth = undef, clearance = 0.15, slot = 0) {
    af = nut_af(size) + 2 * clearance;          // 二面幅
    d_corner = af / cos(30);                     // 対角幅（$fn=6 の外接円径）
    dep = is_undef(depth) ? nut_h(size) + 0.2 : depth;
    translate([0, 0, -_EPS]) {
        rotate([0, 0, 30]) cylinder(h = dep + _EPS, d = d_corner, $fn = 6);
        if (slot > 0)
            translate([0, -af / 2, 0]) cube([slot, af, dep + _EPS]);
    }
}
