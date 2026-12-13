// =============================================================
// tests/lib_test.scad — lib/ の関数・モジュールのテスト
// =============================================================
// 実行: scripts/check.sh（このファイルを描画して ERROR/WARNING が出なければ合格）
// lib の寸法表やモジュールを変えたら、ここに確認を追加する。
// =============================================================

use <../lib/screws.scad>
use <../lib/shapes.scad>

// ---------- screws.scad の寸法表 ----------
// [呼び径, 通し穴径, 皿頭径, ナット二面幅, ナット厚]
expected = [
    [2.0, 2.4, 3.8, 4.0, 1.6],
    [2.5, 2.9, 4.7, 5.0, 2.0],
    [3.0, 3.4, 5.5, 5.5, 2.4],
];
for (e = expected) {
    s = e[0];
    assert(screw_clear_d(s) == e[1], str("M", s, " 通し穴径"));
    assert(screw_head_d(s)  == e[2], str("M", s, " 皿頭径"));
    assert(nut_af(s)        == e[3], str("M", s, " ナット二面幅"));
    assert(nut_h(s)         == e[4], str("M", s, " ナット厚"));
    // 通し穴はネジ径より大きく、ナットの二面幅より小さいこと
    assert(screw_clear_d(s) > s && screw_clear_d(s) < nut_af(s), str("M", s, " 穴径の大小関係"));
}

// ---------- 全モジュールが描画できること ----------
// （このファイルは描画結果も STL 検査にかけるので、閉じた立体になる組み合わせにする）
$fn = 32;
difference() {
    chamfered_cube([60, 14, 5], bottom_chamfer = 0.4, top_chamfer = 0.4);
    for (i = [0 : 2]) {
        s = expected[i][0];
        translate([8 + i * 14, 7, 0]) {
            countersunk_hole(s, h = 5);
            nut_trap(s, slot = (i == 2) ? 10 : 0);
        }
    }
    translate([52, 7, 0]) {
        screw_hole(3, h = 5);
        hole_bottom_chamfer(screw_clear_d(3));
    }
}
translate([0, 20, 0]) rounded_tray([30, 20, 10], r = 3);
translate([35, 20, 0]) rounded_box([20, 20, 5], r = 2, bottom_chamfer = 0.4);
translate([65, 30, 0]) chamfered_cylinder(h = 6, d = 8, bottom_chamfer = 0.4, top_chamfer = 0.4);
