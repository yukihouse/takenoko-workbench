#!/usr/bin/env python3
"""STL の検査（外部ライブラリ不要）。

使い方: scripts/check_stl.py [--max-size 175] FILE.stl...

検査項目:
  - 三角形が1つ以上ある
  - 外寸（バウンディングボックス）が各辺 max-size mm 以内（A1 mini は 180mm）
  - 底面が z=0 にある（ベッドに置いた向きで書き出されている）
  - 閉じた立体（多様体）である: どの辺もちょうど2つの三角形に共有されている

結果を1ファイル1行で表示し、問題があれば終了コード 1 を返す。
"""
import argparse
import struct
import sys
from collections import Counter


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


def check(path, max_size):
    tris = read_stl(path)
    if not tris:
        return ["三角形がありません（空のモデル）"]
    problems = []

    pts = [p for t in tris for p in t]
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    size = [hi[i] - lo[i] for i in range(3)]
    if any(s > max_size for s in size):
        problems.append("外寸 %.1f x %.1f x %.1f mm が %g mm を超えています" % (*size, max_size))
    if abs(lo[2]) > 1e-3:
        problems.append("底面が z=0 にありません（z最小 = %.3f）" % lo[2])

    # 頂点を 1e-4 mm で丸めて同一視し、辺の共有数を数える
    def key(p):
        return tuple(round(c * 1e4) for c in p)

    edges = Counter()
    for t in tris:
        k = [key(p) for p in t]
        for a, b in ((k[0], k[1]), (k[1], k[2]), (k[2], k[0])):
            if a != b:
                edges[(a, b) if a < b else (b, a)] += 1
    bad = sum(1 for c in edges.values() if c != 2)
    if bad:
        problems.append("閉じていない/非多様体の辺が %d 本あります" % bad)

    return problems, size, len(tris)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-size", type=float, default=175.0)
    ap.add_argument("files", nargs="+")
    args = ap.parse_args()

    failed = False
    for path in args.files:
        result = check(path, args.max_size)
        if isinstance(result, list):
            problems, info = result, ""
        else:
            problems, size, n = result
            info = "%.1f x %.1f x %.1f mm, %d 三角形" % (*size, n)
        if problems:
            failed = True
            print("  NG  %s  %s" % (path, info))
            for p in problems:
                print("      - " + p)
        else:
            print("  OK  %s  %s" % (path, info))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
