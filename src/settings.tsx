import { createContext, use, useEffect, useLayoutEffect, useState, type ReactNode } from 'react'
import { ar } from './i18n/ar.ts'
import { en, type TextKey } from './i18n/en.ts'

export type Language = 'en' | 'ar'
export type Theme = 'system' | 'light' | 'dark'

const texts = { en, ar }
const pageColor = { light: '#F5F3EF', dark: '#1C1B19' }
const darkQuery = '(prefers-color-scheme: dark)'

// Storage can be blocked, for example in some private windows. The app still
// works then; it just forgets the choice.
function load(key: string): string | null {
  try {
    return localStorage.getItem(key)
  } catch {
    return null
  }
}

function save(key: string, value: string) {
  try {
    localStorage.setItem(key, value)
  } catch {
    // Nothing to do: see above.
  }
}

function firstLanguage(): Language {
  const saved = load('language')
  if (saved === 'en' || saved === 'ar') return saved
  return navigator.language.toLowerCase().startsWith('ar') ? 'ar' : 'en'
}

function firstTheme(): Theme {
  const saved = load('theme')
  return saved === 'light' || saved === 'dark' ? saved : 'system'
}

interface Settings {
  language: Language
  setLanguage: (language: Language) => void
  theme: Theme
  setTheme: (theme: Theme) => void
  t: (key: TextKey) => string
}

const SettingsContext = createContext<Settings | null>(null)

export function SettingsProvider({ children }: { children: ReactNode }) {
  const [language, setLanguage] = useState(firstLanguage)
  const [theme, setTheme] = useState(firstTheme)
  const [deviceIsDark, setDeviceIsDark] = useState(() => matchMedia(darkQuery).matches)

  useEffect(() => {
    const query = matchMedia(darkQuery)
    const update = () => setDeviceIsDark(query.matches)
    query.addEventListener('change', update)
    return () => query.removeEventListener('change', update)
  }, [])

  // Layout effects run before the first paint, so the page never flashes the
  // wrong colors or direction.
  useLayoutEffect(() => {
    document.documentElement.lang = language
    document.documentElement.dir = language === 'ar' ? 'rtl' : 'ltr'
    save('language', language)
  }, [language])

  const shown = theme === 'system' ? (deviceIsDark ? 'dark' : 'light') : theme
  useLayoutEffect(() => {
    document.documentElement.dataset.theme = shown
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', pageColor[shown])
    save('theme', theme)
  }, [theme, shown])

  const t = (key: TextKey) => texts[language][key]
  return <SettingsContext value={{ language, setLanguage, theme, setTheme, t }}>{children}</SettingsContext>
}

export function useSettings(): Settings {
  const settings = use(SettingsContext)
  if (!settings) throw new Error('useSettings needs SettingsProvider')
  return settings
}
