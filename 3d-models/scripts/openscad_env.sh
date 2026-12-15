# =============================================================
# openscad_env.sh — export.sh / check.sh から読み込む共通設定
# =============================================================
# 設定する変数:
#   OPENSCAD_BIN  OpenSCAD の実行ファイル
#   BACKEND_ARGS  manifold バックエンドを有効にするオプション（使えなければ空）
#   OPENSCAD_VERSION  バージョン文字列（例: 2026.11-RC1）
# 探す順: 環境変数 OPENSCAD > PATH 上の openscad > /Applications/OpenSCAD*.app
# 標準は 2026 年版（CLAUDE.md）。それより古い版なら警告を出す（処理は続ける）。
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

# バージョンの確認（標準は 2026 年版）
OPENSCAD_VERSION="$("$OPENSCAD_BIN" --version 2>&1 | sed -n 's/^OpenSCAD version //p' | head -n 1)"
_OSC_YEAR="${OPENSCAD_VERSION%%.*}"
case "$_OSC_YEAR" in
    ''|*[!0-9]*) echo "警告: OpenSCAD のバージョンを読み取れません（標準は 2026 年版）" >&2 ;;
    *) if [ "$_OSC_YEAR" -lt 2026 ]; then
           echo "警告: OpenSCAD $OPENSCAD_VERSION は標準（2026 年版）より古い版です。" \
                "描画が遅く、結果が CI と違うことがあります。README の「セットアップ」を参照。" >&2
       fi ;;
esac

# manifold バックエンドの指定方法を調べる（版によってオプション名が違う）
BACKEND_ARGS=()
_OSC_HELP="$("$OPENSCAD_BIN" --help 2>&1 || true)"
if echo "$_OSC_HELP" | grep -q -- '--backend'; then
    BACKEND_ARGS=(--backend=manifold)
elif echo "$_OSC_HELP" | grep -q -- '--enable' && \
     "$OPENSCAD_BIN" --info 2>/dev/null | grep -qi manifold; then
    BACKEND_ARGS=(--enable=manifold)
fi
