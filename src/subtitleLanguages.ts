import { useState } from 'react'

/**
 * The languages subtitles can be looked up in, in one place: every view that works with subtitles
 * offers this list, so a code is never typed (and mistyped) by hand. The codes are the ones
 * OpenSubtitles writes, and the API accepts: `es`, `en`, `pt-br`. The names are each language's own,
 * so they read the same in either language.
 */
export const SUBTITLE_LANGUAGES: { code: string; label: string }[] = [
  { code: 'es', label: 'Español' },
  { code: 'en', label: 'English' },
  { code: 'pt-br', label: 'Português (Brasil)' },
  { code: 'pt-pt', label: 'Português (Portugal)' },
  { code: 'fr', label: 'Français' },
  { code: 'de', label: 'Deutsch' },
  { code: 'it', label: 'Italiano' },
  { code: 'ja', label: '日本語' },
  { code: 'ko', label: '한국어' },
  { code: 'zh-cn', label: '中文 (简体)' },
  { code: 'zh-tw', label: '中文 (繁體)' },
  { code: 'ru', label: 'Русский' },
  { code: 'ar', label: 'العربية' },
  { code: 'tr', label: 'Türkçe' },
  { code: 'pl', label: 'Polski' },
  { code: 'nl', label: 'Nederlands' },
]

/** Whether the value is one of the languages of the list. */
export function isSubtitleLanguage(value: unknown): value is string {
  return typeof value === 'string' && SUBTITLE_LANGUAGES.some((language) => language.code === value)
}

/** The language a view starts with: the app's own when it is in the list, else Spanish. */
export function defaultSubtitleLanguage(appLanguage: string): string {
  return isSubtitleLanguage(appLanguage) ? appLanguage : 'es'
}

const STORAGE_KEY = 'player-kit.subtitleLanguage'

function savedLanguage(fallback: string): string {
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY)
    return isSubtitleLanguage(saved) ? saved : fallback
  } catch {
    return fallback
  }
}

/**
 * The language subtitles are looked up in: the last one chosen, kept on this device, and the
 * player's own language until one is chosen.
 */
export function useSubtitleLanguage(playerLanguage: string): [string, (code: string) => void] {
  const [language, setLanguage] = useState(() => savedLanguage(defaultSubtitleLanguage(playerLanguage)))
  const choose = (code: string) => {
    setLanguage(code)
    try {
      window.localStorage.setItem(STORAGE_KEY, code)
    } catch {
      // Private mode: the choice lasts while the page is open.
    }
  }
  return [language, choose]
}
