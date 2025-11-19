import React, { useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import StatsCard from '../components/StatsCard'
import VulnerableDriversTable from '../components/VulnerableDriversTable'
import RiskAnalysis from '../components/RiskAnalysis'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import FilterBar from '../components/FilterBar'
import DonutChart from '../components/DonutChart'
import LegendList from '../components/LegendList'
import useDocumentTitle from '../hooks/useDocumentTitle'

const legendItems = [
  { label: 'Phone Use', value: 6, color: 'bg-alert-red' },
  { label: 'Drowsiness', value: 4, color: 'bg-warning-amber' },
  { label: 'Inattention', value: 2, color: 'bg-info-teal' },
]

export default function Dashboard() {
  useDocumentTitle('DriverShield - Dashboard')

  const [summary, setSummary] = useState(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const navigate = useNavigate()
  const auth = useAuth()
  useEffect(() => {
    let mounted = true
    const fetchSummary = async () => {
      setLoading(true)
      try {
        // Use fetchWithAuth when available so the Authorization header is set.
        const res = auth && auth.fetchWithAuth
          ? await auth.fetchWithAuth('/api/v1/dashboard/summary')
          : await fetch('/api/v1/dashboard/summary')

        if (res.status === 401) {
          navigate('/login')
          return
        }

        if (!res.ok) throw new Error(`dashboard summary fetch failed: ${res.status}`)
        const data = await res.json()
        if (!mounted) return
        setSummary(data)
      } catch (err) {
        console.error(err)
        if (mounted) setError(err.message)
      } finally {
        if (mounted) setLoading(false)
      }
    }

    fetchSummary()
    return () => {
      mounted = false
    }
  }, [auth, navigate])

  return (
    <div>
      <div className="flex flex-wrap justify-between items-center gap-4">
        <PageHeader title="Dashboard" />
        <FilterBar />
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6 mt-6">
        <StatsCard title="Total Drivers Monitored" value={summary ? summary.total_drivers : '—'} delta="+1.5%" deltaType="up" />
        <StatsCard title="Active High-Risk Alerts" value={summary ? summary.active_high_risk_alerts : '—'} delta="+8.2%" deltaType="up" />
        <StatsCard title="Average Fleet Score" value={summary ? summary.average_fleet_score : '—'} delta="-2.1%" deltaType="down" />
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-3 gap-6 mt-6">
        <div className="xl:col-span-2">
          <Card>
            <VulnerableDriversTable />
          </Card>
        </div>
        <Card>
          <h3 className="text-lg font-bold text-gray-900 dark:text-white">Détection de Distraction &amp; Fatigue</h3>
          <DonutChart value={summary ? (summary.event_breakdown.phone_use + summary.event_breakdown.drowsiness + summary.event_breakdown.inattention) : 0} label="Events" />
          <LegendList items={legendItems} />
        </Card>
      </div>

      <div className="rounded-xl p-6 bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700 mt-6">
        <RiskAnalysis
          speeding={summary ? summary.speeding_incidents : 0}
          hardBraking={summary ? summary.hard_braking : 0}
          sharpCornering={summary ? summary.sharp_cornering : 0}
        />
      </div>
    </div>
  )
}
