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
// スキルの節には版も並べる。英語のページは docs/en/ の下にあり、先頭の en/ を読み飛ばして同じ節を引く
type Section = { label: string; nick?: string; version?: string }
const sections: Record<'ja' | 'en', Record<string, Section>> = {
  ja: {
    'gen-commit-message': { label: 'gen-commit-message', nick: 'コミットスキル', version: versionOf('gen-commit-message') },
    'setup-maintainings': { label: 'setup-maintainings', nick: '覚書スキル', version: versionOf('setup-maintainings') },
    'setup-e2e-cli': { label: 'setup-e2e-cli', nick: 'E2E スキル', version: versionOf('setup-e2e-cli') },
    guide: { label: '全体のガイド' },
  },
  en: {
    'gen-commit-message': { label: 'gen-commit-message', nick: 'commit skill', version: versionOf('gen-commit-message') },
    'setup-maintainings': { label: 'setup-maintainings', nick: 'notes skill', version: versionOf('setup-maintainings') },
    'setup-e2e-cli': { label: 'setup-e2e-cli', nick: 'E2E skill', version: versionOf('setup-e2e-cli') },
    guide: { label: 'Guide' },
  },
}
const sectionOf = (relativePath?: string) => {
  if (!relativePath) return undefined
  const parts = relativePath.split('/')
  return parts[0] === 'en' ? sections.en[parts[1]] : sections.ja[parts[0]]
}
const capitalize = (text: string) => text.charAt(0).toUpperCase() + text.slice(1)

// 言語ごとのナビ・サイドバー・文言。日本語が root (/skills/)、英語が /skills/en/。
// 英語の呼び方は commit skill・notes skill・E2E skill (利用者の決定)。
// 日本語のページを足したら、英語のページとこの 2 つのサイドバーにも足す (tests/docs/ が揃っているかを見る)
const jaTheme = {
  nav: [
    { text: '全体のガイド', link: '/guide/', activeMatch: '^/guide/' },
    { text: 'コミットスキル', link: '/gen-commit-message/', activeMatch: '^/gen-commit-message/' },
    { text: '覚書スキル', link: '/setup-maintainings/', activeMatch: '^/setup-maintainings/' },
    { text: 'E2E スキル', link: '/setup-e2e-cli/', activeMatch: '^/setup-e2e-cli/' },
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

  editLink: {
    pattern: 'https://github.com/masnmt/skills/edit/main/docs/:path',
    text: 'GitHub でこのページを直す',
  },

  outline: { level: [2, 3] as [number, number], label: 'このページの内容' },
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
}

const enTheme = {
  nav: [
    { text: 'Guide', link: '/en/guide/', activeMatch: '^/en/guide/' },
    { text: 'Commit skill', link: '/en/gen-commit-message/', activeMatch: '^/en/gen-commit-message/' },
    { text: 'Notes skill', link: '/en/setup-maintainings/', activeMatch: '^/en/setup-maintainings/' },
    { text: 'E2E skill', link: '/en/setup-e2e-cli/', activeMatch: '^/en/setup-e2e-cli/' },
  ],

  sidebar: {
    '/en/guide/': [
      {
        text: 'Guide',
        items: [
          { text: 'Introduction', link: '/en/guide/' },
          { text: 'Using them together', link: '/en/guide/combine' },
          { text: 'Installation', link: '/en/guide/install' },
          { text: 'Requirements', link: '/en/guide/requirements' },
          { text: 'Feedback', link: '/en/guide/feedback' },
          { text: 'Glossary', link: '/en/guide/glossary' },
        ],
      },
    ],
    '/en/gen-commit-message/': [
      {
        text: 'Commit skill (gen-commit-message)',
        items: [
          { text: 'Overview', link: '/en/gen-commit-message/' },
          { text: 'Usage', link: '/en/gen-commit-message/usage' },
          { text: 'Message format', link: '/en/gen-commit-message/message' },
          { text: 'Matching the repository', link: '/en/gen-commit-message/repo-style' },
          { text: 'Confirmation and committing', link: '/en/gen-commit-message/confirm-and-commit' },
          { text: 'Prompting /simplify and /code-review', link: '/en/gen-commit-message/simplify' },
          { text: 'Handling attribution', link: '/en/gen-commit-message/attribution' },
          { text: 'Evaluation', link: '/en/gen-commit-message/evals' },
        ],
      },
    ],
    '/en/setup-maintainings/': [
      {
        text: 'Notes skill (setup-maintainings)',
        items: [
          { text: 'Overview', link: '/en/setup-maintainings/' },
          { text: 'Usage', link: '/en/setup-maintainings/usage' },
          { text: 'Disclosure', link: '/en/setup-maintainings/disclosure' },
          { text: 'Layouts', link: '/en/setup-maintainings/layouts' },
          { text: 'First deployment', link: '/en/setup-maintainings/deploy' },
          { text: 'Taking in updates', link: '/en/setup-maintainings/update' },
          { text: 'Team members and worktrees', link: '/en/setup-maintainings/team' },
          { text: 'Writing notes', link: '/en/setup-maintainings/writing' },
        ],
      },
    ],
    '/en/setup-e2e-cli/': [
      {
        text: 'E2E skill (setup-e2e-cli)',
        items: [
          { text: 'Overview', link: '/en/setup-e2e-cli/' },
          { text: 'Usage', link: '/en/setup-e2e-cli/usage' },
          { text: 'Initial generation', link: '/en/setup-e2e-cli/generate' },
          { text: 'e2e-cli.sh commands', link: '/en/setup-e2e-cli/commands' },
          { text: 'Running E2E with Claude Code', link: '/en/setup-e2e-cli/with-claude' },
          { text: 'Shared viewer and ui --vnc', link: '/en/setup-e2e-cli/viewer' },
          { text: '--build and check', link: '/en/setup-e2e-cli/build-mode' },
          { text: 'Updating the assets', link: '/en/setup-e2e-cli/update' },
          { text: 'Environment variable contract', link: '/en/setup-e2e-cli/contract' },
        ],
      },
    ],
  },

  editLink: {
    pattern: 'https://github.com/masnmt/skills/edit/main/docs/:path',
    text: 'Edit this page on GitHub',
  },

  outline: { level: [2, 3] as [number, number], label: 'On this page' },
  langMenuLabel: 'Language',
}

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
      ? `${capitalize(section.nick)} (${section.label})`
      : `${pageData.title} (${section.nick})`
  },

  locales: {
    root: { label: '日本語', lang: 'ja-JP', themeConfig: jaTheme },
    en: {
      label: 'English',
      lang: 'en-US',
      link: '/en/',
      description: 'Claude Code skills for software development work',
      themeConfig: enTheme,
    },
  },

  themeConfig: {
    socialLinks: [{ icon: 'github', link: 'https://github.com/masnmt/skills' }],

    footer: {
      message: 'MIT License',
      copyright: 'Copyright (c) 2026 masnmt',
    },

    search: {
      provider: 'local',
      options: {
        locales: {
          root: {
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
      },
    },
  },
})
