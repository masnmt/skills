# edit-maintainings スキルの更新手順

setup-maintainings スキル (`/setup-maintainings`) が、このディレクトリ
（`.claude/skills/edit-maintainings/_version-<版>/`）に新版の雛形一式を置いたときに
読む手順。読み手は、このリポジトリで作業する Claude Code。

## やらないこと

**丸ごと上書きしない。** 展開先の `edit-maintainings/` と `MAINTAINING/` は
このリポジトリに合わせて手が入っている（規約の書き換え・検査の調整）。新旧の diff には
「上流の変更」と「その手入れ」が混ざって出るので、diff を根拠に上書きすると手入れが
黙って消える。取り込みの根拠は [`CHANGELOG.md`](CHANGELOG.md) の記載だけ。

## 手順

1. **版を突き合わせる。**

   ```bash
   cat .claude/skills/edit-maintainings/VERSION                              # 現在の版
   cat .claude/skills/edit-maintainings/_version-*/edit-maintainings/VERSION # 新しい版
   ```

2. **MAJOR（最初の桁）が動いていたら、ここで止める。** 変更記録の適用では
   取り込めない。再展開して adapt をやり直すかは利用者が決めることなので、報告して
   指示を待つ。

3. **CHANGELOG.md の「現在の版より後」の節だけを、古い方から順に適用する。**
   このディレクトリの新版ファイルはコピー元・参照として使う。展開先で adapt されている
   箇所とぶつかったら、機械的に潰さず、adapt の意図を展開先の
   `MAINTAINING/edit-maintainings.md` で確かめてから両立させる。両立の形に迷ったら
   利用者に聞く。

4. `.claude/skills/edit-maintainings/VERSION` を新しい版に書き換える。

5. 展開先の `MAINTAINING/edit-maintainings.md` の出自の記録に、
   「YYYY-MM-DD に雛形 <旧版> → <新版> を取り込んだ」を追記する。取り込み方で
   判断したこと（adapt と両立させた箇所など）があれば理由ごと書く。

6. 参照規律のテストや `references/maintainings-checks.sh` があるなら流し、通ることを
   確かめる。展開先の `references/layout.md` に「更新を取り込んだ後にやること」の節が
   あれば、それも行う（構成によって違う）。

7. **この `_version-<版>/` ディレクトリを消す。** 残すと次にスキルを使うとき、agent が
   新旧 2 つの SKILL.md を見て混乱する。

## このディレクトリの中身

- `edit-maintainings/` … 新版のスキル一式（`VERSION` を含む）。展開先と同じ構成の形で
  置いてある（`references/layout.md` は展開先と同じ構成の版）
- `MAINTAINING/` … 新版の出自記録の雛形。`@GENERATED_DATE@` などのプレースホルダは
  未展開のまま。参照専用で、展開先の同名ファイルを置き換えるものではない
- `disclosure/` … `edit-maintainings/references/step2-write.md` の「書かないもの」に入る段落の、
  公開範囲ごとの版（`public.md`・`private.md`）。受け箱の step2 の `@DISCLOSURE@` の行は
  未展開のまま。展開先の段落はそのリポジトリの公開範囲に合わせてあるので、置き換えない
- `CHANGELOG.md` / `UPDATE.md` … この記録と手順
