<script setup lang="ts">
// 覚書スキルの通常構成とレイヤー構成の図。
// 同じディレクトリを、どの git がどう見ているかを並べる。文字が主体なので SVG にせず、
// 狭い画面では縦に積む。色は VitePress のテーマの変数から取り、ライトとダークの両方で読めるようにする。
// 英語のページ (docs/en/setup-maintainings/) からも同じものを読む。文言は下の t にだけ置き、
// ページの言語 (locales のキー) で選ぶ
import { computed } from 'vue'
import { useData } from 'vitepress'

const props = defineProps<{ kind: 'normal' | 'layer' }>()
const { localeIndex } = useData()

const t = computed(() => ({
  root: {
    memo: '覚書',
    guard: 'ガードレール',
    skill: '覚書スキル',
    writeGuard: 'ガードレールを書く',
    hidden: '見えない',
    normalLabel: '通常構成の図',
    normalHead: 'が見るもの (コード、覚書まわり両方)',
    normalFoot: 'コードも覚書も、同じ履歴・同じコミットに入る',
    normalRemote: 'push 先: 1 つの repo',
    chipCode: 'コード',
    chipMemo: '覚書まわり',
    layerLabel: 'レイヤー構成の図',
    codeHead: 'が見るもの (コード側)',
    codeFootA: '覚書は ',
    codeFootB: ' で隠れる。コード側の pre-commit フックが、覚書の存在が漏れるコミットを止める',
    codeRemote: 'push 先: public repo や 既存 private repo',
    memoHead: 'が見るもの (覚書まわり)',
    memoFoot: 'コード側のファイルは、覚書レイヤーの exclude で隠れる。持ち物以外のコミットはフックが止める',
    memoRemote: 'push 先: 覚書 repo (private)',
    captionA: '1 つのディレクトリを、2 つの git が別々の持ち物として見ています。',
    captionB1: ' は元のリポジトリのファイルだけを、',
    captionB2: ' は覚書だけを扱い、push 先も別々です。',
  },
  en: {
    memo: 'notes',
    guard: 'guardrail',
    skill: 'notes skill',
    writeGuard: 'guardrail written here',
    hidden: 'hidden',
    normalLabel: 'Diagram of the standard layout',
    normalHead: 'sees (both code and notes)',
    normalFoot: 'Code and notes go into the same history and the same commits',
    normalRemote: 'push to: one repo',
    chipCode: 'code',
    chipMemo: 'notes',
    layerLabel: 'Diagram of the layered layout',
    codeHead: 'sees (code side)',
    codeFootA: 'Notes are hidden by ',
    codeFootB: '. The code side\'s pre-commit hook stops commits that would reveal the notes',
    codeRemote: 'push to: a public repo or an existing private repo',
    memoHead: 'sees (notes)',
    memoFoot: 'Code files are hidden by the notes layer\'s exclude. A hook stops commits of anything it does not own',
    memoRemote: 'push to: the notes repo (private)',
    captionA: 'Two git repositories see one directory as separate sets of files.',
    captionB1: ' handles only the original repository\'s files, ',
    captionB2: ' handles only the notes, and they push to different places.',
  },
}[localeIndex.value === 'en' ? 'en' : 'root']))

type Entry = { path: string; owner: 'code' | 'memo'; note?: string }

const files = computed<Entry[]>(() => props.kind === 'layer'
  ? [
      { path: 'src/', owner: 'code' },
      { path: 'README.md', owner: 'code' },
      { path: 'CLAUDE.md', owner: 'code' },
      { path: 'MAINTAININGS/', owner: 'memo', note: t.value.memo },
      { path: '.claude/rules/maintainings.md', owner: 'memo', note: t.value.guard },
      { path: '.claude/skills/edit-maintainings/', owner: 'memo', note: t.value.skill },
    ]
  : [
      { path: '.git/', owner: 'code', note: 'git dir' },
      { path: 'src/', owner: 'code' },
      { path: 'README.md', owner: 'code' },
      { path: 'CLAUDE.md', owner: 'memo', note: t.value.writeGuard },
      { path: 'MAINTAININGS/', owner: 'memo', note: t.value.memo },
      { path: '.claude/skills/edit-maintainings/', owner: 'memo', note: t.value.skill },
    ])
</script>

