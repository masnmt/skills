import { readdirSync, readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { defineConfig, type DefaultTheme, type SiteConfig } from 'vitepress'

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

// 節の表。日本語 (root、/skills/) と英語 (/skills/en/) の両方のナビ・サイドバー・h1 の上の表示・タブの名前を、ここから作る。
// 行き先は言語によらず同じで、英語は頭に /en が付くだけなので、2 つを別々に書かない。
// ページを足したら、日本語と英語のページを置き、pages に [ページ, 日本語の文言, 英語の文言] を 1 行足す。
// 文言はページの h1 と同じにする。ただし各節の先頭 (index) の行は「概要」「Overview」のままにする (h1 はスキルの呼び方)。
// スキルの節は name に呼び方を持ち、版を並べる (呼び方は日本語も英語も利用者の決定)。
// ガイドの節は name がそのまま表示になる
type Lang = 'ja' | 'en'
type Section = {
  dir: string
  name: Record<Lang, string>
  version?: string
  pages: [page: string, ja: string, en: string][]
}
const sections: Section[] = [
  {
    dir: 'guide',
    name: { ja: '全体のガイド', en: 'Guide' },
    pages: [
      ['', 'はじめに', 'Introduction'],
      ['combine', '組み合わせて使う', 'Using them together'],
      ['install', '導入方法', 'Installation'],
      ['requirements', '動作環境', 'Requirements'],
      ['feedback', '指摘の報告', 'Feedback'],
      ['glossary', '用語', 'Glossary'],
    ],
  },
  {
    dir: 'gen-commit-message',
    name: { ja: 'コミットスキル', en: 'commit skill' },
    version: versionOf('gen-commit-message'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
      ['message', 'メッセージの書式', 'Message format'],
      ['repo-style', 'リポジトリに合わせる', 'Matching the repository'],
      ['confirm-and-commit', '確認とコミット', 'Confirmation and committing'],
      ['simplify', '/simplify と /code-review を促す', 'Prompting /simplify and /code-review'],
      ['attribution', 'attribution の扱い', 'Handling attribution'],
      ['evals', '評価', 'Evaluation'],
    ],
  },
  {
    dir: 'gen-pr-message',
    name: { ja: 'PR スキル', en: 'PR skill' },
    version: versionOf('gen-pr-message'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
    ],
  },
  {
    dir: 'setup-maintainings',
    name: { ja: '覚書スキル', en: 'notes skill' },
    version: versionOf('setup-maintainings'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
      ['disclosure', '公開範囲', 'Disclosure'],
      ['layouts', '構成', 'Layouts'],
      ['deploy', '初回の展開', 'First deployment'],
      ['update', '更新の取り込み', 'Taking in updates'],
      ['team', 'チームメンバーと worktree', 'Team members and worktrees'],
      ['writing', '覚書の書き方', 'Writing notes'],
    ],
  },
  {
    dir: 'setup-e2e-cli',
    name: { ja: 'E2E スキル', en: 'E2E skill' },
    version: versionOf('setup-e2e-cli'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
      ['generate', '初回の生成', 'Initial generation'],
      ['commands', 'e2e-cli.sh のコマンド', 'e2e-cli.sh commands'],
      ['with-claude', 'Claude Code での回し方', 'Running E2E with Claude Code'],
      ['viewer', '共有 viewer と ui --vnc', 'Shared viewer and ui --vnc'],
      ['build-mode', '--build と check', '--build and check'],
      ['update', '資産の更新', 'Updating the assets'],
      ['contract', '環境変数の契約', 'Environment variable contract'],
    ],
  },
  {
    dir: 'setup-local-https',
    name: { ja: 'HTTPS スキル', en: 'HTTPS skill' },
    version: versionOf('setup-local-https'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
      ['backends', '構成の選び方', 'Choosing a setup'],
    ],
  },
  {
    dir: 'setup-agent-graph',
    name: { ja: 'グラフ開発スキル', en: 'graph engineering skill' },
    version: versionOf('setup-agent-graph'),
    pages: [
      ['', '概要', 'Overview'],
      ['usage', '使い方', 'Usage'],
      ['run', '機能追加の進み方', 'How a feature is added'],
    ],
  },
]

// 表と、節のディレクトリにあるページのファイルが合わなければ build を止める。
// 表に足し忘れたページはどちらのサイドバーにも出ず、打ち間違えた行き先は 404 になるが、
// VitePress の dead link の検査は themeConfig のリンクを見ないので、ここで止めないと気付けない
for (const s of sections) {
  const want = s.pages.map(([page]) => `${page || 'index'}.md`).sort()
  for (const dir of [s.dir, `en/${s.dir}`]) {
    const have = readdirSync(new URL(`../${dir}/`, import.meta.url)).filter((f) => f.endsWith('.md')).sort()
    if (want.join(' ') !== have.join(' ')) {
      throw new Error(`config.mts の節の表と docs/${dir}/ のページが合わない (表: ${want.join(' ')} / ファイル: ${have.join(' ')})`)
    }
  }
}

// markdown の見出しの文字。検索の索引のタイトルと同じく、バッククォートを外す。コードブロックの中の # の行は見出しではない
const headingsOf = (text: string) => {
  const headings: string[] = []
  let inFence = false
  for (const line of text.split('\n')) {
    if (/^\s*(```|~~~)/.test(line)) { inFence = !inFence; continue }
    const m = inFence ? null : line.match(/^#{1,6}\s+(.+?)\s*$/)
    if (m) headings.push(m[1].replaceAll('`', ''))
  }
  return headings
}

// ページが <!--@include: --> で取り込んだ文書の見出しが、検索の索引に全部入っているかを、build の最後に確かめる。
// 入っていなければ build を止める。下の search.options._render を md.render に戻すと、
// build は通り警告も出ないまま、取り込んだ文書が索引から抜ける (VitePress 2 は include を renderAsync の中で展開する)
const checkIncludesInSearch = async (siteConfig: SiteConfig) => {
  const chunks = join(siteConfig.outDir, 'assets/chunks')
  const files = readdirSync(chunks)
  for (const page of siteConfig.pages) {
    const pagePath = join(siteConfig.srcDir, page)
    for (const [, target] of readFileSync(pagePath, 'utf-8').matchAll(/<!--\s*@include:\s*(.+?)\s*-->/g)) {
      const p = target.replace(/[#{].*$/, '')
      const included = p.startsWith('@/') ? join(siteConfig.srcDir, p.slice(2)) : join(dirname(pagePath), p)
      const locale = Object.keys(siteConfig.site.locales).find((k) => k !== 'root' && page.startsWith(`${k}/`)) ?? 'root'
      const indexFile = files.find((f) => f.startsWith(`@localSearchIndex${locale}.`))
      if (!indexFile) throw new Error(`検索の索引 (@localSearchIndex${locale}) が ${chunks} に無い`)
      const index = JSON.parse((await import(pathToFileURL(join(chunks, indexFile)).href)).default)
      // 索引の ID は、VitePress 2 では base (/skills/) を含まない (1.6.4 では含んでいた)。どちらでも比べられるよう base を外す
      const { base } = siteConfig.site
      const route = '/' + page.replace(/(^|\/)index\.md$/, '$1').replace(/\.md$/, '')
      const titles = new Set(Object.entries(index.documentIds as Record<string, string>)
        .filter(([, id]) => (id.startsWith(base) ? `/${id.slice(base.length)}` : id).startsWith(`${route}#`))
        .map(([n]) => index.storedFields[n].title as string))
      const missing = headingsOf(readFileSync(included, 'utf-8')).filter((h) => !titles.has(h))
      if (missing.length) {
        throw new Error(`${page} が取り込んだ ${target} の見出しが検索の索引に無い: ${missing.join(' / ')} (search.options._render が renderAsync で描いているか見ること)`)
      }
    }
  }
}

const prefixOf = (lang: Lang) => (lang === 'en' ? '/en' : '')
const capitalize = (text: string) => text.charAt(0).toUpperCase() + text.slice(1)
// スキルの節の見出し。サイドバーと、概要 (index.md) のタブの名前に使う
const headingOf = (s: Section, lang: Lang) => (s.version ? `${capitalize(s.name[lang])} (${s.dir})` : s.name[lang])

// ページの置き場所から節と言語を引く。英語のページは docs/en/ の下にあり、先頭の en/ を読み飛ばして同じ節を引く
const sectionOf = (relativePath?: string) => {
  const parts = relativePath?.split('/') ?? []
  const lang: Lang = parts[0] === 'en' ? 'en' : 'ja'
  const section = sections.find((s) => s.dir === parts[lang === 'en' ? 1 : 0])
  return section && { section, lang }
}

// 言語で形が同じ部分。VitePress は locales の themeConfig を浅くしか重ねないので、言語ごとに作る
const themeOf = (lang: Lang, words: { edit: string; outline: string }): DefaultTheme.Config => {
  const p = prefixOf(lang)
  return {
    nav: sections.map((s) => ({ text: capitalize(s.name[lang]), link: `${p}/${s.dir}/`, activeMatch: `^${p}/${s.dir}/` })),
    sidebar: Object.fromEntries(sections.map((s) => [`${p}/${s.dir}/`, [{
      text: headingOf(s, lang),
      items: s.pages.map(([page, ja, en]) => ({ text: lang === 'ja' ? ja : en, link: `${p}/${s.dir}/${page}` })),
    }]])),
    editLink: { pattern: 'https://github.com/masnmt/skills/edit/main/docs/:path', text: words.edit },
    outline: { level: [2, 3], label: words.outline },
  }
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
      // 最初の h1 の開きタグの直後に <span class="page-label"> を出す。ページの h1 には書かない。
      // ここで自動で差し込むので、ページを足しても書き忘れない。
      // タブの名前は VitePress が h1 のトークンから取るので、出力の段で足せば混ざらない。
      // 検索の索引は描いた HTML の h1 から取るので、索引のために描くとき (env.forSearch) は足さない
      const open = md.renderer.rules.heading_open
      md.renderer.rules.heading_open = (tokens, idx, options, env, self) => {
        const html = open ? open(tokens, idx, options, env, self) : self.renderToken(tokens, idx, options)
        if (tokens[idx].tag !== 'h1' || env.pageLabelDone || env.forSearch) return html
        env.pageLabelDone = true
        const found = sectionOf(env.relativePath)
        if (!found) return html
        const { section: s, lang } = found
        const label = s.version ? `${s.dir} <span class="page-label-version">v${s.version}</span>` : s.name[lang]
        return `${html}<span class="page-label">${label}</span>`
      }
    },
  },

  // スキルのページのタブの名前に、どのスキルかを足す。概要 (index.md) は「呼び方 (スキル名)」
  transformPageData(pageData) {
    const found = sectionOf(pageData.relativePath)
    if (!found?.section.version || pageData.frontmatter.title) return
    const { section: s, lang } = found
    pageData.title = pageData.relativePath.endsWith('/index.md')
      ? headingOf(s, lang)
      : `${pageData.title} (${s.name[lang]})`
  },

  // 取り込んだ文書が検索の索引から抜けていたら build を止める (checkIncludesInSearch)
  buildEnd: checkIncludesInSearch,

  // 英語の入口 (/en/) と lang の既定 (上の ja-JP) は VitePress がキーから補うので書かない
  locales: {
    root: {
      label: '日本語',
      themeConfig: {
        ...themeOf('ja', { edit: 'GitHub でこのページを直す', outline: 'このページの内容' }),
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
    },
    en: {
      label: 'English',
      lang: 'en-US',
      description: 'Claude Code skills for software development work',
      themeConfig: {
        ...themeOf('en', { edit: 'Edit this page on GitHub', outline: 'On this page' }),
        langMenuLabel: 'Language',
      },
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
        // h1 の上の表示 (「gen-commit-message v1.6.0」「全体のガイド」) を索引に入れない。
        // 入れると検索結果のタイトルが「GuideInstallation」のように繋がる。中身は VitePress 2.0.0-alpha.21 の既定の描き方と同じ。
        // md.render にしないこと。<!--@include: --> は renderAsync の中で展開されるので、取り込んだ文書が索引から抜ける
        // (抜けると buildEnd の checkIncludesInSearch が build を止める)。
        // 検索は既定の OR のままにする。日本語の検索語は語に分けられるので、AND にすると
        // 「版を固定する」の「する」のような、活用や助詞の語を含まない節まで結果から落ちる
        async _render(src, env, md) {
          env.forSearch = true
          const html = await md.renderAsync(src, env)
          return env.frontmatter?.search === false ? '' : html
        },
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
