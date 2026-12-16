// =============================================================
// minicar — 転がるミニカー（デフォルメ体型の2ボックス車）
// =============================================================
// 部品: 車体（左右2つ割り）×2、タイヤ ×4、車軸 ×2、合わせピン ×2。接着剤なしで組める。
//   - 車体は中心線で左右に割る。割った面をベッドに置くので、
//     肩の傾き・屋根の丸み・タイヤハウス・窓（向こうが見える抜き窓）がサポートなしで刷れる
//   - 車軸の穴は縦穴になる（clearance-test と同じ向き）
//   - 左右の車体は合わせピン（圧入）でつなぐ。車軸は車体の中で回り、タイヤは車軸に圧入する
//
// 印刷の向き（出力ファイルのままの向き）:
//   車体   … 割った面（平らな面）を下。左右は鏡像
//   タイヤ … 内側の面を下（ホイールの模様が上に来る）
//   車軸   … D カットの平らな面を下にして寝かせる（積層が軸の長さ方向に通るので折れにくい）
//   合わせピン … 立てる
//
// 座標: 車体はまず「印刷の座標」で作る。X = 車の前後（0 が先端）、
//   Y = 車の高さ（0 が車体の底）、Z = 中心線から外側への距離。
//
// @parts: all body wheels axles pins
// =============================================================

use <../../lib/shapes.scad>

// ---------- パラメータ（調整する寸法はすべてここ） ----------

// 書き出す部品: "all"（全部品を1枚に並べる） / "body" / "wheels" / "axles" / "pins"
//   / "assembly"（組み上がりの確認用。印刷しない）
part = "all";

// --- はめ合い（片側, mm）。CLAUDE.md の PETG 実測表を参照 ---

// 車軸と車体の穴: 軸が回る。縦穴・はまり長さが長い（約 20mm）ので標準 0.1 に 0.1 足す
axle_clearance = 0.2;

// タイヤと車軸: 圧入。車軸を寝かせて刷るぶん少し足してある（きつすぎたら増やす）
wheel_press_clearance = 0.05;

// 合わせピンと車体の穴: 圧入（縦ピン・縦穴なので実測のとおり 0）
pin_clearance = 0.0;

// 底面外周の面取り（エレファントフット対策, mm）
bottom_chamfer = 0.4;

// --- 車体の大きさ ---

// 全長 (mm)
body_len = 66;

// 全幅（タイヤ込み, mm）
body_w = 34;

// 車体の横から見た輪郭 [前後 x, 高さ z] (mm)。前の下端から時計回り。
// 鼻先 → ボンネット → フロントガラス → 屋根 → リアガラス → トランク → 後ろの下端
side_profile = [
    [0, 0], [0, 13], [3, 17], [21, 18.5], [30, 26], [49, 26], [57, 18.5], [66, 17.5], [66, 0]
];

// 横から見た輪郭の角の丸め半径 (mm)
side_round_r = 2.5;

// 上から見た四隅の丸め半径 (mm)
plan_round_r = 4;

// 肩の線（ここから上で車体が内側にすぼまる）の高さ (mm)
beltline_h = 19;

// 屋根の高さ (mm)。side_profile の屋根の高さと同じにする
roof_h = 26;

// 屋根の幅 (mm)。全幅との差が肩のすぼまり
roof_w = 26;

// 屋根の両端の丸め半径 (mm)
roof_round_r = 3;

// 車体の側面と底の角の丸め半径 (mm)
bottom_side_round_r = 1.5;

// --- 窓（車体を横に貫通する抜き窓） ---

// 窓の形: 1枚ずつ [前後 x, 高さ z] の点列 (mm)。前から順に並べる（柱の太さのチェックに使う）
windows = [
    [[27, 20.5], [31, 24], [37, 24], [37, 20.5]],     // フロントドア
    [[41, 20.5], [41, 24], [48, 24], [51.5, 20.5]]    // リアドア
];

// 窓の角の丸め半径 (mm)
window_round_r = 0.8;

// 窓の角と車体の外形（屋根・ガラスの斜面）の最小距離 (mm)。柱・屋根の細さの下限
window_frame_min = 2;

// 窓と窓の間の柱の最小の幅 (mm)。細い柱は折れやすいので、肉厚の下限 1.2mm より太くする
window_pillar_min = 4;

// --- 前後の面の彫り込み（ライト・グリルなど。縁は 45° の斜面にしてサポート不要） ---

// 彫りの深さ (mm)
light_depth = 0.8;

