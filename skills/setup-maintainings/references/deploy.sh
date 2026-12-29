#!/usr/bin/env bash
#
# edit-maintainings スキル一式を、対象リポジトリの .claude/skills/ に展開・更新する。
# setup-maintainings スキルの SKILL.md から呼ぶ。
#
# usage: deploy.sh [--layer] (--public | --private) --notes-lang (ja | en) <リポジトリのルート>   初回の展開
#        deploy.sh [--layer] <リポジトリのルート>                                             2 回目以降 (更新)
#
# 出力は英語。読むのは Claude で、利用者には会話の言語で伝える (SKILL.md)。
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
#   --notes-lang ja|en
#              覚書を書く言語。初回は要る。雛形は英語 1 本で、言語で変わるのは人の文書に入るものだけ。
#              template/notes-lang/<言語>/ の中身で、次の行を置き換える。
#                @NOTES_LANG@   (references/step2-write.md)      rules.md。言語・参照の書式・最後の節の名前
#                @NOTES_README@ (references/new-app-template.md) readme.md。MAINTAININGS/README.md の骨格
#                @GUARDRAIL@    (references/layout.md)           guardrail.md (レイヤー構成は guardrail-layer.md)
#              公開範囲と同じく、後から変えるなら展開先の段落を直す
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
  echo "usage: $0 [--layer] (--public | --private) --notes-lang (ja | en) <repository root>  (first time)" >&2
  echo "       $0 [--layer] <repository root>  (afterwards)" >&2
}

layer=0
disclosure=""
notes_lang=""
while [ $# -gt 0 ]; do
  case "$1" in
    --layer) layer=1 ;;
    --public | --private)
      if [ -n "$disclosure" ] && [ "$disclosure" != "${1#--}" ]; then
        echo "--public and --private cannot be used together" >&2
        exit 64
      fi
      disclosure=${1#--}
      ;;
    --notes-lang)
      case "${2:-}" in
        ja | en) notes_lang=$2 ;;
        *)
          echo "--notes-lang takes ja or en: ${2:-}" >&2
          exit 64
          ;;
      esac
      shift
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
  echo "Not a directory: $target" >&2
  exit 64
fi
for f in edit-maintainings/SKILL.md.template \
         edit-maintainings/VERSION \
         edit-maintainings/references/maintainings-checks.sh \
         edit-maintainings/references/layout.md \
         edit-maintainings/references/step2-write.md \
         edit-maintainings/references/new-app-template.md \
         layer/layout.md layer/attach.sh layer/pre-commit.sh layer/layer-pre-commit.sh \
         disclosure/public.md disclosure/private.md \
         notes-lang/ja/rules.md notes-lang/ja/readme.md \
         notes-lang/ja/guardrail.md notes-lang/ja/guardrail-layer.md \
         notes-lang/en/rules.md notes-lang/en/readme.md \
         notes-lang/en/guardrail.md notes-lang/en/guardrail-layer.md \
         MAINTAINING/README.md MAINTAINING/edit-maintainings.md \
         CHANGELOG.md UPDATE.md; do
  if [ ! -f "$template/$f" ]; then
    echo "The template lacks a file: $template/$f" >&2
    exit 1
  fi
done
# 差し込む目印は、それぞれ 1 行だけ (無いと入れられず、2 つあると両方に入る)
while read -r mark f; do
  if [ "$(grep -c -x "$mark" "$template/$f")" != 1 ]; then
    echo "The template is broken: $template/$f must have exactly one line $mark" >&2
    exit 1
  fi
done <<'EOF'
@DISCLOSURE@ edit-maintainings/references/step2-write.md
@NOTES_LANG@ edit-maintainings/references/step2-write.md
@NOTES_README@ edit-maintainings/references/new-app-template.md
@GUARDRAIL@ edit-maintainings/references/layout.md
@GUARDRAIL@ layer/layout.md
EOF

