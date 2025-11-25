import React, { useState, useEffect } from 'react'
import { API_BASE } from '../context/AuthContext'
import { useLocation } from 'react-router-dom'
import StatsCard from '../components/StatsCard'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import DriverList from '../components/DriverList'
import DriverProfile from '../components/DriverProfile'
import DriverScore from '../components/DriverScore'
import AlertLog from '../components/AlertLog'
import RiskFactors from '../components/RiskFactors'
import useDocumentTitle from '../hooks/useDocumentTitle'

export default function Drivers() {
  useDocumentTitle('DriverShield - Driver Details')

  const { search } = useLocation()
  const params = new URLSearchParams(search)
  const deviceParam = params.get('device')

  const [drivers, setDrivers] = useState([])
  const [searchTerm, setSearchTerm] = useState('')
  const [selectedSummary, setSelectedSummary] = useState(null) // summary from list endpoint
  const [selectedDetails, setSelectedDetails] = useState(null) // details from get_driver endpoint
  const [loadingList, setLoadingList] = useState(false)
  const [loadingDetails, setLoadingDetails] = useState(false)
  const [error, setError] = useState(null)

  // fetch drivers list on mount
  useEffect(() => {
    const fetchDrivers = async () => {
      setLoadingList(true)
      try {
        const res = await fetch(`${API_BASE}/api/v1/drivers`)
        if (!res.ok) throw new Error(`list drivers failed: ${res.status}`)
        const data = await res.json()
        setDrivers(data)
        if (data && data.length > 0) {
          // if a device query param is present, select that driver
          if (deviceParam) {
            const found = data.find((dd) => dd.id === deviceParam)
            if (found) setSelectedSummary(found)
            else setSelectedSummary(data[0])
          } else {
            setSelectedSummary(data[0])
          }
        }
      } catch (err) {
        console.error(err)
        setError(err.message)
      } finally {
        setLoadingList(false)
      }
    }
    fetchDrivers()
  }, [])

  // fetch details when selectedSummary changes
  useEffect(() => {
    if (!selectedSummary) return
    const fetchDetails = async () => {
      setLoadingDetails(true)
      try {
        const res = await fetch(`${API_BASE}/api/v1/drivers/${selectedSummary.id}`)
        if (!res.ok) throw new Error(`get driver failed: ${res.status}`)
        const data = await res.json()
        setSelectedDetails(data)
      } catch (err) {
        console.error(err)
        setError(err.message)
      } finally {
        setLoadingDetails(false)
      }
    }
    fetchDetails()
  }, [selectedSummary])

  // map backend alerts into AlertLog items
  const alertItems = (selectedDetails && selectedDetails.alerts ? selectedDetails.alerts.map((a) => ({
    icon: a.severity === 'high' ? 'emergency' : (a.severity === 'moderate' ? 'speed' : 'warning'),
    title: a.title || `${a.severity} alert`,
    subtitle: `${a.score} — ${a.timestamp}`,
  })) : [])

  const riskItems = selectedDetails && selectedDetails.risk_factors ? selectedDetails.risk_factors : []

  // additional telemetry from backend
  const avgRpm = selectedDetails && selectedDetails.avgRpm ? selectedDetails.avgRpm : (selectedSummary && selectedSummary.avgRpm ? selectedSummary.avgRpm : '-')
  const braking = selectedDetails && selectedDetails.braking !== undefined && selectedDetails.braking !== null ? selectedDetails.braking : (selectedSummary && selectedSummary.braking ? selectedSummary.braking : '-')
  const cornering = selectedDetails && selectedDetails.cornering !== undefined && selectedDetails.cornering !== null ? selectedDetails.cornering : (selectedSummary && selectedSummary.cornering ? selectedSummary.cornering : '-')
  const speedingEvents = (selectedDetails && typeof selectedDetails.speedingEvents === 'number') ? selectedDetails.speedingEvents : (selectedSummary && typeof selectedSummary.speedingEvents === 'number' ? selectedSummary.speedingEvents : '-')

  // client-side filtered list (search by name, policy or id)
  const filteredDrivers = React.useMemo(() => {
    const term = (searchTerm || '').trim().toLowerCase()
    if (!term) return drivers
    return drivers.filter((d) => {
      const name = (d.name || '').toLowerCase()
      const policy = (d.policy || '').toLowerCase()
      const id = (d.id || '').toLowerCase()
      const email = (d.email || '').toLowerCase()
      return name.includes(term) || policy.includes(term) || id.includes(term) || email.includes(term)
    })
  }, [drivers, searchTerm])

  return (
    <div>
      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6 mt-6">
        <div className="lg:col-span-1">
          <Card title="Drivers">
            <div className="mb-3 flex items-center gap-2">
              <input value={searchTerm} onChange={(e) => setSearchTerm(e.target.value)} placeholder="Search drivers by name, policy or id" className="w-full rounded-md border px-3 py-2 text-sm" />
              {searchTerm && <button onClick={() => setSearchTerm('')} className="text-sm text-gray-500">Clear</button>}
            </div>
            <DriverList drivers={filteredDrivers} selectedId={selectedSummary ? selectedSummary.id : null} onSelect={(d) => setSelectedSummary(d)} />
            {loadingList && <p className="text-sm text-gray-500 mt-2">Loading drivers...</p>}
            {error && <p className="text-sm text-red-500 mt-2">{error}</p>}
          </Card>
        </div>

        <div className="lg:col-span-3">
          <div className="flex items-center justify-between gap-4">
            <div className="flex items-center gap-4">
              <button className="flex items-center justify-center size-10 text-gray-500 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-800/50 rounded-lg">
                <span className="material-symbols-outlined">arrow_back</span>
              </button>
              <div>
                <p className="text-gray-900 dark:text-white text-2xl sm:text-3xl font-bold leading-tight tracking-[-0.03em]">{(selectedSummary && selectedSummary.name) || (selectedDetails && selectedDetails.profile && selectedDetails.profile.name) || '—'}</p>
                <p className="text-gray-500 dark:text-gray-400">Policy #{(selectedSummary && selectedSummary.policy) || (selectedDetails && selectedDetails.profile && selectedDetails.profile.policy) || '—'}</p>
              </div>
            </div>
            <div className="flex gap-3 overflow-x-auto">
              <button className="flex h-8 shrink-0 items-center justify-center gap-x-2 rounded-lg bg-surface border border-surface pl-4 pr-2">
                <p className="text-gray-800 dark:text-gray-200 text-sm font-medium leading-normal">Last 30 Days</p>
                <span className="material-symbols-outlined text-gray-500">arrow_drop_down</span>
              </button>
              <button className="flex h-8 shrink-0 items-center justify-center gap-x-2 rounded-lg bg-primary text-white border border-primary/50 px-4">
                <span className="material-symbols-outlined text-base">download</span>
                <p className="text-sm font-medium leading-normal">Export Data</p>
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-6">
            <div className="lg:col-span-2">
              <Card title="Driver Profile">
                <DriverProfile driver={selectedDetails ? { 
                  ...selectedDetails.profile, 
                  history: (selectedDetails.alerts || []).map(a => a.title),
                  medical_status: selectedDetails.medical_status,
                  emergency_contact: selectedDetails.emergency_contact,
                  full_name: selectedDetails.full_name,
                  name: selectedDetails.full_name,
                  car_make: selectedDetails.car_make,
                  car_model: selectedDetails.car_model,
                  car_year: selectedDetails.car_year,
                  license_plate: selectedDetails.license_plate,
                  car_color: selectedDetails.car_color,
                } : (selectedSummary || {})} />
              </Card>
            </div>

            <DriverScore score={(selectedDetails && selectedDetails.score) || (selectedSummary && selectedSummary.score) || 0} status={(selectedDetails && selectedDetails.scoreLabel) || (selectedSummary && selectedSummary.scoreLabel) || 'Unknown'} />
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mt-6">
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. RPM</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{avgRpm || '-'}</p>
              <p className="text-warning-amber text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_upward</span>Higher than avg.</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. Braking Force</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{braking || '-'}</p>
              <p className="text-success-green text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_downward</span>Within safe range</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. Sharp Cornering</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{cornering || '-'}</p>
              <p className="text-warning-amber text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_upward</span>Borderline aggressive</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Speeding Events</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{speedingEvents}</p>
              <p className="text-alert-red text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">dangerous</span>Action required</p>
            </div>
          </div>

          <div className="grid grid-cols-1 xl:grid-cols-2 gap-6 mt-6">
            <div className="flex flex-col gap-4 rounded-xl p-6 bg-surface border border-surface">
              <h3 className="text-lg font-bold text-gray-900 dark:text-white">Alert Log</h3>
              <AlertLog items={alertItems} />
            </div>
            <div className="flex flex-col gap-4 rounded-xl p-6 bg-surface border border-surface">
              <h3 className="text-lg font-bold text-gray-900 dark:text-white">Additional Risk Factors</h3>
              <RiskFactors items={riskItems} />
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}
