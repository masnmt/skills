#!/usr/bin/env bash
#
# edit-maintainings スキル一式を、対象リポジトリの .claude/skills/ に展開・更新する。
# setup-maintainings スキルの SKILL.md から呼ぶ。
#
# usage: deploy.sh [--layer] (--public | --private) <リポジトリのルート>   初回の展開
#        deploy.sh [--layer] <リポジトリのルート>                        2 回目以降 (更新)
#
#   --layer    レイヤー構成で展開する (初回だけ意味を持つ)。覚書をこのリポジトリでは
#              管理せず、別の git リポジトリ (覚書レイヤー) に持たせて同じ作業ツリーに重ねる。
#              公開リポジトリで、覚書は private にチームで共有したいとき用。
#              公開していなくても、既存のリポジトリを汚したくないとき (覚書のファイルや
#              コミットを足したくない・足せない) にも使う。
#              付けなければ通常構成 (覚書をコードと同じリポジトリで持つ)
#   --public   リポジトリを公開している (公開する予定がある)。初回はこれか --private が要る。
#   --private  リポジトリを公開していない。
#              覚書に固有用語を書いてよいかが変わる。展開するスキルの references/step2-write.md の
#              「書かないもの」の @DISCLOSURE@ の行を、template/disclosure/ の public.md か
#              private.md の中身で置き換える。公開範囲は後から変わりうるので、出自の記録には
#              焼き込まず、この段落 1 か所だけに置く。変わったら展開先の段落を直す
#              (このスクリプトは扱わない。2 回目以降に付けると止まる)
#
# 雛形はスキルの template/ にある実ファイル (heredoc に埋めない —
# 雛形の diff がスクリプトの diff に埋もれ、レビューも編集もしにくくなる)。
# リポジトリ固有の事情は雛形に入れない。
# 出自と展開日は、生成される MAINTAINING/edit-maintainings.md に記録される
# (構成はスキルの references/layout.md の 1 行目で分かる)。
# 展開後にそのリポジトリへ合わせる作業も、同ファイルのチェックリストにある。
#
# 構成で変わる決まりはスキルの references/layout.md の 1 ファイルに閉じ込めてある。
# 雛形のそれは通常構成の版で、レイヤー構成では template/layer/layout.md で
# 置き換える。覚書レイヤーの土台 (git dir・exclude・alias・pre-commit フック) は
# layer/attach.sh --init が作る。チームメンバーも同じ attach.sh で重ねる
# (展開したスキルの中に写しが入るので、メンバーは setup-maintainings を入れていなくてよい)。
#
# 構成は初回に選んだら変えない。再実行時は覚書レイヤーの git dir の有無 (場所は
# attach.sh --layer-dir に聞く) で構成を判定し、--layer と食い違えば止める。
# 通常構成からレイヤー構成への移行は扱わない。
#
# 展開済みのリポジトリでは、雛形の VERSION と展開先の VERSION を比べ、雛形が
# 新しければスキル内の _version-<版>/ に新版一式を、展開先と同じ構成の形で置く
# (取り込む側に構成を判定させない)。展開先はリポジトリごとに
# adapt されているので、このスクリプトは上書きしない。取り込み (マージ) は
# 対象リポジトリの Claude Code が _version-<版>/UPDATE.md に従って行う。
# 雛形を変えたら template/CHANGELOG.md の決まりで版を上げること。
#
# 終了ステータス:
#   0   展開した / 更新一式を置いた / 同版で何も要らなかった
#   1   雛形の欠落・版の矛盾・構成の食い違いなどで中止した
#   64  引数の誤り
set -eu

usage() {
  echo "usage: $0 [--layer] (--public | --private) <リポジトリのルート>  (初回)" >&2
  echo "       $0 [--layer] <リポジトリのルート>  (2 回目以降)" >&2
}

