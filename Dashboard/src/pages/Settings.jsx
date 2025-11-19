import React, { useEffect, useState, useContext } from 'react'
import { ThemeContext } from '../context/ThemeContext'
import Card from '../components/Card'
import FormField from '../components/FormField'
import PageHeader from '../components/PageHeader'
import ToggleRow from '../components/ToggleRow'
import useDocumentTitle from '../hooks/useDocumentTitle'

export default function Settings() {
  useDocumentTitle('DriverShield - Settings')

  const [fullName, setFullName] = useState('Admin User')
  const [email, setEmail] = useState('admin@insurance.co')
  const [language, setLanguage] = useState('English (United States)')
  const [alertsOn, setAlertsOn] = useState(true)
  const [theme, setTheme] = useState('light')
  const [weeklySummary, setWeeklySummary] = useState(true)
  const [policyNotifications, setPolicyNotifications] = useState(false)
  const [dataRetentionDays, setDataRetentionDays] = useState(365)
  const [saving, setSaving] = useState(false)
  const [saveStatus, setSaveStatus] = useState(null)

  const { setTheme: setAppTheme } = useContext(ThemeContext)

  useEffect(() => {
    let mounted = true
    async function loadSettings() {
      try {
        const res = await fetch('http://localhost:8000/api/v1/settings')
        if (!res.ok) {
          throw new Error('Failed to load settings')
        }
        const j = await res.json()
        if (!mounted) return
        setFullName(j.fullName || 'Admin User')
        setEmail(j.email || 'admin@insurance.co')
        setLanguage(j.language || 'English (United States)')
        const serverTheme = j.theme || 'light'
        setTheme(serverTheme)
        // update app-level theme immediately
        try { setAppTheme(serverTheme) } catch (e) {}
        setAlertsOn(Boolean(j.alertsOn))
        setWeeklySummary(Boolean(j.weeklySummary))
        setPolicyNotifications(Boolean(j.policyNotifications))
        setDataRetentionDays(j.dataRetentionDays || 365)
      } catch (err) {
        console.error('Could not load settings', err)
      }
    }

    loadSettings()
    return () => {
      mounted = false
    }
  }, [])

  async function saveChanges() {
    setSaving(true)
    setSaveStatus(null)
    const payload = {
      fullName,
      email,
      language,
      theme,
      alertsOn,
      weeklySummary,
      policyNotifications,
      dataRetentionDays,
    }
    try {
      const res = await fetch('http://localhost:8000/api/v1/settings', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      })
      if (!res.ok) throw new Error('save failed')
      const j = await res.json()
      setSaveStatus('Saved')
      // inform app-level theme provider of the new theme immediately
      try { setAppTheme(j.theme || theme) } catch (e) {}
      // reflect any normalized values from server
      setFullName(j.fullName || fullName)
      setEmail(j.email || email)
      setLanguage(j.language || language)
      setTheme(j.theme || theme)
      setAlertsOn(Boolean(j.alertsOn))
      setWeeklySummary(Boolean(j.weeklySummary))
      setPolicyNotifications(Boolean(j.policyNotifications))
      setDataRetentionDays(j.dataRetentionDays || dataRetentionDays)
    } catch (err) {
      console.error(err)
      setSaveStatus('Error saving')
    } finally {
      setSaving(false)
      setTimeout(() => setSaveStatus(null), 2500)
    }
  }

  return (
    <div>
      <PageHeader title={'Settings'} subtitle={'Update profile, theme, language and notification preferences.'} />

      <div className="p-6 space-y-8 mt-6">
        <Card title="Admin Profile">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <FormField id="fullName" label="Full Name">
              <input value={fullName} onChange={(e) => setFullName(e.target.value)} className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="fullName" type="text" />
            </FormField>
            <FormField id="email" label="Email Address">
              <input value={email} onChange={(e) => setEmail(e.target.value)} className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="email" type="email" />
            </FormField>
            <div>
              <FormField id="password" label="Password">
                <button className="flex w-full justify-center items-center h-10 rounded-lg border border-gray-200 dark:border-gray-700 text-sm font-medium hover:bg-gray-100 dark:hover:bg-gray-800/50">Change Password</button>
              </FormField>
            </div>
            <div className="flex items-end">
              <button onClick={saveChanges} disabled={saving} className="flex h-10 w-full items-center justify-center gap-x-2 rounded-lg bg-primary text-white text-sm font-medium hover:bg-primary/90">
                {saving ? 'Saving...' : 'Save Changes'}
              </button>
            </div>
          </div>
        </Card>

        <Card title="Theme Settings">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <button onClick={() => { setTheme('light'); try { setAppTheme('light') } catch (e) {} }} className={`theme-toggle-btn ${theme === 'light' ? 'active' : ''}`}>
              <div className="flex items-center justify-between">
                <h3 className="font-semibold text-primary">Light Mode</h3>
                <div className={`theme-indicator ${theme === 'light' ? 'active' : ''}`}>
                  <div className="theme-indicator-dot" />
                </div>
              </div>
              <p className="text-sm text-gray-500 dark:text-gray-400 mt-2">White background with potential red accents.</p>
            </button>
            <button onClick={() => { setTheme('dark'); try { setAppTheme('dark') } catch (e) {} }} className={`theme-toggle-btn ${theme === 'dark' ? 'active' : ''}`}>
              <div className="flex items-center justify-between">
                <h3 className="font-semibold text-gray-900 dark:text-white">Dark Mode</h3>
                <div className={`theme-indicator ${theme === 'dark' ? 'active' : ''}`}>
                  <div className="theme-indicator-dot" />
                </div>
              </div>
              <p className="text-sm text-gray-500 dark:text-gray-400 mt-2">Dark blue background with potential red accents.</p>
            </button>
          </div>
        </Card>

        <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
          <Card title="Language Settings">
            <FormField id="language" label="Select Language">
              <select value={language} onChange={(e) => setLanguage(e.target.value)} className="form-select mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="language">
                <option>English (United States)</option>
                <option>Español (España)</option>
                <option>Français (France)</option>
                <option>Deutsch (Deutschland)</option>
              </select>
            </FormField>
          </Card>
          <Card title="Data &amp; Privacy">
            <div className="flex items-center justify-between">
              <p className="font-medium text-gray-800 dark:text-gray-200">Data Retention Policy</p>
              <button className="text-sm text-primary font-medium">View Policy</button>
            </div>
            <div className="mt-4 flex items-center justify-between">
              <p className="font-medium text-gray-800 dark:text-gray-200">Export User Data</p>
              <button className="text-sm text-primary font-medium">Request Export</button>
            </div>
            <div className="mt-4">
              <label className="block text-sm font-medium text-gray-700 dark:text-gray-200">Data retention (days)</label>
              <input type="number" value={dataRetentionDays} onChange={(e) => setDataRetentionDays(parseInt(e.target.value || '0'))} className="mt-1 form-input w-40 rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700" />
            </div>
          </Card>
        </div>

        <Card title="Notification Preferences">
          <div className="space-y-4">
            <ToggleRow title={'High-Risk Driver Alerts'} description={'Get notified for severe driving incidents.'} checked={alertsOn} onChange={(e) => setAlertsOn(e.target.checked)} />
            <ToggleRow title={'Weekly Summary Reports'} description={'Receive a summary of driver performance every Monday.'} checked={weeklySummary} onChange={(e) => setWeeklySummary(e.target.checked)} />
            <ToggleRow title={'Policy Update Notifications'} description={'Get notified when client policies are about to expire.'} checked={policyNotifications} onChange={(e) => setPolicyNotifications(e.target.checked)} />
          </div>
        </Card>
        {saveStatus ? <div className="mt-2 text-sm text-gray-700 dark:text-gray-200">{saveStatus}</div> : null}
      </div>
    </div>
  )
}