<template>
  <figure v-if="kind === 'normal'" class="ld" :aria-label="t.normalLabel">
    <div class="box view">
      <div class="head"><code>git</code> {{ t.normalHead }}</div>
      <ul>
        <li v-for="f in files" :key="f.path" :class="f.owner"><code>{{ f.path }}</code><span v-if="f.note" class="note">{{ f.note }}</span></li>
      </ul>
      <div class="foot">{{ t.normalFoot }}</div>
      <div class="remote">{{ t.normalRemote }}</div>
    </div>
    <div class="legend">
      <span class="chip code">{{ t.chipCode }}</span>
      <span class="chip memo">{{ t.chipMemo }}</span>
    </div>
  </figure>

  <figure v-if="kind === 'layer'" class="ld" :aria-label="t.layerLabel">
    <div class="views">
      <div class="box view code">
        <div class="head"><code>git</code> {{ t.codeHead }}</div>
        <ul>
          <li><code>.git/</code><span class="note">git dir</span></li>
          <li class="off"><code>.git/layers/</code><span class="note">{{ t.hidden }}</span></li>
          <li v-for="f in files" :key="f.path" :class="{ off: f.owner !== 'code' }">
            <code>{{ f.path }}</code>
            <span v-if="f.owner !== 'code'" class="note">{{ t.hidden }}</span>
          </li>
        </ul>
        <div class="foot">{{ t.codeFootA }}<code>.git/info/exclude</code>{{ t.codeFootB }}</div>
        <div class="remote">{{ t.codeRemote }}</div>
      </div>
      <div class="box view memo">
        <div class="head"><code>git mt</code> {{ t.memoHead }}</div>
        <ul>
          <li class="off"><code>.git/</code><span class="note">{{ t.hidden }}</span></li>
          <li><code>.git/layers/maintainings.git</code><span class="note">git dir</span></li>
          <li v-for="f in files" :key="f.path" :class="{ off: f.owner !== 'memo' }">
            <code>{{ f.path }}</code>
            <span v-if="f.owner !== 'memo'" class="note">{{ t.hidden }}</span>
          </li>
        </ul>
        <div class="foot">{{ t.memoFoot }}</div>
        <div class="remote">{{ t.memoRemote }}</div>
      </div>
    </div>
    <div class="legend">
      <span class="chip code">{{ t.chipCode }}</span>
      <span class="chip memo">{{ t.chipMemo }}</span>
    </div>
    <figcaption>
      {{ t.captionA }}<br>
      <code>git</code>{{ t.captionB1 }}<code>git mt</code>{{ t.captionB2 }}
    </figcaption>
  </figure>
</template>

<style scoped>
.ld {
  margin: 24px 0;
  font-size: 14px;
  line-height: 1.5;
}
.box {
  border: 1px solid var(--vp-c-divider);
  border-radius: 8px;
  background: var(--vp-c-bg-soft);
  padding: 12px 14px;
}
.head {
  font-weight: 600;
  color: var(--vp-c-text-1);
}
.foot {
  color: var(--vp-c-text-2);
  font-size: 13px;
}
.foot {
  margin-top: 8px;
}
/* 一覧は見出しより字下げする。VitePress 1 系では .vp-doc ul の字下げがこの指定に勝って付いていたが、
   2 系ではこちらが勝つので、字下げもここに書く */
ul {
  list-style: none;
  margin: 8px 0 0;
  padding: 0 0 0 1.25rem;
}
li {
  margin: 4px 0 !important;
  padding-left: 10px;
  border-left: 4px solid transparent;
  display: flex;
  flex-wrap: wrap;
  gap: 0 8px;
  align-items: baseline;
  overflow-wrap: anywhere;
}
li.code {
  border-left-color: var(--vp-c-brand-1);
}
li.memo {
  border-left-color: var(--vp-c-warning-1);
}
.view.code li:not(.off) {
  border-left-color: var(--vp-c-brand-1);
}
.view.memo li:not(.off) {
  border-left-color: var(--vp-c-warning-1);
}
li.off {
  opacity: 0.45;
  border-left-style: dashed;
  border-left-color: var(--vp-c-divider);
}
li.off code {
  text-decoration: line-through;
}
.note {
  color: var(--vp-c-text-2);
  font-size: 12px;
}
.legend {
  margin-top: 10px;
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
  font-size: 12px;
  color: var(--vp-c-text-2);
}
.chip::before {
  content: '';
  display: inline-block;
  width: 10px;
  height: 10px;
  margin-right: 6px;
  border-radius: 2px;
  vertical-align: -1px;
}
.chip.code::before {
  background: var(--vp-c-brand-1);
}
.chip.memo::before {
  background: var(--vp-c-warning-1);
}
.down {
  text-align: center;
  color: var(--vp-c-text-3);
  margin: 6px 0;
}
.views {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
.views.single {
  grid-template-columns: 1fr;
}
.view.code {
  border-top: 3px solid var(--vp-c-brand-1);
}
.view.memo {
  border-top: 3px solid var(--vp-c-warning-1);
}
.remote {
  margin-top: 10px;
  padding-top: 8px;
  border-top: 1px dashed var(--vp-c-divider);
  font-weight: 600;
  color: var(--vp-c-text-1);
}
figcaption {
  margin-top: 8px;
  color: var(--vp-c-text-2);
  font-size: 13px;
}
@media (max-width: 640px) {
  .views {
    grid-template-columns: 1fr;
  }
}
</style>
