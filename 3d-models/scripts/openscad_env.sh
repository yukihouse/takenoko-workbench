# =============================================================
# openscad_env.sh — export.sh / check.sh から読み込む共通設定
# =============================================================
# 設定する変数:
#   OPENSCAD_BIN  OpenSCAD の実行ファイル
#   BACKEND_ARGS  manifold バックエンドを有効にするオプション（使えなければ空）
# 探す順: 環境変数 OPENSCAD > PATH 上の openscad > /Applications/OpenSCAD*.app
# =============================================================

find_openscad() {
    if [ -n "${OPENSCAD:-}" ]; then echo "$OPENSCAD"; return; fi
    if command -v openscad >/dev/null 2>&1; then command -v openscad; return; fi
    for app in /Applications/OpenSCAD.app /Applications/OpenSCAD-Nightly.app /Applications/OpenSCAD*.app; do
        if [ -x "$app/Contents/MacOS/OpenSCAD" ]; then echo "$app/Contents/MacOS/OpenSCAD"; return; fi
    done
    echo "エラー: OpenSCAD が見つかりません。README の「セットアップ」を参照してください。" >&2
    return 1
}
OPENSCAD_BIN="$(find_openscad)" || exit 1

# manifold バックエンドの指定方法を調べる（版によってオプション名が違う）
BACKEND_ARGS=()
_OSC_HELP="$("$OPENSCAD_BIN" --help 2>&1 || true)"
if echo "$_OSC_HELP" | grep -q -- '--backend'; then
    BACKEND_ARGS=(--backend=manifold)
elif echo "$_OSC_HELP" | grep -q -- '--enable' && \
     "$OPENSCAD_BIN" --info 2>/dev/null | grep -qi manifold; then
    BACKEND_ARGS=(--enable=manifold)
fi
