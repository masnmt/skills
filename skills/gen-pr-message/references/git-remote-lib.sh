# shellcheck shell=bash
# base-branch.sh と push-branch.sh が source する共通部分。単体では使わない。
# shebang を持たないので、shellcheck には上の directive で対象シェルを伝える。
#
# 前置詞の導出をここ 1 か所に置いてある。**両方にコピーしないこと。**
# 以前は指示部の散文で「git@<host>: を置き換える」と書いてあり、`git@` の無い
# remote (`github-host:owner/repo`) で置換が起きずに復旧経路が死んでいた。

# 非対話に固定する。パスフレーズや資格情報を聞かれると復帰できない。
export GIT_TERMINAL_PROMPT=0
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes"

# source した側で使うため、この file 内では参照されない
# shellcheck disable=SC2034
readonly HTTPS_BASE='https://github.com/'

# insteadOf に渡す前置詞を stdout に出す。導けなければ 1 を返す。
https_prefix() {
  local url="$1" rest
  case "$url" in
    ssh://*)
      rest="${url#*://}"
      printf '%s://%s/\n' "${url%%://*}" "${rest%%/*}"
      ;;
    *://*)
      # https / http / file / git など。読み替える意味がない
      return 1
      ;;
    *:*)
      # scp 形式。最初の : までをそのまま使う。git@ の有無を問わない
      printf '%s:\n' "${url%%:*}"
      ;;
    *)
      return 1
      ;;
  esac
}

# URL からホスト部を取り出す。導けなければ 1 を返す。
remote_host() {
  local url="$1" rest
  case "$url" in
    ssh://*) rest="${url#*://}"; rest="${rest%%/*}"; printf '%s\n' "${rest##*@}" ;;
    *://*)   return 1 ;;
    *:*)     rest="${url%%:*}";  printf '%s\n' "${rest##*@}" ;;
    *)       return 1 ;;
  esac
}

# そのホストが実際に github.com 宛てかを見る。
# **URL の文字列だけで判定しないこと。** ホスト別名 (github-host など) は
# ~/.ssh/config で別の HostName を指すので、名前からは分からない。
# `ssh -G` はローカルの設定を読むだけで通信しない。
is_github_host() {
  local h="$1" real
  real="$(ssh -G "$h" 2>/dev/null | awk '/^hostname /{print $2; exit}')" || real=""
  [ -n "$real" ] || real="$h"
  case "$real" in
    github.com | ssh.github.com) return 0 ;;
    *) return 1 ;;
  esac
}

# 認証の失敗かを判定する。
# `fatal: Could not read from remote repository.` は認証失敗でも
# 「リポジトリが無い」でも出るので使わない (実測)。
is_auth_error() {
  case "$1" in
    *"Permission denied ("* | *"Authentication failed"* | \
    *"could not read Username"* | *"terminal prompts disabled"* | \
    *"Host key verification failed"*)
      return 0 ;;
    *) return 1 ;;
  esac
}

# HTTPS へ読み替えて再試行できるか。できれば前置詞を stdout に出す。
#
# **github.com 宛てのときだけ許すこと。** HTTPS_BASE は github.com 固定で、借りる
# 資格情報も `gh auth setup-git` が https://github.com に登録したもの。別ホストで
# 読み替えると、無関係なリモートのブランチを github.com へ送ることになる。
https_retry_prefix() {
  local url host
  command -v gh >/dev/null 2>&1 || return 1
  url="$(git remote get-url origin 2>/dev/null)" || return 1
  host="$(remote_host "$url")" || return 1
  is_github_host "$host" || return 1
  https_prefix "$url"
}
