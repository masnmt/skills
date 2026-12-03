#!/usr/bin/env bash
# リポジトリの PR テンプレートを探す。gen-pr-message の Step 2 から呼ばれる。
#
# GitHub がテンプレートとして読むのはリポジトリ直下・.github/・docs/ の 3 か所。
# 大文字小文字は問わない。
#
# stdout（リポジトリ root からの相対パス）:
#   template=<path>   単独のテンプレート
#   choice=<path>     .github/PULL_REQUEST_TEMPLATE/ 形式の中の 1 つ（選択肢）
#
# 終了ステータス:
#   0  1 つ以上見つかった
#   1  無い
#
# **判定は終了ステータスで行う。** 呼び出し側で find の出力を数え直さない。
set -eu

root="$(git rev-parse --show-toplevel)"
found=0

emit() { # 絶対パスを root 相対にして出す
  printf '%s=%s\n' "$1" "${2#"$root"/}"
  found=1
}

# -maxdepth 1 と根の明示を外さないこと。深さ無制限だと vendor/ や
# tests/fixtures/ の同名ファイルを拾う。docs/ が無いと find は 1 を返すので
# エラーは捨てて出力だけを見る。
while IFS= read -r p; do
  [ -n "$p" ] || continue
  if [ -d "$p" ]; then
    # 複数テンプレート形式。中の各ファイルが選択肢になる
    while IFS= read -r c; do
      [ -n "$c" ] || continue
      emit choice "$c"
    done < <(find "$p" -maxdepth 1 -type f 2>/dev/null | sort)
  else
    emit template "$p"
  fi
done < <(find "$root" "$root/.github" "$root/docs" \
              -maxdepth 1 -iname 'pull_request_template*' 2>/dev/null | sort)

[ "$found" -eq 1 ] || exit 1
