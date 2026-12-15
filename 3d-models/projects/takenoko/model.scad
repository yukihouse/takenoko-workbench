// =============================================================
// takenoko — リアルなタケノコの置物（単色・1部品）
// =============================================================
// 表面の半径を「高さ z と角度 φ の関数」として計算し、polyhedron で直接作る。
//   - 輪郭: 根元が少しふくらみ、上に向かって細くなって穂先でとがる
//   - 皮: 左右交互（少しずつねじれながら）に重なる。皮の縁は正面でとがり、
//         背中側に向かって下がる。とがった先には細い葉（葉身）が伸びる
//   - 皮の表面のスジ、根元の節の線と「根の跡」のイボ
//   - 穂先が少し曲がる
//
// 印刷の向き: 根元の切り口（平らな底面）をベッドに置いて立てる。
//   外側は上に行くほど内側へ入る（皮の縁は上向きの段差）ので、サポート不要。
//   穂先の曲がり・根元のふくらみ・イボの下側の傾きは 45° 以内（assert で確認）。
//
// 中は空洞（肉厚 wall の殻＋底板）。空洞の内壁・天井は 45° 以内に絞ってあるので、
// 閉じた空洞のままサポートなしで刷れる。
// =============================================================

// ---------- パラメータ（調整する寸法はすべてここ） ----------

// 全体の高さ (mm)。穂先を丸めるぶん、実際の高さはこれより低くなる（今の値で約 76mm）
total_h = 80;

// 輪郭: 根元の切り口の半径 / いちばん太い所の半径 / その高さ (mm)
bottom_r = 18;
max_r = 20;
max_r_z = 9.5;

// 輪郭の細り方。1 で直線的、大きいほど肩が張る
profile_p = 2.2;

// 皮の枚数（下から数える）
sheath_n = 9;

// いちばん下の皮・いちばん上の皮の先端の高さ (mm)
sheath_tip_z_first = 32;
sheath_tip_z_last = 77;

// 皮の先端の並び方。1 で等間隔、小さいほど上のほうで間隔が詰まる
sheath_tip_exp = 0.85;

// 皮の縁が、先端（正面）から背中側までに下がる量 (mm)。[いちばん下の皮, いちばん上の皮]
sheath_drop = [33, 17];

// 皮の縁の形。1 で直線（V 字）、小さいほど先端が鋭くとがり、背中側は水平に近づく
sheath_edge_shape = 0.55;

// 皮が重なるたびに半径が細くなる割合（1枚あたり）。皮の縁の段差の大きさになる
sheath_step = 0.06;

// 皮の縁の段差を何 mm かけて付けるか。積層 0.2mm の 2〜3 層分
sheath_edge_w = 0.6;

// 皮の縁の最低の高さ（根元のイボの段の上端からの距離, mm）。下の皮の背中側はここで止まる
sheath_base_gap = 2;

// 皮が交互に付く向きのずれ（1枚ごとに 180° + これ, 度）
sheath_twist = 30;

// 皮の縁のめくれ: 縁の手前で皮がふくらむ量（半径の割合）・ふくらみ始める距離 (mm)
edge_roll = 0.025;
edge_roll_len = 3;

// 皮の先の葉（葉身）の長さ・根元の半幅 (mm)
leaf_len = 6;
leaf_half_w = 3.5;

// 皮のスジの本数（一周あたり）と高さ (mm)。根元での値で、上に行くほど細くなる
vein_n = 48;
vein_amp = 0.1;

// 根元の「根の跡」のイボ: 段数・1段の数・いちばん下の段の高さ・段の間隔・高さ・広がり (mm)
root_rows = 3;
root_count = 22;
root_z0 = 2.5;
root_pitch = 2.8;
root_amp = 0.4;
root_sigma = 0.75;

// 根元の節の線（イボの段の間の溝）の深さ・幅 (mm)
node_depth = 0.2;
node_sigma = 0.45;

// 穂先の曲がり: 横にずれる量・曲がり始める高さ (mm)
bend = 7;
bend_z0 = 40;

