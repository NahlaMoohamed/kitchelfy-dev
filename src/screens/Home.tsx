import type { TextKey } from '../i18n/en.ts'
import { useSettings } from '../settings.tsx'

function greeting(hour: number): TextKey {
  if (hour >= 4 && hour < 12) return 'home.morning'
  return hour >= 12 && hour < 17 ? 'home.afternoon' : 'home.evening'
}

export function Home() {
  const { t } = useSettings()
  return (
    <>
      <h1>{t(greeting(new Date().getHours()))}</h1>
      <h2>{t('home.useSoon')}</h2>
      <p className="empty">{t('home.nothingSoon')}</p>
    </>
  )
}
