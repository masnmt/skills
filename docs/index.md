---
layout: home

hero:
  name: masnmt/skills
  text: <span class="nowrap">Claude Code 向けの</span><wbr><span class="nowrap">スキル集</span>
  tagline: <span class="nowrap">agent に長く任せても、</span><wbr><span class="nowrap">「なぜ」と「壊れていない」が</span><wbr><span class="nowrap">残るように</span>

features:
  - title: コミットスキル (gen-commit-message)
    details: Claude Code にコミットまでは任せたいけれど、「何をしたか」しか書かれないメッセージでは、後から理由を辿れなくて困っている人向けのスキルです。
    link: /gen-commit-message/
    linkText: 概要はこちら
  - title: PR スキル (gen-pr-message)
    details: Claude Code に PR まで任せたいけれど、変更の箇条書きだけの本文では、レビューする人が「なぜ」を辿れなくて困っている人向けのスキルです。
    link: /gen-pr-message/
    linkText: 概要はこちら
  - title: 覚書スキル (setup-maintainings)
    details: agent に長期の保守を任せていて、「なぜこうなっているか」が失われて困った経験がある人向けのスキルです。
    link: /setup-maintainings/
    linkText: 概要はこちら
  - title: E2E スキル (setup-e2e-cli)
    details: Playwright の E2E を、Claude Code に毎回同じ手順で、確実に回させたい人向けのスキルです。
    link: /setup-e2e-cli/
    linkText: 概要はこちら
  - title: HTTPS スキル (setup-local-https)
    details: ローカルの開発環境を、警告の出ない HTTPS で開きたい人向けのスキルです。
    link: /setup-local-https/
    linkText: 概要はこちら
  - title: グラフ開発スキル (setup-agent-graph)
    details: 機能の追加を Claude Code に任せたいけれど、調べる・決める・作る・確かめるが混ざり、終わってから抜けに気付いて困っている人向けのスキルです。
    link: /setup-agent-graph/
    linkText: 概要はこちら
---

## 呼び方

名前が言いにくいので、このドキュメントでは次のように呼んでいます。

- **コミットスキル** — gen-commit-message
- **PR スキル** — gen-pr-message
- **覚書スキル** — setup-maintainings と、それがリポジトリに展開して覚書を書くスキルをまとめて
- **E2E スキル** — setup-e2e-cli と、それが生成する E2E の仕組み (`e2e-cli.sh` と資産) をまとめて
- **HTTPS スキル** — setup-local-https
- **グラフ開発スキル** — setup-agent-graph と、それがリポジトリに展開する run-agent-graph をまとめて

## 組み合わせ

覚書スキルと E2E スキルを両方入れると、E2E が落ちて見つけた罠が覚書に残り、覚書が次の修正を速く、正しくします。
時間が経つほど、効き目は掛け算で大きくなります ([組み合わせて使う](/guide/combine))。

E2E スキルに要る Docker の環境がまだ無いなら、HTTPS スキルで先に作るとよいです。E2E スキルは、HTTPS スキルが作った compose に相乗りして E2E を回せます (PHP のサイトや静的なファイルの構成)。

## 更新の知らせ

skills CLI は自動更新の仕組みがないので、更新があったときの通知方法は [更新を知らせる](/guide/install#更新を知らせる) を参考にしてください。