// 穂先の丸み（先端を丸める球の半径, mm）。とがりすぎると欠けやすく危ないため。
// 球は穂先の円すいに接するように置くので、輪郭はなめらかにつながる（そのぶん先端が少し低くなる）
tip_round_r = 1.5;

// 穂先の円すいの傾きを測る範囲（先端から下へ, mm）
tip_probe = 4;

// 中空にする: 外側のいちばんへこんだ所からの肉厚 (mm)・底板の厚さ (mm)。
// 0.4mm ノズルで 5 周分。スライサーの壁の周回数で埋まる厚さにして、インフィルをほぼ使わない
wall = 2;
floor_t = 1.6;

// 空洞の上端を閉じる半径 (mm)。これより細い所は中まで詰める
cavity_min_r = 1;

// 空洞の分割数（なめらかな回転体なので少なめでよい）
cavity_phi = 96;

// 底面外周の面取り（エレファントフット対策, mm）
bottom_chamfer = 0.4;

// 分割数: 一周の分割数（スジ 1 本あたり 4 点以上）、縦の刻み (mm)
seg_phi = 288;
seg_dz = 0.25;

// ---------- 計算値 ----------

// 輪郭（皮の段差を引く前の半径）
function profile_r(z) =
    z < max_r_z
        ? bottom_r + (max_r - bottom_r) * sin(90 * z / max_r_z)
        : max_r * (1 - pow(min(1, (z - max_r_z) / (total_h - max_r_z)), profile_p));

// 穂先の曲がり（中心の x のずれ）
function bend_x(z) = z <= bend_z0 ? 0 : bend * pow((z - bend_z0) / (total_h - bend_z0), 2);

// 皮 i の先端の高さ・縁の下がり量・正面の向き
function tip_z(i) = sheath_tip_z_first
    + (sheath_tip_z_last - sheath_tip_z_first) * pow(i / (sheath_n - 1), sheath_tip_exp);
function drop(i) = sheath_drop[0] + (sheath_drop[1] - sheath_drop[0]) * i / (sheath_n - 1);
function face(i) = i * (180 + sheath_twist);

// 角度の差（-180〜180）
function adiff(a, b) = let(d = (a - b) % 360) d > 180 ? d - 360 : (d < -180 ? d + 360 : d);

// 皮 i の縁の高さ（角度 phi の所）。正面でとがり、背中側で下がる。正面には葉が伸びる
function edge_z(i, phi) =
    let(d = abs(adiff(phi, face(i))),
        arc = d * PI / 180 * profile_r(tip_z(i)),     // 正面からの横方向の距離 (mm)
        leaf = leaf_len * pow(max(0, 1 - arc / leaf_half_w), 1.5))
    max(root_top + sheath_base_gap, tip_z(i) - drop(i) * pow(d / 180, sheath_edge_shape)) + leaf;

function smooth01(t) = let(u = min(max(t, 0), 1)) u * u * (3 - 2 * u);

// 高さ z・角度 phi で、すでに縁を越えた皮の枚数（縁の所はなめらかに増える）
function passed(z, phi) =
    sum([for (i = [0 : sheath_n - 1]) smooth01((z - edge_z(i, phi)) / sheath_edge_w)]);

// 皮の縁のめくれ（縁に近づくほど外へふくらみ、縁で段差になって落ちる）
function roll(z, phi) =
    sum([for (i = [0 : sheath_n - 1])
        let(dz = edge_z(i, phi) - z)
        dz < 0 ? 0 : edge_roll * max(0, 1 - dz / edge_roll_len) * (1 - smooth01(-dz / sheath_edge_w))]);

// 皮のスジ（太さの違う 2 種類を重ねて、等間隔の波に見えないようにする）
function vein(phi) = 0.65 * cos(vein_n * phi) + 0.35 * cos(round(vein_n * 1.7) * phi + 40);

function sum(v, k = 0) = k >= len(v) ? 0 : v[k] + sum(v, k + 1);

