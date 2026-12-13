#!/usr/bin/env bash
# =============================================================
# export.sh — プロジェクトの .scad を STL / 3MF に書き出す
# =============================================================
# 使い方（3d-models/ のどこから実行してもよい）:
#   scripts/export.sh clearance-test          # 1プロジェクト
#   scripts/export.sh clearance-test foo      # 複数指定
#   scripts/export.sh --all                   # 全プロジェクト（_ で始まるものは除く）
#   scripts/export.sh --stl-only clearance-test   # 3MF を作らない
#
# 出力先: projects/<名前>/out/<scadファイル名>[-<part>].stl / .3mf
#
# 部品ごとの書き出し:
#   .scad 内に「// @parts: all plate pins」のような行があれば、
#   それぞれ -D 'part="plate"' を付けて別ファイルに書き出す。
#   （all は <名前>.stl、それ以外は <名前>-<part>.stl）
#
# OpenSCAD の場所:
#   環境変数 OPENSCAD > PATH 上の openscad > /Applications/OpenSCAD*.app の順に探す。
#   manifold バックエンドが使える版なら自動で有効にする（大幅に速い）。
#
# macOS 標準の bash 3.2 で動くように書いてある。
# =============================================================
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECTS_DIR="$ROOT/projects"

# ---------- OpenSCAD を探す ----------
find_openscad() {
    if [ -n "${OPENSCAD:-}" ]; then echo "$OPENSCAD"; return; fi
    if command -v openscad >/dev/null 2>&1; then command -v openscad; return; fi
    for app in /Applications/OpenSCAD.app /Applications/OpenSCAD-Nightly.app /Applications/OpenSCAD*.app; do
        if [ -x "$app/Contents/MacOS/OpenSCAD" ]; then echo "$app/Contents/MacOS/OpenSCAD"; return; fi
    done
    echo "エラー: OpenSCAD が見つかりません。README の「セットアップ」を参照してください。" >&2
    exit 1
}
OPENSCAD_BIN="$(find_openscad)"

# manifold バックエンドの指定方法を調べる（版によってオプション名が違う）
BACKEND_ARGS=()
HELP="$("$OPENSCAD_BIN" --help 2>&1 || true)"
if echo "$HELP" | grep -q -- '--backend'; then
    BACKEND_ARGS=(--backend=manifold)
elif "$OPENSCAD_BIN" --help 2>&1 | grep -q -- '--enable' && \
     "$OPENSCAD_BIN" --info 2>/dev/null | grep -qi manifold; then
    BACKEND_ARGS=(--enable=manifold)
fi

# ---------- 引数 ----------
FORMATS="stl 3mf"
TARGETS=()
ALL=0
while [ $# -gt 0 ]; do
    case "$1" in
        --all) ALL=1 ;;
        --stl-only) FORMATS="stl" ;;
        -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
        -*) echo "不明なオプション: $1" >&2; exit 1 ;;
        *) TARGETS+=("$(basename "$1")") ;;
    esac
    shift
done

if [ "$ALL" -eq 1 ]; then
    for d in "$PROJECTS_DIR"/*/; do
        name="$(basename "$d")"
        case "$name" in _*) continue ;; esac
        TARGETS+=("$name")
    done
fi

if [ ${#TARGETS[@]} -eq 0 ]; then
    echo "使い方: scripts/export.sh <プロジェクト名>... | --all   (--help で詳細)" >&2
    exit 1
fi

echo "OpenSCAD: $OPENSCAD_BIN ${BACKEND_ARGS[*]:-(manifold なし)}"

# ---------- 書き出し ----------
FAILED=0
export_one() {  # $1=scad $2=出力ファイル $3=part（空なら指定なし）
    local scad="$1" outfile="$2" part="$3"
    local args=()
    if [ ${#BACKEND_ARGS[@]} -gt 0 ]; then args+=("${BACKEND_ARGS[@]}"); fi
    if [ -n "$part" ]; then args+=(-D "part=\"$part\""); fi
    local log
    if log="$("$OPENSCAD_BIN" ${args[@]+"${args[@]}"} -o "$outfile" "$scad" 2>&1)"; then
        echo "  OK  ${outfile#$ROOT/}"
        # 警告があれば表示する（非多様体など、スライサーで問題になりうるもの）
        echo "$log" | grep -E '^(WARNING|ERROR)' | sed 's/^/      /' || true
    else
        echo "  NG  ${outfile#$ROOT/}"
        echo "$log" | tail -n 15 | sed 's/^/      /'
        rm -f "$outfile"
        return 1
    fi
}

for name in "${TARGETS[@]}"; do
    dir="$PROJECTS_DIR/$name"
    if [ ! -d "$dir" ]; then
        echo "エラー: プロジェクトがありません: $name" >&2
        FAILED=1
        continue
    fi
    echo "[$name]"
    mkdir -p "$dir/out"
    for scad in "$dir"/*.scad; do
        [ -e "$scad" ] || continue
        base="$(basename "$scad" .scad)"
        parts="$(sed -n 's|^[[:space:]]*//[[:space:]]*@parts:[[:space:]]*||p' "$scad" | head -n 1)"
        [ -n "$parts" ] || parts="-"
        for p in $parts; do
            if [ "$p" = "-" ]; then suffix=""; part=""
            elif [ "$p" = "all" ]; then suffix=""; part="all"
            else suffix="-$p"; part="$p"; fi
            for fmt in $FORMATS; do
                out="$dir/out/$base$suffix.$fmt"
                if ! export_one "$scad" "$out" "$part"; then
                    if [ "$fmt" = "3mf" ]; then
                        echo "      （3MF 非対応の OpenSCAD かもしれません。--stl-only で STL だけ出せます）"
                    fi
                    FAILED=1
                fi
            done
        done
    done
done

exit "$FAILED"
