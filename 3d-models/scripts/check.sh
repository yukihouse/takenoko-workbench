#!/usr/bin/env bash
# =============================================================
# check.sh — 全モデルの自動チェック（GitHub Actions でも実行される）
# =============================================================
# 使い方（3d-models/ のどこから実行してもよい）:
#   scripts/check.sh
#
# チェック内容:
#   1. tests/*.scad と、全プロジェクト（_template 含む）の .scad の全 @parts を
#      STL に書き出し、ERROR / WARNING が出ないこと
#      （assert() の失敗もここで検出される）
#   2. 書き出した STL が造形サイズ内・底面 z=0・閉じた立体であること、
#      45° を超えるオーバーハングがないこと（scripts/check_stl.py）
#      .scad に "// @supports: <理由>" 行があれば、オーバーハングは注意の表示だけにする
#
# 書き出し先は一時ディレクトリなので、out/ は変更しない。
# 失敗が1つでもあれば終了コード 1。
# =============================================================
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/scripts/openscad_env.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "OpenSCAD: $OPENSCAD_VERSION ($OPENSCAD_BIN) ${BACKEND_ARGS[*]:-(manifold なし)}"

FAILED=0
STLS=()
ALLOW_ARGS=()   # @supports 行のある .scad の STL（オーバーハングを許す）

render() {  # $1=scad $2=出力名 $3=part（空なら指定なし）
    local scad="$1" name="$2" part="$3"
    local out="$TMP/$name.stl"
    local args=()
    if [ ${#BACKEND_ARGS[@]} -gt 0 ]; then args+=("${BACKEND_ARGS[@]}"); fi
    if [ -n "$part" ]; then args+=(-D "part=\"$part\""); fi
    local log rc=0
    log="$("$OPENSCAD_BIN" ${args[@]+"${args[@]}"} -o "$out" "$scad" 2>&1)" || rc=$?
    # 版によっては assert 失敗でも終了コード 0 なので、出力も見る
    if [ "$rc" -ne 0 ] || echo "$log" | grep -qE '^(ERROR|WARNING)'; then
        echo "  NG  ${scad#$ROOT/} ${part:+(part=$part)}"
        echo "$log" | grep -E '^(ERROR|WARNING|TRACE)' | head -n 15 | sed 's/^/      /' || true
        FAILED=1
    else
        echo "  OK  ${scad#$ROOT/} ${part:+(part=$part)}"
        STLS+=("$out")
        if grep -qE '^[[:space:]]*//[[:space:]]*@supports:' "$scad"; then
            ALLOW_ARGS+=(--allow-overhang "$out")
        fi
    fi
}

echo "[1/2] 描画"
for scad in "$ROOT"/tests/*.scad; do
    [ -e "$scad" ] || continue
    render "$scad" "tests-$(basename "$scad" .scad)" ""
done
for dir in "$ROOT"/projects/*/; do
    project="$(basename "$dir")"
    for scad in "$dir"*.scad; do
        [ -e "$scad" ] || continue
        base="$(basename "$scad" .scad)"
        parts="$(sed -n 's|^[[:space:]]*//[[:space:]]*@parts:[[:space:]]*||p' "$scad" | head -n 1)"
        if [ -z "$parts" ]; then
            render "$scad" "$project-$base" ""
        else
            for p in $parts; do
                render "$scad" "$project-$base-$p" "$p"
            done
        fi
    done
done

echo "[2/2] STL の検査"
if [ ${#STLS[@]} -gt 0 ]; then
    python3 "$ROOT/scripts/check_stl.py" --max-size 175 --max-overhang 45 \
        ${ALLOW_ARGS[@]+"${ALLOW_ARGS[@]}"} "${STLS[@]}" || FAILED=1
fi

if [ "$FAILED" -eq 0 ]; then echo "すべて合格"; else echo "失敗あり"; fi
exit "$FAILED"
