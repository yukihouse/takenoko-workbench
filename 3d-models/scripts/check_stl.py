#!/usr/bin/env python3
"""STL の検査（外部ライブラリ不要）。

使い方: scripts/check_stl.py [--max-size 175] [--max-overhang 45]
                             [--allow-overhang FILE.stl]... FILE.stl...

検査項目:
  - 三角形が1つ以上ある
  - 外寸（バウンディングボックス）が各辺 max-size mm 以内（A1 mini は 180mm）
  - 底面が z=0 にある（ベッドに置いた向きで書き出されている）
  - 閉じた立体（多様体）である: どの辺もちょうど2つの三角形に共有されている
  - オーバーハング: 下向きの斜面が max-overhang 度以内である（NG）
  - ブリッジ: 宙に浮いた水平な天井がある（注意。NG にはしない）

オーバーハングの角度は「垂直な壁 = 0°、水平な天井 = 90°」で測る。
ベッドに接する底面（z=0）は除く。STL は印刷する向きで書き出されている前提。
--allow-overhang に指定したファイル（.scad に @supports 行があるもの）は、
オーバーハングを NG にせず注意として表示する。

結果を1ファイル1行で表示し、問題があれば終了コード 1 を返す。
"""
import argparse
import math
import struct
import sys
from collections import Counter, defaultdict

# 45° ちょうどの面取りが、数値誤差で 45.01° 程度になるための余裕（度）
ANGLE_TOLERANCE = 1.0
# これ以上の角度の面は「水平な天井」= ブリッジとして別に扱う（度）
BRIDGE_ANGLE = 88.0
# 面積の合計がこれ未満の領域は、形状のつなぎ目の微小な段差とみなして無視する（mm²）
MIN_REGION_AREA = 0.5
# 1ファイルで表示する領域の最大数
MAX_REGIONS_SHOWN = 5


def read_stl(path):
    """三角形のリスト [(v1, v2, v3), ...] を返す。ASCII / バイナリ両対応。"""
    with open(path, "rb") as f:
        data = f.read()
    if len(data) >= 84:
        n = struct.unpack_from("<I", data, 80)[0]
        if 84 + n * 50 == len(data):  # バイナリ STL
            tris = []
            for i in range(n):
                v = struct.unpack_from("<12f", data, 84 + i * 50)
                tris.append((v[3:6], v[6:9], v[9:12]))
            return tris
    tris, cur = [], []
    for line in data.decode("ascii", errors="replace").splitlines():
        parts = line.split()
        if parts and parts[0] == "vertex":
            cur.append(tuple(float(x) for x in parts[1:4]))
            if len(cur) == 3:
                tris.append(tuple(cur))
                cur = []
    return tris


def vertex_key(p):
    """頂点を 1e-4 mm で丸めて同一視するためのキー。"""
    return tuple(round(c * 1e4) for c in p)


def downward_angle(t):
    """三角形 t の (オーバーハング角度[度], 面積[mm²]) を返す。下向きでなければ None。

    向きは頂点の並び（反時計回りが外側）から求める。STL に書かれた法線は使わない。
    """
    a, b, c = t
    u = [b[i] - a[i] for i in range(3)]
    v = [c[i] - a[i] for i in range(3)]
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    length = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2)
    if length == 0 or n[2] >= 0:
        return None
    return math.degrees(math.asin(min(1.0, -n[2] / length))), length / 2


