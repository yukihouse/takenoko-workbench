// =============================================================
// clearance-test — はめ合いクリアランス実測用テストピース
// =============================================================
// 穴プレート1枚と、つまみ付きの丸ピン6本のセット。
// ピンはすべて同じ直径（pin_d）。変わるのは穴の直径だけ。
// 穴の直径 = pin_d + 2 * クリアランス（クリアランスは「片側」の隙間）。
// 刻印はクリアランスの mm 値（.15 = 0.15mm）。
// プレートの穴の下と、各ピンのつまみに同じ値が彫ってある（ピンの刻印はセットの目印）。
//
// 印刷の向き: すべて刻印面を上にして置く（プレートは平らに、ピンは立てた向き）。
//   穴とピンを同じ縦向きで印刷するので、実際の部品で多い
//   「縦向きの穴・軸」のはめ合いをそのまま測れる。サポート不要。
//
// @parts: all plate pins
// =============================================================

use <../../lib/shapes.scad>

// ---------- パラメータ ----------

// 書き出す部品: "all"（全部並べる） / "plate"（穴プレートのみ） / "pins"（ピンのみ）
part = "all";

// 試すクリアランス（片側, mm）。6個を 3列×2行 に並べる
// v1 [0.15〜0.5] では 0.15 でもスッと入ったので、v2 は狭い側を細かく試す
clearances = [0.0, 0.04, 0.08, 0.1, 0.12, 0.15];

// ピンの直径（呼び寸法, mm）。M3〜M5 程度の軸を想定した太さ
pin_d = 5;

// 穴プレートの厚さ (mm)。はまり具合を確かめられる最小限の深さ
plate_t = 3;

// プレート上の1マスの大きさ [X, Y] (mm)。穴1個＋刻印1つ分
cell = [12, 13];

// プレートの列数
cols = 3;

// プレート外周の余白 (mm)
plate_margin = 1.5;

// プレートの角の丸め半径 (mm)
plate_r = 2;

// ピンのつまみ（板状の土台）の寸法 [X, Y, 厚さ] (mm)
tab_size = [15, 8, 2];

// ピンの長さ（つまみ上面から, mm）。プレートを貫通して 1mm 出る長さ
pin_len = plate_t + 1;

// ピン先端の面取り (mm)。差し込みやすくするため
pin_tip_chamfer = 0.3;

// 底面外周・穴の入口の面取り（エレファントフット対策, mm）
bottom_chamfer = 0.4;

// 刻印（彫り込み）の深さ (mm)。積層 0.2mm で 3 層分
label_depth = 0.6;

// 刻印の文字の高さ (mm)。0.4mm ノズルで読める最小程度
label_size = 3.5;

// 刻印のフォント（OpenSCAD 同梱の Liberation Sans を使う）
label_font = "Liberation Sans:style=Bold";

// 部品どうしの間隔 (mm)
gap = 3;

// 穴とピンの分割数。64 なら多角形の誤差は半径方向 0.003mm 程度で無視できる
$fn = 64;

// ---------- 計算値 ----------

rows = ceil(len(clearances) / cols);
plate_size = [cols * cell[0] + 2 * plate_margin, rows * cell[1] + 2 * plate_margin, plate_t];

// クリアランス値 → 刻印の文字列（0.15 → ".15", 0.04 → ".04", 0 → ".00"）
function label_of(c) =
    let(n = round(c * 100))
    assert(n < 100, "clearance-test: 刻印は 1mm 未満の値のみ対応")
    str(".", n < 10 ? "0" : "", n);

// i 番目のマスの中心（プレートの左下が原点。上の行から順に並べる）
function cell_center(i) = [
    plate_margin + (i % cols + 0.5) * cell[0],
    plate_margin + (rows - 1 - floor(i / cols) + 0.5) * cell[1]
];

// ---------- 形状 ----------

module engraved_label(txt, top_z) {
    translate([0, 0, top_z - label_depth])
        linear_extrude(label_depth + 0.01)
            text(txt, size = label_size, font = label_font,
                 halign = "center", valign = "center");
}

module plate() {
    difference() {
        rounded_box(plate_size, r = plate_r, bottom_chamfer = bottom_chamfer);
        for (i = [0 : len(clearances) - 1]) {
            c = clearances[i];
            hole_d = pin_d + 2 * c;
            p = cell_center(i);
            // 穴（マスの上寄り）
            translate([p[0], p[1] + 2.5, 0]) {
                translate([0, 0, -0.01]) cylinder(h = plate_t + 0.02, d = hole_d);
                hole_bottom_chamfer(hole_d, bottom_chamfer);
            }
            // 刻印（穴の下）
            translate([p[0], p[1] - 3.8, 0]) engraved_label(label_of(c), plate_t);
        }
    }
}

module pin(c) {
    pin_x = tab_size[1] / 2;  // ピンの中心はつまみの左端寄り
    difference() {
        chamfered_cube(tab_size, bottom_chamfer = bottom_chamfer);
        translate([(pin_x + pin_d / 2 + tab_size[0]) / 2, tab_size[1] / 2, 0])
            engraved_label(label_of(c), tab_size[2]);
    }
    translate([pin_x, tab_size[1] / 2, tab_size[2]])
        chamfered_cylinder(h = pin_len, d = pin_d, top_chamfer = pin_tip_chamfer);
}

// ピン6本を 2列 に並べる
module pins() {
    per_col = ceil(len(clearances) / 2);
    for (i = [0 : len(clearances) - 1])
        translate([floor(i / per_col) * (tab_size[0] + gap),
                   (per_col - 1 - i % per_col) * (tab_size[1] + gap), 0])
            pin(clearances[i]);
}

// ---------- 出力 ----------

if (part == "all") {
    plate();
    translate([plate_size[0] + gap, 0, 0]) pins();
} else if (part == "plate") {
    plate();
} else if (part == "pins") {
    pins();
}