layer=0
disclosure=""
while [ $# -gt 0 ]; do
  case "$1" in
    --layer) layer=1 ;;
    --public | --private)
      if [ -n "$disclosure" ] && [ "$disclosure" != "${1#--}" ]; then
        echo "--public と --private は一緒に付けられない" >&2
        exit 64
      fi
      disclosure=${1#--}
      ;;
    -*)
      usage
      exit 64
      ;;
    *) break ;;
  esac
  shift
done
if [ $# -ne 1 ]; then
  usage
  exit 64
fi

target=$1
template="$(cd "$(dirname "$0")/.." && pwd)/template"

if [ ! -d "$target" ]; then
  echo "ディレクトリではない: $target" >&2
  exit 64
fi
for f in edit-maintainings/SKILL.md.template \
         edit-maintainings/VERSION \
         edit-maintainings/references/maintainings-checks.sh \
         edit-maintainings/references/layout.md \
         edit-maintainings/references/step2-write.md \
         layer/layout.md layer/attach.sh layer/pre-commit.sh layer/layer-pre-commit.sh \
         disclosure/public.md disclosure/private.md \
         MAINTAINING/README.md MAINTAINING/edit-maintainings.md \
         CHANGELOG.md UPDATE.md; do
  if [ ! -f "$template/$f" ]; then
    echo "雛形が欠けている: $template/$f" >&2
    exit 1
  fi
done
# 公開範囲の段落を入れる目印は 1 行だけ (無いと段落を入れられず、2 つあると両方に入る)
if [ "$(grep -c -x '@DISCLOSURE@' "$template/edit-maintainings/references/step2-write.md")" != 1 ]; then
  echo "雛形が壊れている: $template/edit-maintainings/references/step2-write.md に @DISCLOSURE@ の行が 1 つだけあること" >&2
  exit 1
fi

# .claude/skills/ はリポジトリのルートにあって初めてスキルとして読まれる。
# サブディレクトリに展開しても黙って無視されるだけなので、ここで確かめる
toplevel=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null) || toplevel=""
if [ -z "$toplevel" ]; then
  if [ "$layer" = 1 ]; then
    echo "レイヤー構成は git リポジトリが要る: $target は git リポジトリではない" >&2
    exit 64
  fi
  echo "注意: $target は git リポジトリではない。git init 前なら、ここがルートになることを確かめること" >&2
elif [ "$(cd "$target" && pwd -P)" != "$toplevel" ]; then
  echo "リポジトリのルートではない: $target (ルートは $toplevel)" >&2
  exit 64
fi

dest="$target/.claude/skills"
skill="$dest/edit-maintainings"
new_ver=$(cat "$template/edit-maintainings/VERSION")

# 覚書レイヤーの git dir。場所は attach.sh だけが知っている
layer_dir=""
if [ -n "$toplevel" ]; then
  layer_dir=$("$template/layer/attach.sh" --layer-dir "$target")
fi
has_layer=0
if [ -n "$layer_dir" ] && [ -d "$layer_dir" ]; then
  has_layer=1
fi

# 構成は repo の性質で、作業ツリーごとではない。レイヤー構成の repo の、覚書レイヤーが
# 重なっていない作業ツリー (後から足した worktree など) で展開すると、通常構成で展開して
# しまう (公開側の info/exclude は共有なので、置いたものはどちらの repo の持ち物でもなくなる)。
# --layer なら、チームの覚書と別の空の覚書レイヤーを作る。どちらも展開ではなく attach の出番
if [ -n "$toplevel" ] && [ "$has_layer" = 0 ] &&
   "$template/layer/attach.sh" --repo-layered "$target"; then
  echo "この repo はレイヤー構成だが、この作業ツリーには覚書レイヤーが重なっていない: $target" >&2
  echo "展開ではなく、覚書 repo の clone の中の attach.sh をこの作業ツリーに向けて流すこと" >&2
  echo "(手順はスキルの references/layout.md の「チームメンバーの導入」)" >&2
  exit 1
fi