# .claude/skills/ はリポジトリのルートにあって初めてスキルとして読まれる。
# サブディレクトリに展開しても黙って無視されるだけなので、ここで確かめる
toplevel=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null) || toplevel=""
if [ -z "$toplevel" ]; then
  if [ "$layer" = 1 ]; then
    echo "The layered layout needs a git repository: $target is not one" >&2
    exit 64
  fi
  echo "Note: $target is not a git repository. If git init has not been run yet, confirm that this will be the root" >&2
elif [ "$(cd "$target" && pwd -P)" != "$toplevel" ]; then
  echo "Not the repository's root: $target (the root is $toplevel)" >&2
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
  echo "This repo uses the layered layout, but the notes layer is not overlaid on this working tree: $target" >&2
  echo "Do not deploy. Run the attach.sh inside a clone of the notes repo on this working tree" >&2
  echo "(the procedure is \"Adding a team member\" in the skill's references/layout.md)" >&2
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

fill() { # $1: 展開したファイル, $2: 目印の行, $3: 入れる中身のファイル
  # awk の -v は \ を解釈するので、環境変数で渡す
  MARK="$2" CONTENT="$3" LC_ALL=C awk '
    $0 == ENVIRON["MARK"] {
      while ((getline line < ENVIRON["CONTENT"]) > 0) print line
      next
    }
    { print }
  ' "$1" > "$1.tmp"
  mv "$1.tmp" "$1"
}

# ---- 展開済み → 更新の判定 -------------------------------------------------

if [ -e "$skill" ]; then
  if [ -n "$disclosure" ]; then
    echo "The disclosure (--$disclosure) is set only at the first deployment. This is already deployed, so run it without the option" >&2
    echo "If the disclosure changed, change the paragraph in \"What not to write\" in the deployed references/step2-write.md" >&2
    exit 64
  fi
  if [ -n "$notes_lang" ]; then
    echo "The language of the notes (--notes-lang) is set only at the first deployment. This is already deployed, so run it without the option" >&2
    echo "To change it, change \"Language\" in the deployed references/step2-write.md, \"Guardrail text\" in references/layout.md, and the skeleton in references/new-app-template.md" >&2
    exit 64
  fi
  if [ "$layer" = 1 ] && [ "$has_layer" = 0 ]; then
    echo "Already deployed in the standard layout. Moving to the layered layout is not supported" >&2
    echo "(the notes stay in the public history, so moving them would not hide them)" >&2
    exit 1
  fi
  if [ "$has_layer" = 1 ]; then
    echo "Already deployed in the layered layout ($layer_dir)"
  fi

  if [ -f "$skill/VERSION" ]; then
    cur_ver=$(cat "$skill/VERSION")
  else
    # 版管理を入れる前の展開。全エントリが取り込み対象になる
    cur_ver="0.0.0"
    echo "Note: $skill/VERSION is missing (deployed before versioning). Treating it as $cur_ver" >&2
  fi

  if [ "$cur_ver" = "$new_ver" ]; then
    echo "Same version ($cur_ver); nothing to do"
    for d in "$skill"/_version-*/; do
      [ -d "$d" ] || continue
      echo "But an update is still waiting: $d" >&2
      echo "Delete it if it has been taken in; otherwise take it in by following the UPDATE.md inside" >&2
    done
    exit 0
  fi

  newest=$(printf '%s\n%s\n' "$cur_ver" "$new_ver" | sort -V | tail -n 1)
  if [ "$newest" = "$cur_ver" ]; then
    echo "The deployed skill ($cur_ver) is newer than the template ($new_ver). setup-maintainings is out of date; update it with npx skills update setup-maintainings -g, then run this again" >&2
    exit 1
  fi

  inbox="$skill/_version-$new_ver"
  # 前回の置き残しは積み上げず差し替える (取り込みの根拠は CHANGELOG に全部あるので、
  # 古い版の置き残しを保つ理由が無い)
  rm -rf "$skill"/_version-*
  mkdir "$inbox"
  install_skill "$inbox" "$has_layer"
  # 受け箱の目印 (@DISCLOSURE@・@NOTES_LANG@ など) は埋めない (展開先の段落は、そのリポジトリの
  # 公開範囲と言語に合わせてある)。初めて取り込むときのために、全部の版を置く
  cp -R "$template/MAINTAINING" "$template/disclosure" "$template/notes-lang" "$inbox/"
  cp "$template/CHANGELOG.md" "$template/UPDATE.md" "$inbox/"

  echo "Placed the new version ($cur_ver -> $new_ver): $inbox"
  echo "This script does not overwrite the deployed files (to keep the repository's adaptations)."
  echo
  echo "Next: take in the changes from $cur_ver to $new_ver by following .claude/skills/edit-maintainings/_version-$new_ver/UPDATE.md."
  exit 0
