import { readdirSync, readFileSync } from 'node:fs'
import { expect, test } from 'vitest'
import { APP_NAME } from './config/app.ts'
import { ar } from './i18n/ar.ts'
import { en } from './i18n/en.ts'

test('every text has an Arabic version', () => {
  expect(Object.keys(ar).sort()).toEqual(Object.keys(en).sort())
  for (const text of Object.values(ar)) expect(text).toMatch(/[\u0600-\u06FF]/)
})

test('the app name is written only in the config file', () => {
  const files = readdirSync('src', { recursive: true, encoding: 'utf8' })
    .filter((file) => /\.(tsx?|css)$/.test(file))
    .map((file) => `src/${file}`)
  const found = [...files, 'index.html', 'vite.config.ts', 'package.json'].filter((file) =>
    readFileSync(file, 'utf8').toLowerCase().includes(APP_NAME.toLowerCase()),
  )
  expect(found).toEqual(['src/config/app.ts'])
})