install_skill() { # $1: スキル一式を置くディレクトリ, $2: 1 ならレイヤー構成の形にする
  local into="$1" skill_dir="$1/edit-maintainings"
  cp -R "$template/edit-maintainings" "$into/"
  # 雛形では SKILL.md.template の名前で持つ。SKILL.md のままだと、skills CLI が配布元のリポジトリから
  # このスキルを見つけ、`npx skills add … --skill edit-maintainings` で雛形のまま利用者のホームに入る
  # (浅い階層の SKILL.md で隠れるのは一覧だけで、名前を指定すると入る。metadata.internal も効かない)
  mv "$skill_dir/SKILL.md.template" "$skill_dir/SKILL.md"
  chmod +x "$skill_dir/references/maintainings-checks.sh"
  if [ "$2" = 1 ]; then
    cp "$template/layer/layout.md" "$skill_dir/references/layout.md"
    mkdir "$skill_dir/layer"
    cp "$template/layer/attach.sh" "$template/layer/pre-commit.sh" \
       "$template/layer/layer-pre-commit.sh" "$skill_dir/layer/"
    chmod +x "$skill_dir/layer/attach.sh" "$skill_dir/layer/pre-commit.sh" \
             "$skill_dir/layer/layer-pre-commit.sh"
  fi
}

# ---- 展開済み → 更新の判定 -------------------------------------------------

if [ -e "$skill" ]; then
  if [ -n "$disclosure" ]; then
    echo "公開範囲 (--$disclosure) は初回の展開でだけ決める。展開済みなので付けずに流すこと" >&2
    echo "公開範囲が変わったなら、展開先の references/step2-write.md の「書かないもの」の段落を直す" >&2
    exit 64
  fi
  if [ "$layer" = 1 ] && [ "$has_layer" = 0 ]; then
    echo "通常構成で展開済み。レイヤー構成への移行は扱わない" >&2
    echo "(覚書が公開の履歴に残っているので、移しても隠せない)" >&2
    exit 1
  fi
  if [ "$has_layer" = 1 ]; then
    echo "レイヤー構成で展開済み ($layer_dir)"
  fi

  if [ -f "$skill/VERSION" ]; then
    cur_ver=$(cat "$skill/VERSION")
  else
    # 版管理を入れる前の展開。全エントリが取り込み対象になる
    cur_ver="0.0.0"
    echo "注意: $skill/VERSION が無い (版管理前の展開)。$cur_ver として扱う" >&2
  fi

  if [ "$cur_ver" = "$new_ver" ]; then
    echo "同版 ($cur_ver) なので何もしない"
    for d in "$skill"/_version-*/; do
      [ -d "$d" ] || continue
      echo "ただし取り込み残りがある: $d" >&2
      echo "取り込み済みなら消し、まだなら中の UPDATE.md の手順で取り込むこと" >&2
    done
    exit 0
  fi

  newest=$(printf '%s\n%s\n' "$cur_ver" "$new_ver" | sort -V | tail -n 1)
  if [ "$newest" = "$cur_ver" ]; then
    echo "展開先 ($cur_ver) の方が雛形 ($new_ver) より新しい。setup-maintainings が古いので、npx skills update setup-maintainings -g で更新してから流すこと" >&2
    exit 1
  fi

  inbox="$skill/_version-$new_ver"
  # 前回の置き残しは積み上げず差し替える (取り込みの根拠は CHANGELOG に全部あるので、
  # 古い版の置き残しを保つ理由が無い)
  rm -rf "$skill"/_version-*
  mkdir "$inbox"
  install_skill "$inbox" "$has_layer"
  # 受け箱の step2-write.md の @DISCLOSURE@ は埋めない (展開先の段落は、そのリポジトリの
  # 公開範囲に合わせてある)。初めて「書かないもの」を取り込むときのために両方の版を置く
  cp -R "$template/MAINTAINING" "$template/disclosure" "$inbox/"
  cp "$template/CHANGELOG.md" "$template/UPDATE.md" "$inbox/"

  echo "新版 ($cur_ver → $new_ver) を置いた: $inbox"
  echo "このスクリプトは展開先を上書きしない (adapt を保つため)。"
  echo
  echo "次にやること: .claude/skills/edit-maintainings/_version-$new_ver/UPDATE.md の手順で、$cur_ver から $new_ver へ取り込む。"
  exit 0
