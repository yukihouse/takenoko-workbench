// =============================================================
// takenoko-stack — 段重ねタケノコ（皮を一段ずつ積み上げる置物）
// =============================================================
// 根元・皮3段・穂先の 5 部品。各段の上面の「差し込み口（筒）」に、
// 次の段の底の「受け穴」をかぶせて積む。丸いはめ合いなので、
// 段ごとに回して皮の先（葉の形の盛り上がり）の向きを好きに変えられる。
//
// 各段は中空の筒（根元だけ底あり）。皮の裾は下の段より lip だけ外に張り出し、
// 皮が重なって見えるようにしている。
//
// 印刷の向き: 全部品とも、積んだ時と同じ向き（底面をベッド、上を上）。
//   外側は上に行くほど細くなり、内側の天井・受け穴の段差は 45° 以下なので
//   サポート不要。はめ合い（受け穴・差し込み口）は縦向きで刷られる。
//
// @parts: all base ring1 ring2 ring3 tip
// =============================================================

// ---------- パラメータ（調整する寸法はすべてここ） ----------

// 書き出す部品: "all"（全部品を並べる） / "base" / "ring1" / "ring2" / "ring3" / "tip"
//   / "stack"（積んだ状態の確認用。印刷用ではない）
part = "all";

// はめ合いのクリアランス（片側, mm）。外して回したいので「スライド」0.15 に、
// 径が大きい（約 40mm）分の 0.05 を足した値から始める（CLAUDE.md の注意書き）
clearance = 0.2;

// タケノコ全体の高さ (mm)。各段の高さ seg_h の合計と一致させる
total_h = 110;

// 各段の高さ (mm)。[根元, 皮1, 皮2, 皮3, 穂先] の順（下から）
seg_h = [24, 22, 20, 18, 26];

// 根元（いちばん太い所）の半径 (mm)。皮の裾の張り出しは含まない
base_r = 28;

// 輪郭のふくらみ。半径 = base_r × (1 − (高さ/全高)^profile_p)。
// 1 で直線の円すい、大きいほど肩が張ってずんぐりする。2 以下にする（穂先の内側が 45° を超えないように）
profile_p = 1.8;

// 皮の裾が、下の段の上端より外へ張り出す量 (mm)。皮が重なって見える段差
lip = 3.0;

// 皮の先（葉の形の盛り上がり）の厚さ (mm)
flap_t = 1.6;

// 皮の先の幅（段の底の直径に対する割合）
flap_w_ratio = 0.9;

// 皮の先の高さ（段の高さに対する割合）。1 未満にする（上の段とぶつからないように）
flap_h_ratio = 0.85;

// 皮の先のとがり具合。1 で三角、小さいほど丸くふくらんでから先がとがる
flap_shape = 0.6;

// 段の上面の肩（差し込み口の外側に残る平らな部分）の幅 (mm)。上の段がここに乗る
shoulder = 1.6;

// 差し込み口（筒）の肉厚 (mm)。1.2 以上
spigot_wall = 1.6;

// 差し込み口の高さ (mm)
spigot_h = 4;

// 差し込み口の上端の面取り (mm)。かぶせやすくするため
spigot_chamfer = 0.4;

// 受け穴の深さの余裕 (mm)。上の段が差し込み口の上端ではなく肩で止まるように
socket_extra = 0.4;

// 根元の底板の厚さ (mm)
floor_t = 1.6;

// 底面外周・受け穴の入口の面取り（エレファントフット対策, mm）
bottom_chamfer = 0.4;

// 根元の底の面取り (mm)。大きめにして丸みのある見た目にする
base_chamfer = 1.5;

// 根元の「根の跡」のくぼみ。直径 (mm)・段数・1段あたりの数・いちばん下の段の高さ (mm)・段の間隔 (mm)
root_dimple_d = 2.4;
root_rows = 2;
root_count = 18;
root_z0 = 4;
root_pitch = 3.6;

// 部品どうしの間隔（並べて書き出す時, mm）
gap = 4;

// 輪郭の縦方向の分割数（1段あたり）
profile_steps = 24;

// 回転方向の分割数。見た目だけの大きな曲面なので 96
$fn = 96;

// ---------- 計算値 ----------

n_seg = len(seg_h);

function sum_to(v, n) = n <= 0 ? 0 : v[n - 1] + sum_to(v, n - 1);

// 段 i の下端・上端の高さ（全体での z）
function z_bot(i) = sum_to(seg_h, i);
function z_top(i) = sum_to(seg_h, i + 1);

