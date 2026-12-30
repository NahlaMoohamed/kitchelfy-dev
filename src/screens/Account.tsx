import { useSettings, type Language, type Theme } from '../settings.tsx'

export function Account() {
  const { language, setLanguage, theme, setTheme, t } = useSettings()
  return (
    <>
      <h1>{t('account.title')}</h1>
      <h2>{t('settings.title')}</h2>
      <label className="card setting">
        {t('settings.language')}
        <select value={language} onChange={(e) => setLanguage(e.target.value as Language)}>
          <option value="en" lang="en">
            English
          </option>
          <option value="ar" lang="ar">
            العربية
          </option>
        </select>
      </label>
      <label className="card setting">
        {t('settings.appearance')}
        <select value={theme} onChange={(e) => setTheme(e.target.value as Theme)}>
          <option value="system">{t('theme.system')}</option>
          <option value="light">{t('theme.light')}</option>
          <option value="dark">{t('theme.dark')}</option>
        </select>
      </label>
    </>
  )
}