fi

# ---- 初回の展開 -------------------------------------------------------------

if [ -z "$disclosure" ]; then
  echo "初回の展開には公開範囲が要る: 公開している (する予定がある) なら --public、していないなら --private" >&2
  echo "(覚書に固有用語を書いてよいかが変わる。利用者に聞いて決めること)" >&2
  usage
  exit 64
fi
if [ -e "$dest/MAINTAINING/edit-maintainings.md" ]; then
  echo "中途半端な状態: スキルが無いのに $dest/MAINTAINING/edit-maintainings.md がある" >&2
  echo "前回の展開の残骸なら消してからやり直すこと" >&2
  exit 1
fi
if [ "$has_layer" = 1 ]; then
  echo "中途半端な状態: スキルが無いのに覚書レイヤーがある ($layer_dir)" >&2
  echo "前回の展開の残骸なら、覚書レイヤーの中身を確かめてから消してやり直すこと" >&2
  exit 1
fi

if [ "$layer" = 1 ]; then
  # 覚書レイヤーを先に作る。公開側が持ち物を追跡しているなどで止まるなら、
  # ここで止まって何も置かない
  "$template/layer/attach.sh" --init "$target"
  layout_name="レイヤー"
else
  layout_name="通常"
fi

mkdir -p "$dest/MAINTAINING"
install_skill "$dest" "$layer"

# 公開範囲の段落を入れる。awk の -v は \ を解釈するので、段落のパスは環境変数で渡す
step2="$skill/references/step2-write.md"
DISCLOSURE_FILE="$template/disclosure/$disclosure.md" LC_ALL=C awk '
  $0 == "@DISCLOSURE@" {
    while ((getline line < ENVIRON["DISCLOSURE_FILE"]) > 0) print line
    next
  }
  { print }
' "$step2" > "$step2.tmp"
mv "$step2.tmp" "$step2"
if [ "$disclosure" = public ]; then
  disclosure_name="公開"
else
  disclosure_name="非公開"
fi

# 展開日と雛形の版を出自の記録に埋める (構成は references/layout.md の 1 行目にある)
sed -e "s/@GENERATED_DATE@/$(date +%Y-%m-%d)/" \
    -e "s/@GENERATED_VERSION@/$new_ver/" \
  "$template/MAINTAINING/edit-maintainings.md" > "$dest/MAINTAINING/edit-maintainings.md"

# レイヤー構成でも同じ扱いでよい。公開側が追跡している README.md は残り (公開側の持ち物)、
# 無ければ置いたものが覚書レイヤーの持ち物になる (attach.sh の振り分けと同じ規則)
if [ -e "$dest/MAINTAINING/README.md" ]; then
  echo "MAINTAINING/README.md は既にあるので残した"
else
  cp "$template/MAINTAINING/README.md" "$dest/MAINTAINING/"
fi

# 変数の直後に日本語が続くので ${} で囲む。macOS の bash 3.2 は `$new_ver・` の「・」の
# 1 バイト目を変数名に含め、`new_ver<バイト>: unbound variable` で止まる
echo "展開した (版 ${new_ver}・構成 ${layout_name}・公開範囲 ${disclosure_name}): $skill"
echo
echo "次にやること: .claude/skills/MAINTAINING/edit-maintainings.md の「展開後にこのリポジトリへ合わせるもの」のチェックリストを実施し、済んだ項目は消す。"
if [ "$layer" = 1 ]; then
  echo
  echo "置いたものは覚書レイヤーの持ち物なので、公開側の git status には出ない (git mt status で見る)。"
  echo "push 先の設定と覚書レイヤーの最初のコミットは、チェックリストの最後の項目にある (チェックリストも覚書レイヤーの持ち物なので、消してからコミットする)。"
fi
