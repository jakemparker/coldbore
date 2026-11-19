import { useEffect, useState, type ReactNode } from 'react'
import { StoreProvider, useStore } from './store'
import { SessionProvider } from './session'
import { Icon } from './ui'
import { Shoot } from './views/Shoot'
import { Profiles } from './views/Profiles'
import { Equipment } from './views/Equipment'
import { Settings } from './views/Settings'
import { ShotLog } from './views/ShotLog'
import { PinIcon } from './views/RecordShot'

type Tab = 'shoot' | 'shots' | 'profiles' | 'equipment' | 'settings'
const TABS: { id: Tab; label: string; icon: ReactNode }[] = [
  { id: 'shoot', label: 'Shoot', icon: Icon.scope },
  { id: 'shots', label: 'Shots', icon: PinIcon },
  { id: 'profiles', label: 'Profiles', icon: Icon.stack },
  { id: 'equipment', label: 'Equipment', icon: Icon.tools },
  { id: 'settings', label: 'Settings', icon: Icon.gear },
]

function Shell() {
  const { data } = useStore()
  const [tab, setTab] = useState<Tab>(() => {
    try { return (localStorage.getItem('eb-tab') as Tab) || 'shoot' } catch { return 'shoot' }
  })
  useEffect(() => { try { localStorage.setItem('eb-tab', tab) } catch { /* ignore */ } window.scrollTo(0, 0) }, [tab])
  return (
    <SessionProvider settings={data.settings}>
      <main className="app">
        {tab === 'shoot' && <Shoot onOpenLog={() => setTab('shots')} />}
        {tab === 'shots' && <ShotLog />}
        {tab === 'profiles' && <Profiles />}
        {tab === 'equipment' && <Equipment />}
        {tab === 'settings' && <Settings />}
      </main>
      <nav className="tabbar" aria-label="Sections">
        {TABS.map((t) => (
          <button key={t.id} className={tab === t.id ? 'on' : ''} onClick={() => setTab(t.id)} aria-current={tab === t.id}>
            {t.icon}{t.label}
          </button>
        ))}
      </nav>
    </SessionProvider>
  )
}

export default function App() {
  return <StoreProvider><Shell /></StoreProvider>
}