// 根元のイボと節の線（z が根元の範囲外なら 0）
root_top = root_z0 + root_rows * root_pitch;
function root_relief(z, phi) =
    z > root_top ? 0 :
    let(r0 = profile_r(z),
        bumps = [for (row = [0 : root_rows - 1])
            let(zr = root_z0 + row * root_pitch,
                stag = row % 2 * 0.5,
                k = round(phi / 360 * root_count - stag),
                d_a = adiff(phi, (k + stag) * 360 / root_count) * PI / 180 * r0,
                d_z = z - zr)
            root_amp * exp(-(d_a * d_a + d_z * d_z) / (2 * root_sigma * root_sigma))],
        nodes = [for (row = [0 : root_rows - 1])
            let(d_z = z - (root_z0 + (row + 0.5) * root_pitch))
            -node_depth * exp(-d_z * d_z / (2 * node_sigma * node_sigma))])
    sum(bumps) + sum(nodes);

// 穂先を丸める球。穂先の円すい（半頂角 tip_a）に内接させる:
//   中心の高さ tip_cz、円すいと接する高さ tip_tz、丸めた後の先端の高さ tip_top
// 接する高さより上だけ球の半径にする（下は制限なし）
tip_m = surf_r_min_raw(total_h - tip_probe) / tip_probe;
tip_a = atan(tip_m);
tip_cz = total_h - tip_round_r / sin(tip_a);
tip_tz = total_h - tip_round_r / sin(tip_a) * cos(tip_a) * cos(tip_a);
tip_top = tip_cz + tip_round_r;
function dome_r(z) =
    z < tip_tz ? 1e9 : sqrt(max(0, tip_round_r * tip_round_r - (z - tip_cz) * (z - tip_cz)));

// 表面の半径
function surf_r(z, phi) = min(dome_r(z), surf_r_raw(z, phi));
function surf_r_raw(z, phi) =
    let(p = profile_r(z))
    p * (1 - sheath_step * passed(z, phi) + roll(z, phi))
    + vein_amp * p / max_r * vein(phi) * (z > root_top ? 1 : 0)
    + root_relief(z, phi)
    - max(0, bottom_chamfer - z);

// ---- 中空部 ----
// 高さ z での外側の半径の下限（どの角度でもこれより太い）。
// 皮の縁の背中側（いちばん低い所）を越えた枚数ぶん細くし、スジ・節の溝・面取りの分を引く
function back_edge_z(i) = max(root_top + sheath_base_gap, tip_z(i) - drop(i));
function surf_r_min_raw(z) =
    let(p = profile_r(z),
        n = sum([for (i = [0 : sheath_n - 1]) smooth01((z - back_edge_z(i)) / sheath_edge_w)]))
    p * (1 - sheath_step * n) - vein_amp * p / max_r
    - (z <= root_top ? node_depth : 0) - max(0, bottom_chamfer - z);
function surf_r_min(z) = min(dome_r(z), surf_r_min_raw(z));

// 空洞の半径（各高さ）。上から下へたどり、下に向かって広がる傾きを 45° までに抑える
// （空洞の内壁が上で狭まる＝天井側になるので、45° を超えるとオーバーハングになる）
// 上端の円すいの頂点が、穂先の球から wall 以上内側に収まるようにも制限する
function cavity_raw(k) =
    min(surf_r_min(cavity_z(k)) - wall,
        (tip_cz - wall - cavity_z(k)) * cavity_slope);
function cavity_z(k) = floor_t + (tip_top - floor_t) * k / nz;
// 空洞の中心は穂先の曲がりに合わせて横へずれるので、その傾きの分だけ 45° より緩く絞る
cavity_slope = 1 - 2 * bend / (total_h - bend_z0) - 0.1;
function cavity_list(k, above, acc) =
    k < 0 ? acc :
    let(r = min(cavity_raw(k), above + cavity_slope * (tip_top - floor_t) / nz))
    cavity_list(k - 1, r, concat([r], acc));

// ---------- 寸法の確認 ----------

