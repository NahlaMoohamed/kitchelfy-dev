import { NavLink } from 'react-router'
import type { TextKey } from '../i18n/en.ts'
import { useSettings } from '../settings.tsx'

const tabs: { to: string; label: TextKey; icon: string }[] = [
  { to: '/', label: 'nav.home', icon: 'M4 11 12 4l8 7v9h-5v-6H9v6H4Z' },
  { to: '/pantry', label: 'nav.pantry', icon: 'M5 21V10a7 7 0 0 1 14 0v11ZM5 15h14M10 15v-4h3v4' },
  { to: '/account', label: 'nav.account', icon: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8ZM4 21a8 8 0 0 1 16 0' },
]

export function BottomNav() {
  const { t } = useSettings()
  return (
    <nav className="bottom-nav" aria-label={t('nav.label')}>
      {tabs.map((tab) => (
        <NavLink key={tab.to} to={tab.to} end={tab.to === '/'}>
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <path d={tab.icon} />
          </svg>
          {t(tab.label)}
        </NavLink>
      ))}
    </nav>
  )
}
