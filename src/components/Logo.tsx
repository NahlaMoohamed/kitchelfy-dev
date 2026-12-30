import { APP_NAME } from '../config/app.ts'

export function Logo() {
  return (
    <div className="logo">
      <svg viewBox="0 0 64 64" aria-hidden="true">
        <path d="M12 56V28a20 20 0 0 1 40 0v28Z" />
        <path d="M12 40h40" />
        <path d="M24 40V29h9v11M42 40v-6" />
      </svg>
      <span dir="ltr">{APP_NAME}</span>
    </div>
  )
}
