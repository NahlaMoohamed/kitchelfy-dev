import { useSyncExternalStore } from 'react'
import { useRegisterSW } from 'virtual:pwa-register/react'
import { useSettings } from '../settings.tsx'

function watchConnection(changed: () => void) {
  addEventListener('online', changed)
  addEventListener('offline', changed)
  return () => {
    removeEventListener('online', changed)
    removeEventListener('offline', changed)
  }
}

export function StatusBar() {
  const { t } = useSettings()
  const online = useSyncExternalStore(watchConnection, () => navigator.onLine)
  const { needRefresh, updateServiceWorker } = useRegisterSW()
  return (
    <div role="status">
      {!online && <p className="status-bar">{t('status.offline')}</p>}
      {needRefresh[0] && (
        <p className="status-bar">
          {t('status.update')}
          <button type="button" onClick={() => void updateServiceWorker(true)}>
            {t('status.refresh')}
          </button>
        </p>
      )}
    </div>
  )
}
