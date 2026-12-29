/**
 * 轻量双语工具：新增文案统一走 L10n.t("中文", "English")，与 iOS 端保持一致。
 */

export type Lang = 'zh' | 'en';

export class L10n {
  private static lang: Lang = 'zh';

  static setLang(lang: Lang): void {
    L10n.lang = lang;
  }

  static getLang(): Lang {
    return L10n.lang;
  }

  static t(zh: string, en: string): string {
    return L10n.lang === 'en' ? en : zh;
  }
}

export function parseLang(raw: string): Lang {
  return raw === 'en' ? 'en' : 'zh';
}
