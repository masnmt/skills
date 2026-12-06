<script setup lang="ts">
// トップの「導入方法」のカード。スキルのカードの前に 1 行で置き、最初に目に入る導線にする。
// 見た目は VitePress の features のカードに揃え、横幅だけを全幅にする。
// 文言と行き先はトップの言語 (locales のキー) で選ぶ。テーマの slot に差し込むので、言語を切り替えても
// 作り直されないことがあり、computed で引く
import { computed } from 'vue'
import { useData, withBase } from 'vitepress'

const { localeIndex } = useData()
const t = computed(() => ({
  root: {
    link: '/guide/install',
    title: '導入方法',
    details: 'skills CLI の 1 行で、全てのスキルをまとめて入れたり、個別に入れたりできます。アップデートとアンインストールの手順もここにあります。',
    more: '導入方法へ',
  },
  en: {
    link: '/en/guide/install',
    title: 'Installation',
    details: 'With a single skills CLI command, you can install all the skills at once or pick them one by one. Updating and uninstalling are covered there too.',
    more: 'Go to Installation',
  },
}[localeIndex.value === 'en' ? 'en' : 'root']))
</script>

<template>
  <div class="InstallCard">
    <div class="container">
      <a class="card" :href="withBase(t.link)">
        <h2 class="title">{{ t.title }}</h2>
        <p class="details">{{ t.details }}</p>
        <p class="link-text">{{ t.more }} <span aria-hidden="true">→</span></p>
      </a>
    </div>
  </div>
</template>

<style scoped>
.InstallCard {
  padding: 0 24px;
}
@media (min-width: 640px) {
  .InstallCard {
    padding: 0 48px;
  }
}
@media (min-width: 960px) {
  .InstallCard {
    padding: 0 64px;
  }
}
.container {
  margin: 0 auto 16px;
  max-width: 1152px;
}
.card {
  display: block;
  padding: 24px;
  border: 1px solid var(--vp-c-brand-soft);
  border-radius: 12px;
  background-color: var(--vp-c-brand-soft);
  color: inherit;
  text-decoration: none;
  transition: border-color 0.25s;
}
.card:hover {
  border-color: var(--vp-c-brand-1);
}
.title {
  margin: 0;
  border: none;
  padding: 0;
  line-height: 24px;
  font-size: 16px;
  font-weight: 600;
  color: var(--vp-c-text-1);
}
.details {
  margin: 0;
  padding-top: 8px;
  line-height: 24px;
  font-size: 14px;
  font-weight: 500;
  color: var(--vp-c-text-2);
}
.link-text {
  margin: 0;
  padding-top: 8px;
  font-size: 14px;
  font-weight: 500;
  color: var(--vp-c-brand-1);
}
</style>
