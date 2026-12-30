import { BrowserRouter, Navigate, Route, Routes } from 'react-router'
import { BottomNav } from './components/BottomNav.tsx'
import { Logo } from './components/Logo.tsx'
import { StatusBar } from './components/StatusBar.tsx'
import { Account } from './screens/Account.tsx'
import { Home } from './screens/Home.tsx'
import { Pantry } from './screens/Pantry.tsx'
import { SettingsProvider } from './settings.tsx'

export function App() {
  return (
    <SettingsProvider>
      <BrowserRouter>
        <StatusBar />
        <main>
          <Logo />
          <Routes>
            <Route path="/" element={<Home />} />
            <Route path="/pantry" element={<Pantry />} />
            <Route path="/account" element={<Account />} />
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        </main>
        <BottomNav />
      </BrowserRouter>
    </SettingsProvider>
  )
}
