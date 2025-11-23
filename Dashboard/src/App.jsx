import React from 'react'
import { Routes, Route, Navigate } from 'react-router-dom'
import Layout from './components/Layout'
import ErrorBoundary from './components/ErrorBoundary'
import Dashboard from './pages/Dashboard'
import Drivers from './pages/Drivers'
import Reports from './pages/Reports'
import AccidentReport from './pages/AccidentReport'
import MonthlyReport from './pages/MonthlyReport'
import Events from './pages/Events'
import Settings from './pages/Settings'
import Login from './pages/Login'
import RequireAuth from './components/RequireAuth'
import { AuthProvider } from './context/AuthContext'

export default function App() {
  return (
    <AuthProvider>
      <ErrorBoundary>
        <Routes>
          <Route path="/login" element={<Login />} />
          <Route path="/" element={<Navigate to="/dashboard" replace />} />
          <Route path="/dashboard" element={<RequireAuth requireAdmin={true}><Layout><Dashboard /></Layout></RequireAuth>} />
          <Route path="/drivers" element={<RequireAuth><Layout><Drivers /></Layout></RequireAuth>} />
          <Route path="/reports" element={<RequireAuth><Layout><Reports /></Layout></RequireAuth>} />
          <Route path="/reports/accident" element={<RequireAuth><Layout><AccidentReport /></Layout></RequireAuth>} />
          <Route path="/reports/monthly" element={<RequireAuth><Layout><MonthlyReport /></Layout></RequireAuth>} />
          <Route path="/events" element={<RequireAuth requireAdmin={true}><Layout><Events /></Layout></RequireAuth>} />
          <Route path="/settings" element={<RequireAuth><Layout><Settings /></Layout></RequireAuth>} />
        </Routes>
      </ErrorBoundary>
    </AuthProvider>
  )
}