// 輪郭（皮の張り出しを除いた芯の半径）
function core_r(z) = base_r * (1 - pow(min(max(z / total_h, 0), 1), profile_p));

// 段 i の外側の半径。裾で lip だけ張り出し、上端で芯の半径に戻る
function sheath_r(i, z) =
    core_r(z) + lip * pow(1 - (z - z_bot(i)) / seg_h[i], 2);

// 中空部（内側）の半径 = 芯の半径 − 壁の厚さ。差し込み口の内径とそろえる
core_wall = shoulder + spigot_wall;
function bore_r(z) = core_r(z) - core_wall;

// 段 i の上の差し込み口の外半径と、段 i の受け穴（段 i-1 の差し込み口用）の半径
function spigot_r(i) = core_r(z_top(i)) - shoulder;
function socket_r(i) = spigot_r(i - 1) + clearance;
socket_d = spigot_h + socket_extra;

// 並べる時の各部品の外径（皮の先の厚みを含む）
function part_d(i) = 2 * (sheath_r(i, z_bot(i)) + flap_t);

// ---------- 寸法の確認 ----------

assert(abs(sum_to(seg_h, n_seg) - total_h) < 0.001, "seg_h の合計を total_h と一致させてください");
assert(n_seg == 5, "部品名（base ring1 ring2 ring3 tip）に合わせて seg_h は 5 段にしてください");
assert(profile_p >= 1 && profile_p <= 2, "profile_p は 1〜2（穂先の内側を 45° 以内にするため）");
assert(spigot_wall >= 1.2, "差し込み口の肉厚は 1.2mm 以上");
assert(flap_h_ratio < 1, "flap_h_ratio は 1 未満");
for (i = [1 : n_seg - 1]) {
    // 受け穴のまわりの壁（受け穴の一番上の高さで最も薄くなる）
    w = sheath_r(i, z_bot(i) + socket_d) - socket_r(i);
    assert(w >= 1.2, str("段 ", i, " の受け穴まわりの肉厚が 1.2mm 未満: ", w));
    // 受け穴から上の中空部へ 45° で絞れること
    assert(socket_r(i) > bore_r(z_bot(i) + socket_d), str("段 ", i, " の受け穴が中空部より細い"));
}
for (i = [0 : n_seg - 2])
    assert(spigot_r(i) - spigot_wall >= 3, str("段 ", i, " の差し込み口が細すぎる"));

// ---------- 形状 ----------

// 段 i の断面（r, ローカル z）。rotate_extrude で回して本体にする
function seg_outer_pts(i, bc) =
    let(z0 = z_bot(i), h = seg_h[i])
    concat(
        [[sheath_r(i, z0) - bc, 0]],
        [for (k = [0 : profile_steps])
            let(lz = bc + (h - bc) * k / profile_steps)
            [sheath_r(i, z0 + lz), lz]]
    );

// 差し込み口（上の段へ）: 外側を上がって内側へ
function spigot_pts(i) =
    let(h = seg_h[i], r = spigot_r(i))
    [[r, h], [r, h + spigot_h - spigot_chamfer], [r - spigot_chamfer, h + spigot_h],
     [r - spigot_wall, h + spigot_h]];

// 中空部の内壁（上から下へ）。z は z_from〜z_to（ローカル）
function bore_pts(i, lz_from, lz_to) =
    [for (k = [0 : profile_steps])
        let(lz = lz_to - (lz_to - lz_from) * k / profile_steps)
        [bore_r(z_bot(i) + lz), lz]];

// 受け穴（下の段の差し込み口がはまる）: 中空部から 45° で広がり、入口を面取り
function socket_pts(i) =
    let(sr = socket_r(i))
    [[sr, socket_d], [sr, bottom_chamfer], [sr + bottom_chamfer, 0]];
function socket_top(i) = socket_d + (socket_r(i) - bore_r(z_bot(i) + socket_d));

module segment_body(i) {
    h = seg_h[i];
    is_base = (i == 0);
    is_tip = (i == n_seg - 1);
    bc = is_base ? base_chamfer : bottom_chamfer;
    outer = seg_outer_pts(i, bc);
    if (is_base) {
        // 根元: 底板あり、上に差し込み口
        rotate_extrude() polygon(concat(
            [[0, 0]], outer, spigot_pts(i),
            bore_pts(i, floor_t, h), [[0, floor_t]]));
    } else if (is_tip) {
        // 穂先: 上はとがって閉じる。中空部は半径 1mm まで上げ、天井は 45°
        lz_close = tip_close_z(i);
        rotate_extrude() polygon(concat(
            [[socket_r(i) + bottom_chamfer, 0]], outer,
            [[0, h], [0, lz_close + bore_r(z_bot(i) + lz_close)]],
            bore_pts(i, socket_top(i), lz_close),
            socket_pts(i)));
    } else {
        rotate_extrude() polygon(concat(
            [[socket_r(i) + bottom_chamfer, 0]], outer, spigot_pts(i),
            bore_pts(i, socket_top(i), h),
            socket_pts(i)));
    }
}