// 1つずつ [中心の高さ, 中心線からの距離, 高さ, 幅（左右方向）, 角の丸め半径] (mm)。
// 中心線からの距離が 0 でないものは左右対称に2つ彫られる。角の丸め = 高さ・幅の半分で円になる
front_marks = [
    [9, 10.5, 4.4, 4.4, 2.2],   // ヘッドライト
    [4.5, 0, 2.6, 14, 1]        // グリル
];
rear_marks = [
    [13, 10, 3, 5, 0]           // テールライト
];

// --- タイヤ・車軸 ---

// 前輪・後輪の車軸の位置（先端からの距離, mm）
axle_x = [15, 51];

// タイヤの半径・幅 (mm)
wheel_r = 8;
wheel_w = 6;

// 車体の底と床（地面）のすき間 (mm)。車軸の高さ = wheel_r - ground_gap
ground_gap = 2;

// タイヤハウス（タイヤが入るくぼみ）とタイヤの外周のすき間 (mm)
arch_gap = 1;

// タイヤの外側の面を、車体の側面からどれだけ引っ込めるか (mm)
wheel_inset = 0.3;

// タイヤとワッシャーの間の遊び (mm)。タイヤが車体にこすれず回るためのすき間
wheel_side_play = 0.2;

// タイヤと車体の間のワッシャー（タイヤハウスの奥に付けた座面）の半径・厚さ (mm)
washer_r = 3.6;
washer_t = 0.6;

// 車軸の直径 (mm)。D カットの平らな面は中心から 半径 × axle_flat_ratio の位置
axle_d = 4;
axle_flat_ratio = 0.707; // cos45°。これより小さいと寝かせて刷る時に 45° を超える

// 車軸の端をタイヤの外側の面からどれだけ引っ込めるか (mm)
axle_end_inset = 0.3;

// タイヤの外周の面取り [下（内側の面）, 上（外側の面）] (mm)
wheel_chamfer = [0.4, 0.6];

// ホイールの模様: 外側の面に彫る輪の [内半径, 外半径, 深さ] (mm)
wheel_dish = [3.4, 6.2, 1];

// トレッド（外周の縦溝）の本数・深さ・幅 (mm)
tread_n = 20;
tread_depth = 0.5;
tread_w = 0.8;

// --- 合わせピン（左右の車体をつなぐ） ---

// 合わせピンの位置 [前後 x, 高さ z] (mm)
pin_pos = [[29, 9], [37, 9]];

// 合わせピンの直径・長さ (mm)。片側に 長さ/2 ずつ入る
pin_d = 4;
pin_len = 8;

// ピン先端の面取り (mm)
pin_chamfer = 0.4;

// ピン穴の奥のすき間 (mm)。奥の天井は 45° の円すいにする（ブリッジにしない）
pin_hole_extra = 0.5;

// --- 並べ方 ---

// 部品どうしの間隔 (mm)
gap = 4;

// 曲面の分割数（はめ合いの穴・軸は 48〜64）
fn_fit = 64;
fn_wheel = 96;
fn_small = 32;
fn_round = 64;   // 車体の輪郭の丸め

// ---------- 計算値 ----------

_EPS = 0.01;
half_w = body_w / 2;
axle_z = wheel_r - ground_gap;              // 車体の底からの車軸の高さ
arch_r = wheel_r + arch_gap;
pocket_depth = wheel_w + washer_t + wheel_inset + wheel_side_play;   // 側面からタイヤハウスの奥までの深さ
inner_half_w = half_w - pocket_depth;      // タイヤハウスの奥の面（中心線からの距離）
axle_hole_d = axle_d + 2 * axle_clearance;
axle_len = 2 * (half_w - wheel_inset - axle_end_inset);
pin_hole_d = pin_d + 2 * pin_clearance;
pin_hole_depth = pin_len / 2 + pin_hole_extra;

