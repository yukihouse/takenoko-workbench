// =============================================================
// <プロジェクト名> — <何に使う部品か一行で>
// =============================================================
// 印刷の向き: <どの面をベッドに置くか>（README の「印刷設定」も更新）
//
// サポートが必要な形状にした場合だけ、次の行を「// @supports: <理由>」として有効にする
// （scripts/check.sh が 45° 超のオーバーハングを NG にしなくなる。README の「サポート」欄にも書く）。
// supports: <なぜサポートが必要か>
//
// 書き出し: scripts/export.sh <プロジェクト名>
// 部品ごとに分けて書き出したい場合は、下の @parts 行に part の値を
// 空白区切りで並べる（例: "// @parts: all body lid"）。
// @parts: all
// =============================================================

use <../../lib/shapes.scad>
use <../../lib/screws.scad>

// ---------- パラメータ（調整する寸法はすべてここ） ----------

// 書き出す部品（"all" = 全部品を印刷時の配置で並べる）
part = "all";

// はめ合いのクリアランス（片側, mm）。PETG 実測: 0=圧入, 0.04=ぴったり回る, 0.1=標準, 0.15=スライド
// （用途別の値と注意点は CLAUDE.md の表を参照）
clearance = 0.1;

// 底面外周の面取り（エレファントフット対策, mm）
bottom_chamfer = 0.4;

// 本体の外寸 [幅X, 奥行Y, 高さZ] (mm)
body_size = [40, 30, 15];

// 外周の角の丸め半径 (mm)
corner_r = 3;

// 壁の厚さ (mm)。1.2mm 以上（ノズル 0.4mm × 3周）
wall = 1.6;

// 底板の厚さ (mm)
floor_t = 1.2;

// 取付ネジの呼び径（2, 2.5, 3 のいずれか）
screw_size = 3;

// 曲面の分割数。小さい穴は 32〜48、大きい曲面は 64〜96 程度で十分
$fn = 48;

// ---------- 形状 ----------

module body() {
    difference() {
        rounded_tray(body_size, r = corner_r, wall = wall, floor = floor_t,
                     bottom_chamfer = bottom_chamfer);
        // 底面中央にネジの通し穴（ベッド側の入口は面取り）
        translate([body_size[0] / 2, body_size[1] / 2, 0]) {
            screw_hole(screw_size, h = floor_t);
            hole_bottom_chamfer(screw_clear_d(screw_size), bottom_chamfer);
        }
    }
}

// ---------- 出力 ----------

if (part == "all" || part == "body") body();
