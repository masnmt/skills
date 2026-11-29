# setup-maintainings

コードの覚書 (`MAINTAININGS/`) を書くスキル **edit-maintainings** を、リポジトリに展開するスキルです。

覚書に書くのは、実装や経緯の事情としての「なぜ」・消さないことの注意・見送った案・まだ決まっていないことです。
仕様は README やコードから読めるようにしておき、覚書には写しません。
主な読み手は AI agent で、設定やコードを消したり既定に戻したりする前に覚書を読むよう、ガードレールを置きます。

edit-maintainings は、覚書の書き方の決まり (書く場所の選び方・1 文 1 行・見出しの引用での相互参照など) と、
その機械検査 (一覧と実ファイルの突き合わせ・リンクと引用の切れ・節の順など) を持つスキルです。
リポジトリごとに手を入れて使うので、利用者のホームには入れず、このスキルで各リポジトリへ展開します。

## インストール

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
```

**`-g` を付けて、利用者のホームに入れます。** プロジェクトに入れると `.claude/skills/setup-maintainings/` が
そのリポジトリの追跡ファイルになります (レイヤー構成では pre-commit フックがコミットを止めます)。

## 使い方

展開したいリポジトリで `/setup-maintainings` を呼びます。状態を見て、次のどれかを行います。

- **初回の展開** — 公開範囲と構成を聞いてから `.claude/skills/edit-maintainings/` を置き、
  リポジトリに合わせる作業 (ガードレールの文面・`MAINTAININGS/` の立ち上げ・参照規律の仕組み) まで進めます
- **更新** — 展開済みなら、雛形の新しい版を `.claude/skills/edit-maintainings/_version-<版>/` に置き、
  変更記録に従って取り込みます。リポジトリでの手入れは上書きしません
- **覚書を重ねる** — レイヤー構成のリポジトリで、まだ覚書が無い clone や worktree に、覚書 repo から覚書を重ねます

このスキルと、展開した edit-maintainings は、実行で詰まったところがあると、
報告の最後に「スキル自身への指摘」を出し、作者のフォームでの報告を促します。
報告先を変えたいリポジトリでは、展開した
`.claude/skills/edit-maintainings/references/self-feedback.md` の最後の 1 行を書き換えます。

雛形の新しい版を受け取るには、先にこのスキルを更新します。

```sh
npx skills update setup-maintainings -g
```

## 詳しい説明

[ドキュメントの setup-maintainings の節][docs] にあります。

- [公開範囲][disclosure] — 覚書に固有用語を書いてよいか
- [構成][layouts] — 通常構成とレイヤー構成 (`git mt`・フック・壊さないための注意)
- [初回の展開][deploy]・[更新の取り込み][update]・[チームメンバーと worktree][team]
- [覚書の書き方][writing] — 展開した edit-maintainings の決まりと機械検査
- [動作環境][requirements]

[docs]: https://masnmt.github.io/skills/setup-maintainings/
[disclosure]: https://masnmt.github.io/skills/setup-maintainings/disclosure
[layouts]: https://masnmt.github.io/skills/setup-maintainings/layouts
[deploy]: https://masnmt.github.io/skills/setup-maintainings/deploy
[update]: https://masnmt.github.io/skills/setup-maintainings/update
[team]: https://masnmt.github.io/skills/setup-maintainings/team
[writing]: https://masnmt.github.io/skills/setup-maintainings/writing
[requirements]: https://masnmt.github.io/skills/guide/requirements
