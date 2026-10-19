import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App'
import '@fontsource/roboto-condensed/400.css'
import '@fontsource/roboto-condensed/500.css'
import '@fontsource/roboto-condensed/600.css'
import '@fontsource/roboto-condensed/700.css'
import '@fontsource/roboto-condensed/800.css'
import '@fontsource/libre-caslon-text/400-italic.css'
import './styles.css'

// Ask the browser not to evict saved profiles under storage pressure.
navigator.storage?.persist?.().catch(() => {})

createRoot(document.getElementById('root')!).render(<StrictMode><App /></StrictMode>)