// 輪郭上の高さ（指定した x の位置での side_profile の上端の高さ。直線補間）
function profile_top(x, pts = side_profile, i = 1) =
    i >= len(pts) - 1 ? 0 :
    (x >= pts[i][0] && x <= pts[i + 1][0] && pts[i + 1][0] > pts[i][0])
        ? pts[i][1] + (pts[i + 1][1] - pts[i][1]) * (x - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
        : profile_top(x, pts, i + 1);

// 点 p と線分 a-b の距離
function dist_to_segment(p, a, b) =
    let(d = b - a, t = max(0, min(1, ((p - a) * d) / (d * d))))
    norm(p - (a + t * d));

// 点 p と side_profile の上側の輪郭（両端の縦の辺・底の辺を除く）との最短距離
function dist_to_profile_top(p) =
    min([for (i = [1 : len(side_profile) - 3]) dist_to_segment(p, side_profile[i], side_profile[i + 1])]);

// ---------- 寸法のチェック（scripts/check.sh で検出される） ----------

assert(inner_half_w >= 6, "タイヤハウスが深すぎて、車軸を支える部分が薄すぎます");
for (x = axle_x)
    assert(profile_top(x) - (axle_z + arch_r) >= 1.2,
           str("タイヤハウスの上の肉厚が 1.2mm 未満です（x=", x, "）"));
assert(axle_x[0] - arch_r >= 1.2, "前のタイヤハウスが先端に近すぎます");
assert(body_len - axle_x[1] - arch_r >= 1.2, "後ろのタイヤハウスが後端に近すぎます");
for (w = windows) for (p = w)
    assert(dist_to_profile_top(p) >= window_frame_min,
           str("窓と車体の外形の間（柱・屋根）が ", window_frame_min, "mm 未満です（窓の角 ", p, "）"));
for (i = [0 : len(windows) - 2])
    assert(min([for (p = windows[i + 1]) p[0]]) - max([for (p = windows[i]) p[0]]) >= window_pillar_min,
           str("窓の間の柱が細すぎます（", window_pillar_min, "mm 以上）"));
for (m = concat(front_marks, rear_marks))
    assert(abs(m[1]) + m[3] / 2 <= half_w - plan_round_r,
           str("前後の面の彫り込みが、上から見た角の丸みにかかっています（", m, "）。中心線に寄せてください"));
assert(axle_z - axle_hole_d / 2 >= 1.2, "車軸の穴の下の肉厚が 1.2mm 未満です");
assert(washer_r > axle_hole_d / 2 + 1.2, "ワッシャーの肉厚が 1.2mm 未満です");
assert(wheel_dish[0] - axle_d / 2 >= 1.2, "ホイールの模様が車軸の穴に近すぎます");
assert(wheel_r - wheel_dish[1] >= 1.2 + tread_depth, "ホイールの模様の外側（タイヤ）が薄すぎます");
assert(wheel_w - wheel_dish[2] >= 1.2, "ホイールの模様が深すぎます");
assert(axle_flat_ratio >= 0.707, "車軸の D カットが浅いと、寝かせて刷る時に 45° を超えます");
for (p = pin_pos) for (x = axle_x)
    assert(norm([p[0] - x, p[1] - axle_z]) >= pin_hole_d / 2 + axle_hole_d / 2 + 1.2,
           "合わせピンの穴が車軸の穴に近すぎます");
assert(pin_hole_depth + 1.2 <= inner_half_w, "合わせピンの穴が深すぎます");

// ---------- 2D の形 ----------

module side_profile_2d() {
    // 角を丸めたうえで、底の2つの角だけは直角に戻す（ベッドに接する辺）
    union() {
        offset(r = side_round_r, $fn = fn_round) offset(delta = -side_round_r) polygon(side_profile);
        square([body_len, side_round_r * 2]);
    }
}

module windows_2d() {
    for (w = windows)
        offset(r = window_round_r, $fn = fn_small) offset(delta = -window_round_r) polygon(w);
}

// 割った面（Z=0）の断面。外周と窓の入口の面取りに使う
module split_section_2d() {
    difference() { side_profile_2d(); windows_2d(); }
}

// 前から見た半分の輪郭 [高さ, 中心線からの距離]。肩から上がすぼまり、屋根の端は丸い
module front_half_2d() {
    big = roof_h + half_w;   // 丸めない側を十分外まで伸ばすための大きさ
    intersection() {
        // 肩のすぼまりと屋根の端の丸め
        offset(r = roof_round_r, $fn = fn_round) offset(delta = -roof_round_r)
            polygon([[-big, -big], [-big, half_w], [beltline_h, half_w],
                     [roof_h + _EPS, roof_w / 2], [roof_h + _EPS, -big]]);
        // 側面と底の角の丸め（底の面と重ならないよう、わずかに下から始める）
        offset(r = bottom_side_round_r, $fn = fn_round) offset(delta = -bottom_side_round_r)
            polygon([[-_EPS, -big], [-_EPS, half_w], [big, half_w], [big, -big]]);
    }
}

// 前後の面の彫り込み1つ分（m = [高さ, 中心線からの距離, 高さ方向の大きさ, 幅, 角の丸め]）。
// 平面の座標は (車の高さ, 中心線からの距離)
module mark_2d(m) {
    r = min(m[4], m[2] / 2, m[3] / 2);
    if (r <= 0) {
        translate([m[0] - m[2] / 2, m[1] - m[3] / 2]) square([m[2], m[3]]);
    } else {
        // 四隅の円の hull（角の丸め = 大きさの半分のときも円として正しく作れる）
        hull() for (sx = [-1, 1], sy = [-1, 1])
            translate([m[0] + sx * (m[2] / 2 - r), m[1] + sy * (m[3] / 2 - r)])
                circle(r = r, $fn = fn_small);
    }
}

// ---------- 引き算用の形 ----------

// 縁を 45° の斜面にした彫り込み。2D の形（凸形）を XY 面に置き、+Z 方向へ depth 彫る
module bevel_recess(depth) {
    hull() {
        translate([0, 0, -1]) linear_extrude(1 + _EPS) children();
        translate([0, 0, depth - _EPS]) linear_extrude(_EPS) offset(delta = -depth) children();
    }
}

// 面取りした柱状体: 2D 形を Z=0 から h まで押し出し、Z=0 側の外周（穴の縁も）を c だけ面取りする
module chamfered_prism(h, c) {
    minkowski(convexity = 6) {
        linear_extrude(h - c, convexity = 6) offset(delta = -c) children();
        cylinder(h = c, r1 = 0, r2 = c, $fn = 16);
    }
}

// ---------- 車体（半分, 印刷の座標） ----------

module body_half() {
    difference() {
        intersection() {
            // 横から見た輪郭（割った面の側を面取り）
            chamfered_prism(half_w + 1, bottom_chamfer) split_section_2d();
            // 前から見た輪郭（X 方向に押し出す。ローカル (x,y,z) → (Y,Z,X)）
            multmatrix([[0, 0, 1, -1], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1]])
                linear_extrude(body_len + 2, convexity = 4) front_half_2d();
            // 上から見た輪郭（四隅の丸め）。ローカル (x,y,z) → (X,Z,Y)
            multmatrix([[1, 0, 0, 0], [0, 0, 1, -1], [0, 1, 0, 0], [0, 0, 0, 1]])
                linear_extrude(roof_h + 2)
                    // 横から見た輪郭と面が重ならないよう、前後にわずかに大きくする
                    translate([-_EPS, -half_w]) rounded_square_2d([body_len + 2 * _EPS, body_w], plan_round_r, $fn = fn_round);
        }
        // タイヤハウス（ワッシャーの部分は残す）
        for (x = axle_x) translate([x, axle_z, inner_half_w])
            difference() {
                cylinder(r = arch_r, h = half_w, $fn = fn_wheel);
                translate([0, 0, -_EPS]) cylinder(r = washer_r, h = washer_t + _EPS, $fn = fn_small);
            }
        // 車軸の穴（縦穴。割った面の入口を面取り）
        for (x = axle_x) translate([x, axle_z, 0]) {
            translate([0, 0, -_EPS]) cylinder(d = axle_hole_d, h = half_w, $fn = fn_fit);
            hole_bottom_chamfer(axle_hole_d, bottom_chamfer, $fn = fn_fit);
        }
        // 合わせピンの穴（奥は 45° の円すい）
        for (p = pin_pos) translate([p[0], p[1], 0]) {
            translate([0, 0, -_EPS]) cylinder(d = pin_hole_d, h = pin_hole_depth + _EPS, $fn = fn_fit);
            translate([0, 0, pin_hole_depth - _EPS])
                cylinder(d1 = pin_hole_d, d2 = 0, h = pin_hole_d / 2, $fn = fn_fit);
            hole_bottom_chamfer(pin_hole_d, bottom_chamfer, $fn = fn_fit);
        }
        // 前の面（X=0）に彫る。ローカル (x,y,z) → (Y,Z,X) で +X 方向へ彫る
        multmatrix([[0, 0, 1, 0], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1]])
            for (m = front_marks) bevel_recess(light_depth) mark_2d(m);
        // 後ろの面（X=body_len）に彫る。-X 方向へ彫る
        multmatrix([[0, 0, -1, body_len], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1]])
            for (m = rear_marks) bevel_recess(light_depth) mark_2d(m);
    }
}

