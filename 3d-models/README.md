# 3d-models

Bambu Lab A1 mini（PETG 中心）で印刷する部品の OpenSCAD ソース。
設計ルールは [CLAUDE.md](CLAUDE.md) を参照。

## セットアップ（macOS）

OpenSCAD が入っているか確認:

```bash
openscad --version || ls /Applications | grep -i openscad
```

Homebrew で導入する場合は、manifold バックエンド（描画・書き出しが大幅に速い）が使える
開発版スナップショットがおすすめ:

```bash
brew install --cask openscad@snapshot
```

安定版（2021.01、manifold なし・遅い）でよければ `brew install --cask openscad`。

## 使い方

```bash
# 1プロジェクトを書き出す（STL と 3MF）
scripts/export.sh clearance-test

# 全プロジェクトを書き出す
scripts/export.sh --all
```

変更したら `scripts/check.sh` で全モデルが壊れていないか確認する（PR では GitHub Actions でも実行される）。

出力は `projects/<名前>/out/` に入る（git 管理外）。Bambu Studio で開いて印刷する。

新規プロジェクトは `cp -R projects/_template projects/<名前>` で作る（詳細は CLAUDE.md）。

## プロジェクト一覧

| 名前 | 内容 |
|---|---|
| [clearance-test](projects/clearance-test/) | はめ合いクリアランス実測用のテストピース（0.15〜0.5mm） |
| [takenoko-stack](projects/takenoko-stack/) | 段重ねタケノコの置物（根元・皮3段・穂先の 5 部品を積む） |

## 共通モジュール（lib/）

| ファイル | 内容 |
|---|---|
| `lib/shapes.scad` | `rounded_box` / `rounded_tray`（角丸の箱）、`chamfered_cube`、`chamfered_cylinder`、`hole_bottom_chamfer` |
| `lib/screws.scad` | `screw_hole`（通し穴）、`countersunk_hole`（皿穴）、`nut_trap`（ナットトラップ）。M2 / M2.5 / M3 |
