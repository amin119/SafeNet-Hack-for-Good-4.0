import React, { useEffect, useState, useContext } from 'react'
import { ThemeContext } from '../context/ThemeContext'
import { useAuth } from '../context/AuthContext'
import Card from '../components/Card'
import FormField from '../components/FormField'
import PageHeader from '../components/PageHeader'
import ToggleRow from '../components/ToggleRow'
import useDocumentTitle from '../hooks/useDocumentTitle'

export default function Settings() {
  useDocumentTitle('DriverShield - Settings')

  const auth = useAuth()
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

  // User profile fields
  const [userProfile, setUserProfile] = useState(null)
  const [profileLoading, setProfileLoading] = useState(true)
  const [carMake, setCarMake] = useState('')
  const [carModel, setCarModel] = useState('')
  const [carYear, setCarYear] = useState('')
  const [licensePlate, setLicensePlate] = useState('')
  const [carColor, setCarColor] = useState('')
  const [medicalStatus, setMedicalStatus] = useState([])
  const [medicalInput, setMedicalInput] = useState('')
  const [emergencyName, setEmergencyName] = useState('')
  const [emergencyPhone, setEmergencyPhone] = useState('')
  const [emergencyRelation, setEmergencyRelation] = useState('')
  const [showEmergencyForm, setShowEmergencyForm] = useState(false)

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

  // Load user profile
  useEffect(() => {
    loadUserProfile()
  }, [])

  async function loadUserProfile() {
    try {
      setProfileLoading(true)
      const res = await auth.fetchWithAuth('/api/v1/user/profile')
      if (!res.ok) throw new Error('Failed to load profile')
      const data = await res.json()
      setUserProfile(data)
      setFullName(data.full_name || '')
      setEmail(data.email || '')
      setCarMake(data.car_make || '')
      setCarModel(data.car_model || '')
      setCarYear(data.car_year || '')
      setLicensePlate(data.license_plate || '')
      setCarColor(data.car_color || '')
      setMedicalStatus(data.medical_status || [])
      if (data.emergency_contact) {
        setEmergencyName(data.emergency_contact.name || '')
        setEmergencyPhone(data.emergency_contact.phone || '')
        setEmergencyRelation(data.emergency_contact.relation || '')
      }
    } catch (err) {
      console.error('Error loading user profile:', err)
    } finally {
      setProfileLoading(false)
    }
  }

  function addMedicalCondition() {
    if (medicalInput.trim() && !medicalStatus.includes(medicalInput.trim())) {
      setMedicalStatus([...medicalStatus, medicalInput.trim()])
      setMedicalInput('')
    }
  }

  function removeMedicalCondition(index) {
    setMedicalStatus(medicalStatus.filter((_, i) => i !== index))
  }

  function quickAddMedical(condition) {
    if (!medicalStatus.includes(condition)) {
      setMedicalStatus([...medicalStatus, condition])
    }
  }

  async function saveChanges() {
    setSaving(true)
    setSaveStatus(null)

    // First save admin settings
    const adminPayload = {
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
        body: JSON.stringify(adminPayload),
      })
      if (!res.ok) throw new Error('save failed')
      const j = await res.json()
      setSaveStatus('Admin settings saved')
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
      setSaveStatus('Error saving admin settings')
    }

    // Then save user profile
    try {
      const profilePayload = {
        full_name: fullName,
        car_make: carMake,
        car_model: carModel,
        car_year: carYear ? parseInt(carYear) : null,
        license_plate: licensePlate,
        car_color: carColor,
        medical_status: medicalStatus,
        emergency_contact: emergencyName ? {
          name: emergencyName,
          phone: emergencyPhone,
          relation: emergencyRelation,
        } : null,
      }

      const res = await auth.fetchWithAuth('/api/v1/user/profile', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(profilePayload),
      })

      if (!res.ok) throw new Error('Failed to save profile')
      const data = await res.json()
      setUserProfile(data)
      setSaveStatus('All changes saved successfully')
    } catch (err) {
      console.error(err)
      setSaveStatus('Error saving user profile')
    } finally {
      setSaving(false)
      setTimeout(() => setSaveStatus(null), 3000)
    }
  }

  return (
    <div>
      <PageHeader title={'Settings'} subtitle={'Update profile, theme, language and notification preferences.'} />

      <div className="p-6 space-y-8 mt-6">
        <Card title="User Profile">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <FormField id="fullName" label="Full Name">
              <input value={fullName} onChange={(e) => setFullName(e.target.value)} className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="fullName" type="text" />
            </FormField>
            <FormField id="email" label="Email Address">
              <input value={email} onChange={(e) => setEmail(e.target.value)} className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="email" type="email" />
            </FormField>
          </div>
        </Card>

        <Card title="Vehicle Information">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <FormField id="carMake" label="Car Make">
              <input value={carMake} onChange={(e) => setCarMake(e.target.value)} placeholder="e.g., Toyota" className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="carMake" type="text" />
            </FormField>
            <FormField id="carModel" label="Car Model">
              <input value={carModel} onChange={(e) => setCarModel(e.target.value)} placeholder="e.g., Camry" className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="carModel" type="text" />
            </FormField>
            <FormField id="carYear" label="Car Year">
              <input value={carYear} onChange={(e) => setCarYear(e.target.value)} placeholder="e.g., 2022" className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="carYear" type="number" />
            </FormField>
            <FormField id="carColor" label="Car Color">
              <input value={carColor} onChange={(e) => setCarColor(e.target.value)} placeholder="e.g., Blue" className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="carColor" type="text" />
            </FormField>
            <FormField id="licensePlate" label="License Plate" className="md:col-span-2">
              <input value={licensePlate} onChange={(e) => setLicensePlate(e.target.value)} placeholder="e.g., ABC123" className="form-input mt-0 w-full rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 focus:border-primary focus:ring-primary text-gray-900 dark:text-white" id="licensePlate" type="text" />
            </FormField>
          </div>
        </Card>

        <Card title="Medical Information">
          <p className="text-sm text-gray-500 dark:text-gray-400 mb-4">This information helps us provide better alerts and may be shared with emergency responders.</p>
          
          <div className="mb-6">
            <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-3">Medical Conditions</label>
            {medicalStatus.length > 0 && (
              <div className="flex flex-wrap gap-2 mb-4">
                {medicalStatus.map((condition, idx) => (
                  <div key={idx} className="inline-flex items-center gap-2 px-3 py-1 bg-red-100 dark:bg-red-900/30 text-red-800 dark:text-red-300 rounded-full text-sm">
                    <span>{condition}</span>
                    <button
                      onClick={() => removeMedicalCondition(idx)}
                      type="button"
                      className="font-bold hover:text-red-600 dark:hover:text-red-400"
                    >
                      ✕
                    </button>
                  </div>
                ))}
              </div>
            )}
            <div className="flex gap-2 mb-3">
              <input
                type="text"
                value={medicalInput}
                onChange={(e) => setMedicalInput(e.target.value)}
                onKeyPress={(e) => e.key === 'Enter' && addMedicalCondition()}
                placeholder="Add condition and press Enter"
                className="flex-1 form-input rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 text-gray-900 dark:text-white"
              />
              <button
                onClick={addMedicalCondition}
                type="button"
                className="px-4 py-2 bg-primary text-white rounded-lg text-sm font-medium hover:bg-primary/90"
              >
                Add
              </button>
            </div>
            <div className="flex flex-wrap gap-2">
              {['Diabetes', 'High Blood Pressure', 'Asthma', 'Heart Disease', 'Epilepsy'].map((cond) => (
                <button
                  key={cond}
                  onClick={() => quickAddMedical(cond)}
                  type="button"
                  className="text-xs px-2 py-1 bg-gray-200 dark:bg-gray-700 text-gray-700 dark:text-gray-300 rounded hover:bg-gray-300 dark:hover:bg-gray-600"
                >
                  + {cond}
                </button>
              ))}
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 dark:text-gray-300 mb-3">Emergency Contact</label>
            {emergencyName && !showEmergencyForm ? (
              <div className="p-4 bg-gray-100 dark:bg-gray-800/50 rounded-lg mb-3">
                <p className="text-sm"><strong>Name:</strong> {emergencyName}</p>
                <p className="text-sm"><strong>Phone:</strong> {emergencyPhone}</p>
                <p className="text-sm"><strong>Relation:</strong> {emergencyRelation}</p>
                <button
                  onClick={() => setShowEmergencyForm(true)}
                  type="button"
                  className="mt-3 text-sm text-primary font-medium hover:underline"
                >
                  Edit Contact
                </button>
              </div>
            ) : (
              <p className="text-sm text-gray-500 dark:text-gray-400 mb-2">No emergency contact set</p>
            )}
            
            {showEmergencyForm && (
              <div className="space-y-3 p-4 bg-gray-50 dark:bg-gray-900/50 rounded-lg">
                <input
                  type="text"
                  value={emergencyName}
                  onChange={(e) => setEmergencyName(e.target.value)}
                  placeholder="Contact name"
                  className="w-full form-input rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 text-gray-900 dark:text-white"
                />
                <input
                  type="tel"
                  value={emergencyPhone}
                  onChange={(e) => setEmergencyPhone(e.target.value)}
                  placeholder="Phone number"
                  className="w-full form-input rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 text-gray-900 dark:text-white"
                />
                <input
                  type="text"
                  value={emergencyRelation}
                  onChange={(e) => setEmergencyRelation(e.target.value)}
                  placeholder="Relation (e.g., spouse, parent)"
                  className="w-full form-input rounded-lg bg-gray-100 dark:bg-gray-800/50 border-gray-200 dark:border-gray-700 text-gray-900 dark:text-white"
                />
                <button
                  onClick={() => setShowEmergencyForm(false)}
                  type="button"
                  className="text-sm text-primary font-medium hover:underline"
                >
                  Done
                </button>
              </div>
            )}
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

        <div className="flex gap-4">
          <button onClick={saveChanges} disabled={saving} className="flex h-10 px-6 items-center justify-center gap-x-2 rounded-lg bg-primary text-white text-sm font-medium hover:bg-primary/90">
            {saving ? 'Saving...' : 'Save All Changes'}
          </button>
        </div>

        {saveStatus ? <div className="mt-2 text-sm text-gray-700 dark:text-gray-200">{saveStatus}</div> : null}
      </div>
    </div>
  )
}