// 右半分を印刷の向きに（割った面が Z=0）。左半分はこれを Y 方向に鏡に映したもの
module body_pair() {
    body_half();
    translate([0, -gap, 0]) mirror([0, 1, 0]) body_half();
}

// ---------- タイヤ（内側の面が Z=0） ----------

// 車軸の断面（D カット）。平らな面が -Y 側
module axle_section_2d(extra = 0) {
    offset(delta = extra) intersection() {
        circle(d = axle_d, $fn = fn_fit);
        translate([-axle_d, -axle_d / 2 * axle_flat_ratio]) square([axle_d * 2, axle_d]);
    }
}

module wheel() {
    difference() {
        chamfered_cylinder(h = wheel_w, d = wheel_r * 2,
                           bottom_chamfer = wheel_chamfer[0], top_chamfer = wheel_chamfer[1],
                           $fn = fn_wheel);
        // 車軸の穴（D 形の圧入穴）
        translate([0, 0, -_EPS]) linear_extrude(wheel_w + 2 * _EPS)
            axle_section_2d(wheel_press_clearance);
        hull() {
            translate([0, 0, -_EPS]) linear_extrude(_EPS)
                offset(delta = bottom_chamfer) axle_section_2d(wheel_press_clearance);
            translate([0, 0, bottom_chamfer]) linear_extrude(_EPS) axle_section_2d(wheel_press_clearance);
        }
        // ホイールの模様（外側の面に輪を彫る）
        translate([0, 0, wheel_w - wheel_dish[2]])
            difference() {
                cylinder(r = wheel_dish[1], h = wheel_dish[2] + _EPS, $fn = fn_wheel);
                translate([0, 0, -_EPS]) cylinder(r = wheel_dish[0], h = wheel_dish[2] + 3 * _EPS, $fn = fn_wheel);
            }
        // トレッド（外周の縦溝）
        for (i = [0 : tread_n - 1]) rotate(i * 360 / tread_n)
            translate([wheel_r - tread_depth, -tread_w / 2, -_EPS])
                cube([tread_depth + 1, tread_w, wheel_w + 2 * _EPS]);
    }
}