fi

# ---- 初回の展開 -------------------------------------------------------------

if [ -z "$disclosure" ]; then
  echo "The first deployment needs the disclosure: --public if the repository is public (or will be), otherwise --private" >&2
  echo "(it decides whether identifying terms may be written in the notes; ask the user)" >&2
  usage
  exit 64
fi
if [ -z "$notes_lang" ]; then
  echo "The first deployment needs the language of the notes: --notes-lang ja or --notes-lang en" >&2
  echo "(propose the language of the existing CLAUDE.md and README, and let the user confirm)" >&2
  usage
  exit 64
fi
if [ -e "$dest/MAINTAINING/edit-maintainings.md" ]; then
  echo "Half-deployed state: the skill is missing, but $dest/MAINTAINING/edit-maintainings.md exists" >&2
  echo "If it is left over from an earlier deployment, delete it and start over" >&2
  exit 1
fi
if [ "$has_layer" = 1 ]; then
  echo "Half-deployed state: the skill is missing, but a notes layer exists ($layer_dir)" >&2
  echo "If it is left over from an earlier deployment, look at what is in it, then delete it and start over" >&2
  exit 1
fi

if [ "$layer" = 1 ]; then
  # 覚書レイヤーを先に作る。公開側が持ち物を追跡しているなどで止まるなら、
  # ここで止まって何も置かない
  "$template/layer/attach.sh" --init "$target"
  layout_name=layered
  guardrail="guardrail-layer.md"
else
  layout_name=standard
  guardrail="guardrail.md"
fi

mkdir -p "$dest/MAINTAINING"
install_skill "$dest" "$layer"

# 公開範囲と、覚書の言語で変わるものを入れる
fill "$skill/references/step2-write.md" @DISCLOSURE@ "$template/disclosure/$disclosure.md"
fill "$skill/references/step2-write.md" @NOTES_LANG@ "$template/notes-lang/$notes_lang/rules.md"
fill "$skill/references/new-app-template.md" @NOTES_README@ "$template/notes-lang/$notes_lang/readme.md"
fill "$skill/references/layout.md" @GUARDRAIL@ "$template/notes-lang/$notes_lang/$guardrail"

# 展開日と雛形の版を出自の記録に埋める (構成は references/layout.md の 1 行目にある)
sed -e "s/@GENERATED_DATE@/$(date +%Y-%m-%d)/" \
    -e "s/@GENERATED_VERSION@/$new_ver/" \
  "$template/MAINTAINING/edit-maintainings.md" > "$dest/MAINTAINING/edit-maintainings.md"

# レイヤー構成でも同じ扱いでよい。公開側が追跡している README.md は残り (公開側の持ち物)、
# 無ければ置いたものが覚書レイヤーの持ち物になる (attach.sh の振り分けと同じ規則)
if [ -e "$dest/MAINTAINING/README.md" ]; then
  echo "MAINTAINING/README.md already exists, so it was left as is"
else
  cp "$template/MAINTAINING/README.md" "$dest/MAINTAINING/"
fi

echo "Deployed (version $new_ver, $layout_name layout, disclosure $disclosure, notes in $notes_lang): $skill"
echo
echo "Next: work through the checklist \"To adapt to this repository after deploying\" in .claude/skills/MAINTAINING/edit-maintainings.md, and delete the items as they are done."
if [ "$layer" = 1 ]; then
  echo
  echo "The notes layer owns the placed files, so they do not appear in the public side's git status (see them with git mt status)."
  echo "Setting the push destination and the first commit of the notes layer are the last item of the checklist (the notes layer owns the checklist too, so delete it before committing)."
fi
