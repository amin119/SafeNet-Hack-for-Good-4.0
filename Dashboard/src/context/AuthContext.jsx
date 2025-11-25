import React, { createContext, useContext, useEffect, useState } from 'react'

const AuthContext = createContext(null)

// Default to the provided backend when VITE_API_BASE is not set.
// In production set `VITE_API_BASE` in your environment to override this.
export const API_BASE = import.meta.env.VITE_API_BASE || 'http://34.155.156.190:8000'

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [token, setToken] = useState(null)

  useEffect(() => {
    try {
      const raw = localStorage.getItem('sn_auth')
      if (raw) {
        const parsed = JSON.parse(raw)
        setUser(parsed.user || null)
        setToken(parsed.token || null)
      }
    } catch (e) {
      console.warn('Auth restore failed', e)
    }
  }, [])

  async function login({ email, password }) {
    const res = await fetch(`${API_BASE}/api/v1/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    })

    if (!res.ok) {
      const err = await res.json().catch(() => ({}))
      throw new Error(err.detail || 'Login failed')
    }

    const data = await res.json()
    const t = data.access_token
    const u = data.user
    // Enforce admin-only access on the frontend: do not accept non-admin users.
    if (!u || !u.is_admin) {
      throw new Error('Admin access required')
    }

    setToken(t)
    setUser(u)
    try { localStorage.setItem('sn_auth', JSON.stringify({ token: t, user: u })) } catch (e) {}
    return u
  }

  async function signup({ email, password, full_name }) {
    const res = await fetch(`${API_BASE}/api/v1/auth/signup`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, full_name }),
    })
    if (!res.ok) {
      const err = await res.json().catch(() => ({}))
      throw new Error(err.detail || 'Signup failed')
    }
    return await res.json()
  }

  function logout() {
    setUser(null)
    setToken(null)
    try { localStorage.removeItem('sn_auth') } catch (e) {}
  }

  function fetchWithAuth(input, init = {}) {
    const headers = new Headers(init.headers || {})
    if (token) headers.set('Authorization', `Bearer ${token}`)

    // If a relative path is provided, prefix with API_BASE so callers can pass '/api/..'
    let target = input
    if (typeof input === 'string' && input.startsWith('/')) {
      target = `${API_BASE}${input}`
    }

    return fetch(target, { ...init, headers })
  }

  return (
    <AuthContext.Provider value={{ user, token, login, logout, signup, fetchWithAuth }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  return useContext(AuthContext)
}
