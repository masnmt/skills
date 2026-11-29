<script setup lang="ts">
// 覚書スキルの通常構成とレイヤー構成の図。
// 同じディレクトリを、どの git がどう見ているかを並べる。文字が主体なので SVG にせず、
// 狭い画面では縦に積む。色は VitePress のテーマの変数から取り、ライトとダークの両方で読めるようにする。
const props = defineProps<{ kind: 'normal' | 'layer' }>()

type Entry = { path: string; owner: 'code' | 'memo'; note?: string }

const files: Entry[] = props.kind === 'layer'
  ? [
      { path: 'src/', owner: 'code' },
      { path: 'README.md', owner: 'code' },
      { path: 'CLAUDE.md', owner: 'code' },
      { path: 'MAINTAININGS/', owner: 'memo', note: '覚書' },
      { path: '.claude/rules/maintainings.md', owner: 'memo', note: 'ガードレール' },
      { path: '.claude/skills/edit-maintainings/', owner: 'memo', note: '覚書スキル' },
    ]
  : [
      { path: '.git/', owner: 'code', note: 'git dir' },
      { path: 'src/', owner: 'code' },
      { path: 'README.md', owner: 'code' },
      { path: 'CLAUDE.md', owner: 'memo', note: 'ガードレールを書く' },
      { path: 'MAINTAININGS/', owner: 'memo', note: '覚書' },
      { path: '.claude/skills/edit-maintainings/', owner: 'memo', note: '覚書スキル' },
    ]
</script>

<template>
  <figure v-if="kind === 'normal'" class="ld" aria-label="通常構成の図">
    <div class="box view">
      <div class="head"><code>git</code> が見るもの (コード、覚書まわり両方)</div>
      <ul>
        <li v-for="f in files" :key="f.path" :class="f.owner"><code>{{ f.path }}</code><span v-if="f.note" class="note">{{ f.note }}</span></li>
      </ul>
      <div class="foot">コードも覚書も、同じ履歴・同じコミットに入る</div>
      <div class="remote">push 先: 1 つの repo</div>
    </div>
    <div class="legend">
      <span class="chip code">コード</span>
      <span class="chip memo">覚書まわり</span>
    </div>
  </figure>

  <figure v-if="kind === 'layer'" class="ld" aria-label="レイヤー構成の図">
    <div class="views">
      <div class="box view code">
        <div class="head"><code>git</code> が見るもの (コード側)</div>
        <ul>
          <li><code>.git/</code><span class="note">git dir</span></li>
          <li class="off"><code>.git/layers/</code><span class="note">見えない</span></li>
          <li v-for="f in files" :key="f.path" :class="{ off: f.owner !== 'code' }">
            <code>{{ f.path }}</code>
            <span v-if="f.owner !== 'code'" class="note">見えない</span>
          </li>
        </ul>
        <div class="foot">覚書は <code>.git/info/exclude</code> で隠れる。コード側の pre-commit フックが、覚書の存在が漏れるコミットを止める</div>
        <div class="remote">push 先: public repo や 既存 private repo</div>
      </div>
      <div class="box view memo">
        <div class="head"><code>git mt</code> が見るもの (覚書まわり)</div>
        <ul>
          <li class="off"><code>.git/</code><span class="note">見えない</span></li>
          <li><code>.git/layers/maintainings.git</code><span class="note">git dir</span></li>
          <li v-for="f in files" :key="f.path" :class="{ off: f.owner !== 'memo' }">
            <code>{{ f.path }}</code>
            <span v-if="f.owner !== 'memo'" class="note">見えない</span>
          </li>
        </ul>
        <div class="foot">コード側のファイルは、覚書レイヤーの exclude で隠れる。持ち物以外のコミットはフックが止める</div>
        <div class="remote">push 先: 覚書 repo (private)</div>
      </div>
    </div>
    <div class="legend">
      <span class="chip code">コード</span>
      <span class="chip memo">覚書まわり</span>
    </div>
    <figcaption>
      1 つのディレクトリを、2 つの git が別々の持ち物として見ています。<br>
      <code>git</code> は元のリポジトリのファイルだけを、<code>git mt</code> は覚書だけを扱い、push 先も別々です。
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
ul {
  list-style: none;
  margin: 8px 0 0;
  padding: 0;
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
