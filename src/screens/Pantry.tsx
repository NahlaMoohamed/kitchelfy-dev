import { useSettings } from '../settings.tsx'

export function Pantry() {
  const { t } = useSettings()
  return (
    <>
      <h1>{t('pantry.title')}</h1>
      <p className="empty">{t('pantry.empty')}</p>
    </>
  )
}
