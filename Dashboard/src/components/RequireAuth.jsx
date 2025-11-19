import React from 'react'
import { Navigate, useLocation } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'

export default function RequireAuth({ children, requireAdmin = false }) {
  const auth = useAuth()
  const location = useLocation()

  if (!auth || !auth.user) {
    return <Navigate to="/login" state={{ from: location }} replace />
  }

  if (requireAdmin && !auth.user.is_admin) {
    // non-admin users redirected to a safe page
    return <Navigate to="/" replace />
  }

  return children
}
