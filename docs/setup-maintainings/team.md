# チームメンバーと worktree

レイヤー構成のリポジトリでは、覚書は別の private repo にあります。
新しく clone した作業ツリーや、`git worktree add` した先には、覚書がありません。
そこに覚書を重ねる手順です。

## /setup-maintainings で重ねる

覚書の無い作業ツリーで `/setup-maintainings` を呼び、「チームの覚書 repo に加わる」を選びます。
worktree では自動でこの経路になります。

1. 覚書の repo の URL を聞かれる
2. 覚書の repo を一時ディレクトリに clone する
3. clone の中の `.claude/skills/edit-maintainings/layer/attach.sh` (覚書レイヤーを作業ツリーに重ねるスクリプト) に、作業ツリーのルートを渡して流す
4. 一時ディレクトリを消す

**展開スクリプトは流しません。** 空の覚書レイヤーを作ると、チームの覚書と別のものになるためです。
attach.sh は、このスキルの雛形のものではなく、clone の中のものを使います。チームが取り込んでいる版に揃うためです。

## 手で重ねる

覚書の repo に読み書きできるメンバーなら、スキルを使わずにも重ねられます。

```sh
git clone <覚書の repo> /tmp/memo
/tmp/memo/.claude/skills/edit-maintainings/layer/attach.sh <作業ツリーのルート>
rm -rf /tmp/memo
```

元のリポジトリ (公開側) の作業ツリーに同じパスのファイルが既にあると、attach.sh は何も変えずに止まります。

## worktree の注意

- worktree の覚書レイヤーは `.git/layers/worktrees/<worktree の名前>.git` に置かれます
- `git worktree remove` では消えません。push していない覚書を失わないためです。要らなくなったら手で消します。
  同じ名前で worktree を作り直すと引き継ぎます
- `git worktree move` した後は、移した先で `.claude/skills/edit-maintainings/layer/attach.sh --init .` を流します
