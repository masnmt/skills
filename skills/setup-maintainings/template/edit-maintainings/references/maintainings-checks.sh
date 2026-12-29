#!/usr/bin/env bash
# Machine checks for MAINTAININGS/. Called from Step 3 of edit-maintainings.
#
# usage:
#   maintainings-checks.sh <MAINTAININGS directory> [<directory> ...]
#
# Checks (printed only when there are findings):
#   1. The list in README.md against the actual files (listed but missing / present but not listed)
#   2. Broken links `](file.md)`
#   3. Broken quoted references: `](file.md), "quotation"` in English, `](file.md) の「引用」` in Japanese
#      (no such file / the quoted text is not there)
#   4. Anchor links `](file.md#...)` (not allowed; when broken, neither 2 nor 3 catches them)
#      2 to 4 do not look inside code (code fences, and code spans containing `](`). Those describe the form or are
#      examples, not references
#   5. Whether another section follows "Not yet decided" (「まだ決まっていないこと」 in Japanese)
#   6. The length of files with 300 lines or more (a report, not a failure; candidates for "Condensing" in step2)
#   7. The length of CLAUDE.md at the repository's root when it has 100 lines or more (a report, not a failure.
#      It is a permanent tax loaded every session, and the more rules there are, the weaker each one gets)
#   8. Broken pointers from the guardrail file (no such file / the quoted text is not there).
#      It looks at all of these that exist: the neighboring CLAUDE.md (in the parent directory of MAINTAININGS),
#      which points with `MAINTAININGS/file.md`, "quotation", and .claude/rules/*.md at the repository's root, which
#      point with `<path from the root>/MAINTAININGS/file.md`, "quotation". Claude Code reads both as instructions,
#      and the layout is not determined here. The Japanese form, `MAINTAININGS/file.md` の「引用」, is treated the same
#
# It does not determine the language, and always looks at both forms. If it looked at only one, broken references
# written in the other would print nothing, which cannot be told from passing.
#
# For each directory it first prints `=== <dir> ===`, followed by the findings if there are any.
# If there is no `=== ` at all, the checks did not run (the same convention as md-checks.sh).
# Only check 7 looks at the repository rather than the given directories, so a `=== <root>/CLAUDE.md ===` block comes
# last (not printed outside git or without a CLAUDE.md).
#
# It looks only at the named directories, so it does not use rg (no need to care about .gitignore, grep is enough,
# and it works where the team has no rg).
#
# Exit status:
#   0   It ran (with or without findings)
#   64  No arguments, or not a directory
#
# **Do not add set -e.** grep exits with 1 when nothing matches, so it would stop at the first file without findings,
# which cannot be told from finishing normally (the same decision as md-checks.sh).
set -u

if [ "$#" -eq 0 ]; then
  echo "usage: maintainings-checks.sh <MAINTAININGS directory> [<directory> ...]" >&2
  exit 64
fi

for dir in "$@"; do
  if [ ! -d "$dir" ]; then
    echo "Not a directory: $dir" >&2
    exit 64
  fi
done

# The patterns contain multibyte characters (「」), which break in some environments when the locale is C.
# Fix it to UTF-8. The name differs between systems (C.UTF-8 in glibc; macOS lacks it and has en_US.UTF-8, etc.),
# so look for one that exists. If none does, go on with the current locale
for loc in C.UTF-8 C.utf8 en_US.UTF-8; do
  if locale -a 2>/dev/null | grep -qixF "$loc"; then
    export LC_ALL="$loc"
    break
  fi
done

print_findings() { # $1: label, stdin: lines of findings (prints nothing when empty)
  local label="$1" body
  body=$(cat)
  if [ -n "$body" ]; then
    printf '%s\n' "$label"
    printf '%s\n' "$body" | sed 's/^/  /'
  fi
}