// ---------- 車軸（寝かせる。平らな面が Z=0） ----------

module axle() {
    translate([0, 0, axle_d / 2 * axle_flat_ratio])
        rotate([0, 90, 0]) rotate(90)
            // 両端を面取りして差し込みやすくする（D の形のまま縮める）
            hull() {
                linear_extrude(_EPS) offset(delta = -pin_chamfer) axle_section_2d();
                translate([0, 0, pin_chamfer]) linear_extrude(axle_len - 2 * pin_chamfer) axle_section_2d();
                translate([0, 0, axle_len - _EPS]) linear_extrude(_EPS) offset(delta = -pin_chamfer) axle_section_2d();
            }
}

// ---------- 合わせピン（立てる） ----------

module pin() {
    chamfered_cylinder(h = pin_len, d = pin_d, bottom_chamfer = pin_chamfer,
                       top_chamfer = pin_chamfer, $fn = fn_fit);
}

// ---------- 並べ方 ----------

module wheels_layout() {
    for (i = [0 : 3]) translate([wheel_r + i * (wheel_r * 2 + gap), 0, 0]) wheel();
}
module axles_layout() {
    for (i = [0 : 1]) translate([0, -i * (axle_d + gap), 0]) axle();
}
module pins_layout() {
    for (i = [0 : 1]) translate([i * (pin_d + gap), 0, 0]) pin();
}

// 組み上がり（確認用）。印刷の座標 (X, Y, Z) → 車の座標 (x, y=Z, z=Y)
module assembly() {
    swap = [[1, 0, 0, 0], [0, 0, 1, 0], [0, 1, 0, 0], [0, 0, 0, 1]];
    translate([0, 0, ground_gap]) {
        color("tomato") {
            multmatrix(swap) body_half();
            mirror([0, 1, 0]) multmatrix(swap) body_half();
        }
        for (x = axle_x) for (s = [-1, 1]) translate([x, s * (half_w - wheel_inset - wheel_w), axle_z])
            rotate([-s * 90, 0, 0]) color("dimgray") wheel();
        for (x = axle_x) translate([x, -axle_len / 2, axle_z]) rotate([-90, 0, 0])
            color("steelblue") linear_extrude(axle_len) axle_section_2d();
    }
}

// ---------- 出力 ----------

if (part == "all") {
    body_pair();
    translate([0, roof_h + gap + wheel_r, 0]) wheels_layout();
    translate([0, -gap - roof_h - gap - axle_d / 2, 0]) axles_layout();
    translate([axle_len + gap + pin_d / 2, -gap - roof_h - gap - pin_d / 2, 0]) pins_layout();
}
if (part == "body") body_pair();
if (part == "wheels") wheels_layout();
if (part == "axles") axles_layout();
if (part == "pins") pins_layout();
if (part == "assembly") assembly();
