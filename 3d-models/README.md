# 3d-models

Bambu Lab A1 mini（PETG 中心）で印刷する部品の OpenSCAD ソース。
設計ルールは [CLAUDE.md](CLAUDE.md) を参照。

## セットアップ（macOS）

**OpenSCAD は 2026 年版を標準とする**（CI も同じ版で動く。詳細は [CLAUDE.md](CLAUDE.md)）。
2026 年版は manifold バックエンドが標準で、描画・書き出しが 2021.01 より大幅に速い。

入っている版を確認:

```bash
openscad --version || /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD --version
```

`OpenSCAD version 2026.…` と出ればよい。入っていない・古い場合は次のどちらかで入れる。

- **CI と同じ版（おすすめ）**: [files.openscad.org/rc/](https://files.openscad.org/rc/) から
  `OpenSCAD-2026.11-RC1.dmg` をダウンロードして /Applications に入れる。
- **Homebrew**: 開発版スナップショット（2026 年版の毎日のビルド）を入れる。

  ```bash
  brew install --cask openscad@snapshot
  ```

`brew install --cask openscad`（2021.01）は古いので使わない。
スクリプトは 2026 年より古い版を見つけると警告を出す。

## 使い方

```bash
# 1プロジェクトを書き出す（STL と 3MF）
scripts/export.sh clearance-test

# 全プロジェクトを書き出す
scripts/export.sh --all
```

変更したら `scripts/check.sh` で全モデルが壊れていないか確認する（PR では GitHub Actions でも実行される）。
外寸・底面 z=0・閉じた立体であることに加えて、45° を超えるオーバーハングがないかも検査する。

出力は `projects/<名前>/out/` に入る（git 管理外）。Bambu Studio で開いて印刷する。

新規プロジェクトは `cp -R projects/_template projects/<名前>` で作る（詳細は CLAUDE.md）。

## プロジェクト一覧

| 名前 | 内容 |
|---|---|
| [clearance-test](projects/clearance-test/) | はめ合いクリアランス実測用のテストピース（0.15〜0.5mm） |
| [takenoko](projects/takenoko/) | リアルなタケノコの置物（単色・1部品・中空） |
| [minicar](projects/minicar/) | 転がるミニカー（セダンと丸いバスの2種。車体は左右2つ割り・タイヤ4・車軸2。接着剤なしで組める） |

## 共通モジュール（lib/）

| ファイル | 内容 |
|---|---|
| `lib/shapes.scad` | `rounded_box` / `rounded_tray`（角丸の箱）、`chamfered_cube`、`chamfered_cylinder`、`hole_bottom_chamfer` |
| `lib/screws.scad` | `screw_hole`（通し穴）、`countersunk_hole`（皿穴）、`nut_trap`（ナットトラップ）。M2 / M2.5 / M3 |
