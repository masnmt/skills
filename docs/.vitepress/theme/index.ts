// 既定のテーマに、トップの「導入方法」のカードと、サイト全体で使う CSS を足す。
import { h } from 'vue'
import DefaultTheme from 'vitepress/theme'
import InstallCard from './InstallCard.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  Layout: () =>
    h(DefaultTheme.Layout, null, {
      // トップだけに出る。スキルのカード (features) の直前に、1 行で置く
      'home-features-before': () => h(InstallCard),
    }),
}