assert(sheath_step * sheath_n < 0.7, "皮の段差の合計が大きすぎる（穂先が細くなりすぎる）");
// 穂先の曲がり: 曲がる側の外面の傾きが 45° 以内（中心のずれの傾き ≤ 0.5 を目安）
assert(2 * bend / (total_h - bend_z0) <= 0.5, "穂先の曲がりが急すぎる（オーバーハング）");
// 根元のふくらみ: 外側への広がりが 45° 以内
// 根元: ふくらみ＋イボの下側＋節の溝の上側の傾きの合計（各最大値の和＝安全側の見積もり）が 45° 以内
// （ガウス形の最大傾き = 高さ / (σ√e)）
root_slope = (max_r - bottom_r) * PI / 2 / max_r_z
    + root_amp / (root_sigma * sqrt(exp(1))) + node_depth / (node_sigma * sqrt(exp(1)));
assert(root_slope <= 1, str("根元のふくらみ・イボ・節の溝が急すぎる（オーバーハング）: 傾き ", root_slope));
// 皮の縁の段差は内向きなので問題ないが、細すぎる段差幅は避ける
// 穂先の円すいの傾きが妥当な範囲（球で丸めて先端が下がりすぎない）
assert(tip_m > 0.15 && tip_m < 1.5, str("穂先の傾きが想定外: ", tip_m));
assert(sheath_edge_w >= 0.4, "sheath_edge_w は 0.4mm（2層）以上");
// 縁のめくれは外へ広がる面なので 45° 以内に（半径 max_r で見積もる）
assert(edge_roll * max_r / edge_roll_len <= 1, "皮の縁のめくれが急すぎる（オーバーハング）");

// ---------- 形状 ----------

nz = ceil(total_h / seg_dz);     // 横の輪の数（穂先の頂点を除く）
nphi = seg_phi;

// 外形（表面の凹凸つき）
module outer() {
    points = concat(
        [for (k = [0 : nz - 1], j = [0 : nphi - 1])
            let(z = tip_top * k / nz, phi = 360 * j / nphi, r = max(surf_r(z, phi), 0.05))
            [bend_x(z) + r * cos(phi), r * sin(phi), z]],
        [[bend_x(tip_top), 0, tip_top]]   // 穂先の頂点（丸めた球のてっぺん）
    );
    polyhedron(points = points, faces = tube_faces(nz, nphi, true), convexity = 4);
}

// 空洞（なめらかな回転体）。半径が cavity_min_r 未満になる高さで、内壁と同じ傾きの円すいで閉じる
module cavity() {
    radii = cavity_list(nz - 1, 1e9, []);
    kmax = max([for (k = [0 : nz - 1]) if (radii[k] >= cavity_min_r && (k == 0 || radii[k - 1] >= cavity_min_r)) k]);
    n = kmax + 1;
    top_z = cavity_z(kmax) + radii[kmax] / cavity_slope;
    points = concat(
        [for (k = [0 : n - 1], j = [0 : cavity_phi - 1])
            let(z = cavity_z(k), phi = 360 * j / cavity_phi)
            [bend_x(z) + radii[k] * cos(phi), radii[k] * sin(phi), z]],
        [[bend_x(top_z), 0, top_z]]
    );
    // 空洞の天井の頂点が外側から wall 以上内側にあること
    assert(top_z <= tip_cz - wall, "空洞の上端が穂先に近すぎる");
    polyhedron(points = points, faces = tube_faces(n, cavity_phi, true), convexity = 4);
}

// 輪を積んだ筒（下は平らな面で閉じ、上は 1 点に集める）の面。外から見て時計回り
function tube_faces(rings, m, _) =
    let(apex = rings * m, idx = function(k, j) k * m + (j % m))
    concat(
        [[for (j = [0 : m - 1]) j]],
        [for (k = [0 : rings - 2], j = [0 : m - 1], t = [0, 1])
            t == 0 ? [idx(k, j), idx(k + 1, j), idx(k + 1, j + 1)]
                   : [idx(k, j), idx(k + 1, j + 1), idx(k, j + 1)]],
        [for (j = [0 : m - 1]) [idx(rings - 1, j), apex, idx(rings - 1, j + 1)]]
    );

color("#d9b77e") difference() {
    outer();
    cavity();
}
