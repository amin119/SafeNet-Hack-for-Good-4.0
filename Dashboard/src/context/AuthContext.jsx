import React, { createContext, useContext, useEffect, useState } from 'react'

const AuthContext = createContext(null)

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)

  useEffect(() => {
    try {
      const raw = localStorage.getItem('sn_auth')
      if (raw) setUser(JSON.parse(raw))
    } catch (e) {
      console.warn('Auth restore failed', e)
    }
  }, [])

  function login({ email, password }) {
    // Fake auth - replace with real API call
    return new Promise((resolve, reject) => {
      setTimeout(() => {
        if (!email) return reject(new Error('Email required'))
        const u = { name: 'Admin User', email }
        setUser(u)
        try { localStorage.setItem('sn_auth', JSON.stringify(u)) } catch (e) {}
        resolve(u)
      }, 400)
    })
  }

  function logout() {
    setUser(null)
    try { localStorage.removeItem('sn_auth') } catch (e) {}
  }

  return (
    <AuthContext.Provider value={{ user, login, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  return useContext(AuthContext)
}
