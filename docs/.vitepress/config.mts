import { readFileSync } from 'node:fs'
import { defineConfig } from 'vitepress'

// スキルの版は skills/<名前>/SKILL.md の frontmatter の metadata.version だけにある (CONTRIBUTING.md の「版」)。
// build のたびにそこから読む。読めなければ build を止める (古い版を出し続けないため)
const versionOf = (skill: string) => {
  const text = readFileSync(new URL(`../../skills/${skill}/SKILL.md`, import.meta.url), 'utf-8')
  const fm = text.match(/^---\n([\s\S]*?)\n---\n/)?.[1] ?? ''
  let inMeta = false
  for (const line of fm.split('\n')) {
    if (/^metadata:\s*$/.test(line)) { inMeta = true; continue }
    if (inMeta && /^[^\s#]/.test(line)) inMeta = false
    const m = inMeta ? line.match(/^\s+version:\s*"([^"]+)"\s*$/) : null
    if (m) return m[1]
  }
  throw new Error(`skills/${skill}/SKILL.md に metadata.version が無い`)
}

// ページの置き場所 (最初のディレクトリ) から、h1 の上に添える表示と、タブの名前に足す呼び方を決める。
// ページの h1 には書かない。ここで自動で差し込むので、ページを足しても書き忘れない。
// スキルの節には版も並べる
const sections: Record<string, { label: string; nick?: string; version?: string }> = {
  'gen-commit-message': { label: 'gen-commit-message', nick: 'コミットスキル', version: versionOf('gen-commit-message') },
  'setup-maintainings': { label: 'setup-maintainings', nick: '覚書スキル', version: versionOf('setup-maintainings') },
  'setup-e2e-cli': { label: 'setup-e2e-cli', nick: 'E2E スキル', version: versionOf('setup-e2e-cli') },
  guide: { label: '全体のガイド' },
}
const sectionOf = (relativePath?: string) =>
  relativePath ? sections[relativePath.split('/')[0]] : undefined

// GitHub Pages のプロジェクトサイト (https://masnmt.github.io/skills/) に出す。
// このファイルは公開側の語の検査の例外の外にあるので、サイドバーの文言に、
// setup-maintainings が展開するスキルの名前や覚書の置き場所の名前を書かないこと。
export default defineConfig({
  lang: 'ja-JP',
  title: 'masnmt/skills',
  description: 'ソフトウェア開発の作業で使う、Claude Code 向けのスキル集',
  base: '/skills/',
  cleanUrls: true,
  lastUpdated: true,

  markdown: {
    config(md) {
      // 最初の h1 の開きタグの直後に <span class="page-label"> を出す。
      // タブの名前は VitePress が h1 のトークンから取るので、出力の段で足せば混ざらない
      const open = md.renderer.rules.heading_open
      md.renderer.rules.heading_open = (tokens, idx, options, env, self) => {
        const html = open ? open(tokens, idx, options, env, self) : self.renderToken(tokens, idx, options)
        if (tokens[idx].tag !== 'h1' || env.pageLabelDone) return html
        env.pageLabelDone = true
        const section = sectionOf(env.relativePath)
        if (!section) return html
        const version = section.version ? ` <span class="page-label-version">v${section.version}</span>` : ''
        return `${html}<span class="page-label">${section.label}${version}</span>`
      }
    },
  },

  // スキルのページのタブの名前に、どのスキルかを足す。概要 (index.md) は「呼び方 (スキル名)」
  transformPageData(pageData) {
    const section = sectionOf(pageData.relativePath)
    if (!section?.nick || pageData.frontmatter.title) return
    pageData.title = pageData.relativePath.endsWith('/index.md')
      ? `${section.nick} (${section.label})`
      : `${pageData.title} (${section.nick})`
  },

  themeConfig: {
    nav: [
      { text: '全体のガイド', link: '/guide/', activeMatch: '/guide/' },
      { text: 'コミットスキル', link: '/gen-commit-message/', activeMatch: '/gen-commit-message/' },
      { text: '覚書スキル', link: '/setup-maintainings/', activeMatch: '/setup-maintainings/' },
      { text: 'E2E スキル', link: '/setup-e2e-cli/', activeMatch: '/setup-e2e-cli/' },
    ],

    sidebar: {
      '/guide/': [
        {
          text: '全体のガイド',
          items: [
            { text: 'はじめに', link: '/guide/' },
            { text: '組み合わせて使う', link: '/guide/combine' },
            { text: '導入方法', link: '/guide/install' },
            { text: '動作環境', link: '/guide/requirements' },
            { text: '指摘の報告', link: '/guide/feedback' },
            { text: '用語', link: '/guide/glossary' },
          ],
        },
      ],
      '/gen-commit-message/': [
        {
          text: 'コミットスキル (gen-commit-message)',
          items: [
            { text: '概要', link: '/gen-commit-message/' },
            { text: '使い方', link: '/gen-commit-message/usage' },
            { text: 'メッセージの書式', link: '/gen-commit-message/message' },
            { text: 'リポジトリに合わせる', link: '/gen-commit-message/repo-style' },
            { text: '確認とコミット', link: '/gen-commit-message/confirm-and-commit' },
            { text: '/simplify と /code-review を促す', link: '/gen-commit-message/simplify' },
            { text: 'attribution の扱い', link: '/gen-commit-message/attribution' },
            { text: '評価', link: '/gen-commit-message/evals' },
          ],
        },
      ],
      '/setup-maintainings/': [
        {
          text: '覚書スキル (setup-maintainings)',
          items: [
            { text: '概要', link: '/setup-maintainings/' },
            { text: '使い方', link: '/setup-maintainings/usage' },
            { text: '公開範囲', link: '/setup-maintainings/disclosure' },
            { text: '構成', link: '/setup-maintainings/layouts' },
            { text: '初回の展開', link: '/setup-maintainings/deploy' },
            { text: '更新の取り込み', link: '/setup-maintainings/update' },
            { text: 'チームメンバーと worktree', link: '/setup-maintainings/team' },
            { text: '覚書の書き方', link: '/setup-maintainings/writing' },
          ],
        },
      ],
      '/setup-e2e-cli/': [
        {
          text: 'E2E スキル (setup-e2e-cli)',
          items: [
            { text: '概要', link: '/setup-e2e-cli/' },
            { text: '使い方', link: '/setup-e2e-cli/usage' },
            { text: '初回の生成', link: '/setup-e2e-cli/generate' },
            { text: 'e2e-cli.sh のコマンド', link: '/setup-e2e-cli/commands' },
            { text: 'Claude Code での回し方', link: '/setup-e2e-cli/with-claude' },
            { text: '共有 viewer と ui --vnc', link: '/setup-e2e-cli/viewer' },
            { text: '--build と check', link: '/setup-e2e-cli/build-mode' },
            { text: '資産の更新', link: '/setup-e2e-cli/update' },
            { text: '環境変数の契約', link: '/setup-e2e-cli/contract' },
          ],
        },
      ],
    },

    socialLinks: [{ icon: 'github', link: 'https://github.com/masnmt/skills' }],

    editLink: {
      pattern: 'https://github.com/masnmt/skills/edit/main/docs/:path',
      text: 'GitHub でこのページを直す',
    },

    footer: {
      message: 'MIT License',
      copyright: 'Copyright (c) 2026 masnmt',
    },

    search: {
      provider: 'local',
      options: {
        translations: {
          button: { buttonText: '検索', buttonAriaLabel: '検索' },
          modal: {
            displayDetails: '詳しく表示',
            resetButtonTitle: '検索語を消す',
            backButtonTitle: '検索を閉じる',
            noResultsText: '見つかりませんでした',
            footer: {
              selectText: '選ぶ',
              navigateText: '移動',
              closeText: '閉じる',
            },
          },
        },
      },
    },

    outline: { level: [2, 3], label: 'このページの内容' },
    docFooter: { prev: '前のページ', next: '次のページ' },
    lastUpdated: { text: '最終更新' },
    darkModeSwitchLabel: '表示',
    lightModeSwitchTitle: 'ライトに切り替える',
    darkModeSwitchTitle: 'ダークに切り替える',
    sidebarMenuLabel: 'メニュー',
    returnToTopLabel: 'トップへ戻る',
    langMenuLabel: '言語',
    notFound: {
      title: 'ページが見つかりません',
      quote: 'URL が変わったか、ページが無くなった可能性があります。',
      linkText: 'トップへ戻る',
    },
  },
})