// 穂先の中空部を止める高さ（ローカル z）: 中空部の半径が 1mm になる所
function tip_close_z(i) =
    let(z0 = z_bot(i),
        zs = [for (k = [0 : 200]) let(lz = seg_h[i] * k / 200) if (bore_r(z0 + lz) >= 1) lz])
    zs[len(zs) - 1];

// 皮の先（葉の形の盛り上がり）。-Y 側（手前）に付く
module flap(i) {
    h = seg_h[i];
    z0 = z_bot(i);
    w = flap_w_ratio * 2 * sheath_r(i, z0);
    fh = flap_h_ratio * h;
    n = profile_steps;
    // 2D の葉の形（x = 横幅, y = 高さ）
    leaf = concat(
        [[-w / 2, -1], [w / 2, -1]],
        [for (k = [0 : n]) let(t = k / n) [w / 2 * pow(1 - t, flap_shape), t * fh]],
        [for (k = [n - 1 : -1 : 1]) let(t = k / n) [-w / 2 * pow(1 - t, flap_shape), t * fh]]
    );
    // 皮の外面から flap_t だけ外側までの殻（底は面取り）
    shell = concat(
        [[sheath_r(i, z0) - 1, 0], [sheath_r(i, z0) + flap_t - bottom_chamfer, 0]],
        [for (k = [0 : n]) let(lz = bottom_chamfer + (fh - bottom_chamfer) * k / n)
            [sheath_r(i, z0 + lz) + flap_t, lz]],
        [for (k = [n : -1 : 0]) let(lz = fh * k / n) [sheath_r(i, z0 + lz) - 1, lz]]
    );
    intersection() {
        rotate_extrude() polygon(shell);
        rotate([90, 0, 0]) linear_extrude(base_r + lip + flap_t + 5) polygon(leaf);
    }
}

// 根元の「根の跡」: 外から差し込む円すい（くぼみの天井が 45° になる）
module root_dimples() {
    dd = root_dimple_d / 2;
    for (row = [0 : root_rows - 1], k = [0 : root_count - 1]) {
        lz = root_z0 + row * root_pitch;
        a = (k + row * 0.5) * 360 / root_count;
        r = sheath_r(0, lz);
        rotate([0, 0, a]) translate([r - dd, 0, lz])
            rotate([0, 90, 0]) cylinder(h = 2 * dd + 1, r1 = 0, r2 = 2 * dd + 1, $fn = 16);
    }
}

module segment(i) {
    // 皮の先は段ごとに左右交互（180°）に付ける
    if (i == 0) {
        difference() {
            segment_body(0);
            root_dimples();
        }
    } else {
        segment_body(i);
        rotate([0, 0, (i % 2) * 180]) flap(i);
    }
}

// ---------- 出力 ----------

part_names = ["base", "ring1", "ring2", "ring3", "tip"];

// 並べ方: 1列目に根元と皮1、2列目に皮2・皮3・穂先
rows = [[0, 1], [2, 3, 4]];
function row_w(r, n) = n <= 0 ? 0 : part_d(r[n - 1]) + gap + row_w(r, n - 1);

if (part == "all") {
    for (ri = [0 : len(rows) - 1]) {
        r = rows[ri];
        y = ri == 0 ? part_d(rows[0][0]) / 2 : part_d(rows[0][0]) + gap + part_d(rows[1][0]) / 2;
        for (n = [0 : len(r) - 1])
            translate([row_w(r, n) + part_d(r[n]) / 2, y, 0]) segment(r[n]);
    }
} else if (part == "stack") {
    colors = ["#e8d8b0", "#8a5a2b", "#a0703a", "#b5874a", "#6b8e3a"];
    for (i = [0 : n_seg - 1])
        color(colors[i]) translate([0, 0, z_bot(i)]) rotate([0, 0, i * 40]) segment(i);
} else {
    for (i = [0 : n_seg - 1]) if (part == part_names[i]) segment(i);
}