check_listing() { # $1: dir. The list in README (its first code fence) against the actual files
  local dir="$1" listed actual f
  listed=$(awk '/^```/ { n++; next } n == 1 { print $1 }' "$dir/README.md" \
    | grep -E '\.md$' | grep -v '^README\.md$' | sort -u)
  # -printf of find is a GNU extension that macOS (BSD find) lacks. List with a glob
  actual=$(for f in "$dir"/*.md; do
             [ -f "$f" ] || continue
             f=$(basename "$f")
             if [ "$f" != README.md ]; then printf '%s\n' "$f"; fi
           done | sort)

  comm -23 <(printf '%s\n' "$listed") <(printf '%s\n' "$actual") | sed '/^$/d' \
    | print_findings 'Listed in README, but the file does not exist'
  comm -13 <(printf '%s\n' "$listed") <(printf '%s\n' "$actual") | sed '/^$/d' \
    | print_findings 'The file exists, but is not listed in README'
}

code_free() { # $1: file. Prints the text checks 2 to 4 read (with what is inside code removed)
  # Link forms inside code describe the form or are examples, not references. Picking them up reports a freshly
  # started README.md that says "write it as a link (`[<area>.md](<area>.md)`)" as having a broken link (measured).
  # Only lines in code fences and code spans containing `](` are removed. Quoted headings can contain code spans
  # ("Handling `--force`", etc.), so removing every span would break the matching of quotations.
  # Spans are paired as in CommonMark: closed by a run of the same number of backquotes as the opening
  # (there are nested ones like `` `a` ``, and a single regular expression pairs them wrongly)
  awk '
    function strip(s,    out, run, after, tail, body, closed) {
      out = ""
      while (match(s, /`+/)) {
        out = out substr(s, 1, RSTART - 1)
        run = substr(s, RSTART, RLENGTH)
        after = substr(s, RSTART + RLENGTH)
        tail = after; body = ""; closed = 0
        while (match(tail, /`+/)) {
          if (RLENGTH == length(run)) {
            body = body substr(tail, 1, RSTART - 1)
            tail = substr(tail, RSTART + RLENGTH)
            closed = 1
            break
          }
          body = body substr(tail, 1, RSTART + RLENGTH - 1)
          tail = substr(tail, RSTART + RLENGTH)
        }
        if (!closed) { out = out run; s = after; continue }
        if (index(body, "](") == 0) out = out run body run
        s = tail
      }
      return out s
    }
    /^[ \t]*```/ { fence = !fence; next }
    !fence { print strip($0) }
  ' "$1"
}

check_links() { # $1: dir, $2: file. Whether the targets of `](file.md)` exist
  local dir="$1" f="$2" base link
  base=$(basename "$f")
  code_free "$f" | grep -oE '\]\([^)#]+\.md' | sed 's/^](//' | sort -u \
    | while IFS= read -r link; do
        case "$link" in *://*) continue ;; esac
        if [ ! -e "$dir/$link" ]; then
          printf '%s: ](%s)\n' "$base" "$link"
        fi
      done
}

unquote() { # $1: the quotation part of a reference (`, "..."` or ` の「…」`). Prints the string to match
  local q
  case "$1" in
    ', "'*)
      q=${1#', "'}
      printf '%s' "${q%\"}"
      ;;
    *)
      # By convention a quotation inside the quotation becomes 『』, so turn it back into 「」
      q=${1#*「}
      printf '%s' "${q%」}" | sed 's/『/「/g; s/』/」/g'
      ;;
  esac
}

has_quote() { # $1: target file, $2: the quotation part of a reference. Whether the quoted text is there
  # Remove link references with the same quotation before searching. A reference to its own file would otherwise pass
  # even after the heading is gone, because the quoted text matches the line of the reference itself
  QUOTE=".md)$2" awk '
    BEGIN { q = ENVIRON["QUOTE"] }
    { while ((i = index($0, q)) > 0) $0 = substr($0, 1, i - 1) substr($0, i + length(q)); print }
  ' "$1" | grep -F -- "$(unquote "$2")" > /dev/null
}

check_quotes() { # $1: dir, $2: file. Whether the quotation in a reference is in the target file
  local dir="$1" f="$2" base ref target
  base=$(basename "$f")
  # Not limited to headings. Open items and passages of the text are quoted in practice (measured), and the invariant
  # to keep is "the quoted text matches in rg at the target"
  code_free "$f" | grep -oE '\]\([^)#]+\.md\)( の「[^」]+」|, "[^"]+")' | sort -u \
    | while IFS= read -r ref; do
        target=${ref#*](}
        target=${target%%)*}
        if [ ! -f "$dir/$target" ]; then
          printf '%s: %s (no such file)\n' "$base" "$ref"
        elif ! has_quote "$dir/$target" "${ref#*)}"; then
          printf '%s: %s (the quoted text is not in that file)\n' "$base" "$ref"
        fi
      done
}

check_anchors() { # $1: file. The anchor form `](file.md#...)` is not allowed
  local f="$1" base
  base=$(basename "$f")
  # References to a heading are written as a link plus the quoted heading. Anchors for non-ASCII headings vary between
  # renderers, and `[^)#]` excludes them, so they pass through both check 2 and check 3.
  # Allowing a form that cannot be matched leaves a hole in the net, so report the form itself
  code_free "$f" | grep -oE '\]\([^)]*\.md#[^)]*\)' | sort -u \
    | while IFS= read -r link; do
        printf '%s: %s\n' "$base" "$link"
      done
}

check_size() { # $1: dir. Reports long files. Not a failure (a trigger for condensing)
  # The threshold of 300 is a choice. With one sentence per line, the number of lines is about the number of sentences
  local dir="$1" f n
  for f in "$dir"/*.md; do
    [ -f "$f" ] || continue
    n=$(wc -l < "$f")
    if [ "$n" -ge 300 ]; then
      printf '%s: %d lines\n' "$(basename "$f")" "$n"
    fi
  done
}

check_pointers() { # $1: dir, $2: guardrail file, $3: path to dir as seen from it, $4: name to print
  # <path>/file.md and the quotation, as pointed to from the guardrail file. The form is in references/layout.md,
  # "Guardrail file". Picks up both the backquoted form (`MAINTAININGS/db.md`, "...") and the link form
  # ([...](MAINTAININGS/db.md), "..."), and the same in Japanese.
  # For references to a file without a quotation, it still checks that the file exists.
  # If the character just before is part of a path, it is a MAINTAININGS somewhere else (../other/MAINTAININGS/, or
  # apps/web/MAINTAININGS/ as seen from the guardrail file at the root), so leave it out.
  local dir="$1" guard="$2" prefix="$3" name="$4" re hit lineno ref target rest
  [ -f "$guard" ] || return 0
  # The path goes into a regular expression, so escape metacharacters that can appear in directory names
  re=$(printf '%s' "$prefix" | sed 's/[][\.*^$+?(){}|]/\\&/g')
  grep -noE "(^|[^A-Za-z0-9_./-])$re/[A-Za-z0-9_.-]+\\.md(\`?\\)?( の「[^」]+」|, \"[^\"]+\"))?" "$guard" \
    | while IFS= read -r hit; do
        lineno=${hit%%:*}
        ref=${hit#*:}
        ref=${ref#"${ref%%"$prefix"/*}"}
        target=${ref#"$prefix"/}
        rest=${target#*.md}
        target=${target%"$rest"}
        if [ ! -f "$dir/$target" ]; then
          printf '%s:%s: %s (no such file)\n' "$name" "$lineno" "$ref"
          continue
        fi
        [ -n "$rest" ] || continue
        rest=${rest#\`}
        rest=${rest#)}
        if ! has_quote "$dir/$target" "$rest"; then
          printf '%s:%s: %s (the quoted text is not in that file)\n' "$name" "$lineno" "$ref"
        fi
      done
}

check_rules_pointers() { # $1: dir. From .claude/rules/*.md at the repository's root
  # Let git find the root and the path from it, starting from the given dir (unlike check 7, this looks at the target's
  # repo, not at where it was called). Silently skip outside git, when dir is the root itself, or without rules
  local dir="$1" out root rel f
  out=$(git -C "$dir" rev-parse --show-toplevel --show-prefix 2>/dev/null) || return 0
  # If the path is empty (dir is the root), the whole second line is missing
  case "$out" in *$'\n'*) ;; *) return 0 ;; esac
  root=${out%%$'\n'*}
  rel=${out#*$'\n'}
  rel=${rel%/}
  for f in "$root"/.claude/rules/*.md; do
    [ -f "$f" ] || continue
    check_pointers "$dir" "$f" "$rel" ".claude/rules/$(basename "$f")"
  done
}

check_pending_last() { # $1: file. Whether "Not yet decided" (「まだ決まっていないこと」) is the last section
  local f="$1" last
  grep -qE '^## (まだ決まっていないこと|Not yet decided)' "$f" || return 0
  last=$(grep '^## ' "$f" | tail -1 | sed 's/[[:space:]]*$//')
  case "$last" in
    '## まだ決まっていないこと' | '## Not yet decided') ;;
    *) printf '%s (the last section is "%s")\n' "$(basename "$f")" "${last#\#\# }" ;;
  esac
}

for dir in "$@"; do
  dir=${dir%/}
  printf '=== %s ===\n' "$dir"

  if [ ! -f "$dir/README.md" ]; then
    echo 'There is no README.md (the list cannot be checked)'
  else
    check_listing "$dir"
  fi

  for f in "$dir"/*.md; do
    check_links "$dir" "$f"
  done | print_findings 'Broken links'

  for f in "$dir"/*.md; do
    check_quotes "$dir" "$f"
  done | print_findings 'Broken quoted references'

  for f in "$dir"/*.md; do
    check_anchors "$f"
  done | print_findings 'Anchor links (not allowed; write a link plus the quoted heading)'

  for f in "$dir"/*.md; do
    check_pending_last "$f"
  done | print_findings 'Another section comes after "Not yet decided" (「まだ決まっていないこと」)'

  check_pointers "$dir" "$(dirname "$dir")/CLAUDE.md" MAINTAININGS CLAUDE.md \
    | print_findings 'Broken pointers from the neighboring CLAUDE.md'
  check_rules_pointers "$dir" | print_findings 'Broken pointers from .claude/rules/'

  check_size "$dir" | print_findings 'Files with 300 lines or more (candidates for condensing; not a failure)'
done

# Check 7: reports a CLAUDE.md that has grown large. Its place cannot be decided from any MAINTAININGS directory, so
# look at the git root. Silently skip without git or outside a repository (the other checks do not depend on git, so
# they hold without this one).
# The threshold of 100 is a choice. CLAUDE.md is wrapped prose, so the number of lines is only a rough proxy for size
root=$(git rev-parse --show-toplevel 2>/dev/null || true)
if [ -n "$root" ] && [ -f "$root/CLAUDE.md" ]; then
  printf '=== %s ===\n' "$root/CLAUDE.md"
  n=$(wc -l < "$root/CLAUDE.md")
  if [ "$n" -ge 100 ]; then
    printf '%d lines\n' "$n" \
      | print_findings '100 lines or more (a candidate for condensing; not a failure. For what is not a rule, see the gate in step1)'
  fi
fi
