# 変更記録

setup-maintainings の版ごとの変更です。新しい版を上に足します。
版は `SKILL.md` の `metadata.version` で、版ごとにタグ `setup-maintainings-v<版>` と GitHub の Release が作られます。

展開する edit-maintainings の雛形の版 (`template/edit-maintainings/VERSION`) は別に持ち、各版の節に書き添えます。
雛形の変更は [`template/CHANGELOG.md`](template/CHANGELOG.md) にあります。展開先のリポジトリは、雛形の版を比べて取り込みます。

## 1.0.2 (2026-11-30)

雛形の版は 1.7.0 のままです。展開先に置かれるものは変わりません。

- macOS 標準の bash 3.2 で、初回の展開が最後の報告の行で `unbound variable` で止まっていたのを直した (`references/deploy.sh`)。ファイルは置き終えていたが、終了コードが 0 でなく、次にやることも出ていなかった

## 1.0.1 (2026-11-30)

雛形の版は 1.7.0 のままです。展開先に置かれるものは変わりません。

- `npx skills add masnmt/skills --skill edit-maintainings` で、展開する雛形の edit-maintainings が単独のスキルとして入らないようにした。雛形では `SKILL.md.template` の名前で持ち、展開のときに `SKILL.md` にする

## 1.0.0 (2026-11-30)

masnmt/skills で公開した最初の版です。雛形の版は 1.7.0 です。

- コードの「なぜ」を `MAINTAININGS/` に書き残す edit-maintainings スキルを、リポジトリに展開する。公開範囲と構成 (通常構成・レイヤー構成) を聞いてから置き、リポジトリに合わせる作業まで進める
- 展開済みのリポジトリで呼ぶと、雛形の新しい版を置き、変更記録に従って取り込む。リポジトリでの手入れは上書きしない
- レイヤー構成のリポジトリで、まだ覚書の無い clone や worktree に、覚書の repo から重ねる
- 実行で詰まったところがあれば、報告の最後に「スキル:setup-maintainings自身への指摘」を出す。展開した edit-maintainings も同じ指摘を出す
