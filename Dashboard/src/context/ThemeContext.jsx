import React, { createContext, useEffect, useState } from 'react'
import { API_BASE } from './AuthContext'

export const ThemeContext = createContext({ theme: 'light', setTheme: (t) => {} })

export function ThemeProvider({ children }) {
  const [theme, setThemeState] = useState('light')

  useEffect(() => {
    let mounted = true
    async function load() {
      try {
        const res = await fetch(`${API_BASE}/api/v1/settings`)
        if (!res.ok) throw new Error('no settings')
        const j = await res.json()
        if (!mounted) return
        const t = j.theme || 'light'
        setThemeState(t)
        applyThemeClass(t)
      } catch (err) {
        // fallback to localStorage or default
        const ls = window.localStorage.getItem('theme') || 'light'
        setThemeState(ls)
        applyThemeClass(ls)
      }
    }
    load()
    return () => {
      mounted = false
    }
  }, [])

  function applyThemeClass(t) {
    const root = document.documentElement
    if (!root) return
    if (t === 'dark') {
      root.classList.add('dark')
      root.classList.add('theme-dark')
      window.localStorage.setItem('theme', 'dark')
    } else {
      root.classList.remove('dark')
      root.classList.remove('theme-dark')
      window.localStorage.setItem('theme', 'light')
    }
  }

  function setTheme(t) {
    setThemeState(t)
    applyThemeClass(t)
  }

  return <ThemeContext.Provider value={{ theme, setTheme }}>{children}</ThemeContext.Provider>
}