def overhang_regions(tris, max_angle):
    """max_angle を超える下向きの面を、つながった領域ごとにまとめて返す。

    戻り値: [{"kind": "overhang"|"bridge", "angle", "area", "lo", "hi"}, ...]（面積の大きい順）
    """
    limit = max_angle + ANGLE_TOLERANCE
    flagged = []  # (三角形, 種類, 角度, 面積)
    for t in tris:
        if max(p[2] for p in t) < 1e-3:  # ベッドに接する底面
            continue
        r = downward_angle(t)
        if r is None or r[0] <= limit:
            continue
        kind = "bridge" if r[0] >= BRIDGE_ANGLE else "overhang"
        flagged.append((t, kind, r[0], r[1]))

    # 頂点を共有する同じ種類の三角形を union-find でまとめる
    parent = list(range(len(flagged)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    first_at = {}
    for i, (t, kind, _, _) in enumerate(flagged):
        for p in t:
            k = (kind, vertex_key(p))
            if k in first_at:
                parent[find(i)] = find(first_at[k])
            else:
                first_at[k] = i

    groups = defaultdict(list)
    for i in range(len(flagged)):
        groups[find(i)].append(flagged[i])

    regions = []
    for items in groups.values():
        area = sum(f[3] for f in items)
        if area < MIN_REGION_AREA:
            continue
        pts = [p for f in items for p in f[0]]
        regions.append({
            "kind": items[0][1],
            "angle": max(f[2] for f in items),
            "area": area,
            "lo": [min(p[i] for p in pts) for i in range(3)],
            "hi": [max(p[i] for p in pts) for i in range(3)],
        })
    regions.sort(key=lambda r: -r["area"])
    return regions


def describe_region(r):
    lo, hi = r["lo"], r["hi"]
    if hi[2] - lo[2] < 0.05:
        z = "z=%.1f" % lo[2]
    else:
        z = "z=%.1f〜%.1f" % (lo[2], hi[2])
    return "%s, x=%.1f〜%.1f, y=%.1f〜%.1f（範囲 %.1f x %.1f mm, %.1f mm²）" % (
        z, lo[0], hi[0], lo[1], hi[1], hi[0] - lo[0], hi[1] - lo[1], r["area"])


def check(path, max_size, max_overhang, allow_overhang):
    """(問題のリスト, 注意のリスト, 概要の文字列) を返す。"""
    tris = read_stl(path)
    if not tris:
        return ["三角形がありません（空のモデル）"], [], ""
    problems, warnings = [], []

    pts = [p for t in tris for p in t]
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    size = [hi[i] - lo[i] for i in range(3)]
    if any(s > max_size for s in size):
        problems.append("外寸 %.1f x %.1f x %.1f mm が %g mm を超えています" % (*size, max_size))
    if abs(lo[2]) > 1e-3:
        problems.append("底面が z=0 にありません（z最小 = %.3f）" % lo[2])

    # 辺の共有数を数える
    edges = Counter()
    for t in tris:
        k = [vertex_key(p) for p in t]
        for a, b in ((k[0], k[1]), (k[1], k[2]), (k[2], k[0])):
            if a != b:
                edges[(a, b) if a < b else (b, a)] += 1
    bad = sum(1 for c in edges.values() if c != 2)
    if bad:
        problems.append("閉じていない/非多様体の辺が %d 本あります" % bad)

    # オーバーハングとブリッジ（底面が z=0 でないと「ベッドに接する面」を判定できない）
    if abs(lo[2]) <= 1e-3:
        regions = overhang_regions(tris, max_overhang)
        for kind in ("overhang", "bridge"):
            rs = [r for r in regions if r["kind"] == kind]
            for r in rs[:MAX_REGIONS_SHOWN]:
                if kind == "overhang":
                    msg = "オーバーハング %.0f°（%g° 超）: %s" % (r["angle"], max_overhang, describe_region(r))
                    if allow_overhang:
                        warnings.append(msg + " — @supports 指定あり")
                    else:
                        problems.append(msg)
                else:
                    warnings.append("ブリッジ（宙に浮いた水平な天井）: " + describe_region(r))
            if len(rs) > MAX_REGIONS_SHOWN:
                (warnings if kind == "bridge" or allow_overhang else problems).append(
                    "…ほか %d か所" % (len(rs) - MAX_REGIONS_SHOWN))
        if any(r["kind"] == "overhang" for r in regions) and not allow_overhang:
            problems.append("→ 45° 以内に収まる形にするか、サポートが必要なら .scad に "
                            "\"// @supports: <理由>\" 行を書き、README の「サポート」欄にも書く")
        if any(r["kind"] == "bridge" for r in regions):
            warnings.append("→ ブリッジは短ければ（目安 10mm 以内）サポートなしで印刷できる。"
                            "長いときは形状を見直す")

    info = "%.1f x %.1f x %.1f mm, %d 三角形" % (*size, len(tris))
    return problems, warnings, info


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-size", type=float, default=175.0)
    ap.add_argument("--max-overhang", type=float, default=45.0)
    ap.add_argument("--allow-overhang", action="append", default=[], metavar="FILE",
                    help="オーバーハングを NG にせず注意にするファイル（複数回指定可）")
    ap.add_argument("files", nargs="+")
    args = ap.parse_args()

    failed = False
    for path in args.files:
        problems, warnings, info = check(path, args.max_size, args.max_overhang,
                                         path in args.allow_overhang)
        if problems:
            failed = True
        print("  %s  %s  %s" % ("NG" if problems else "OK", path, info))
        for p in problems:
            print("      - " + p)
        for w in warnings:
            print("      注意: " + w)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
