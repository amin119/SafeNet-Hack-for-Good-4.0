import React, { useEffect, useState } from 'react'
import { API_BASE } from '../context/AuthContext'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import InfoGrid from '../components/InfoGrid'
import EventTimeline from '../components/EventTimeline'
import NotificationsList from '../components/NotificationsList'
import DiagnosticsList from '../components/DiagnosticsList'
import useDocumentTitle from '../hooks/useDocumentTitle'
import { useLocation } from 'react-router-dom'

export default function AccidentReport() {
  useDocumentTitle('DriverShield - Accident Report')
  const { search } = useLocation()
  const params = new URLSearchParams(search)
  const device = params.get('device')

  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const [report, setReport] = useState(null)

  useEffect(() => {
    let mounted = true
    const fetchReport = async () => {
      if (!device) return
      setLoading(true)
      try {
        const res = await fetch(`${API_BASE}/api/v1/reports/accident/${encodeURIComponent(device)}`)
        if (!res.ok) throw new Error(`fetch accident report failed: ${res.status}`)
        const data = await res.json()
        if (mounted) setReport(data)
      } catch (err) {
        console.error(err)
        if (mounted) setError(err.message)
      } finally {
        if (mounted) setLoading(false)
      }
    }
    fetchReport()
    return () => { mounted = false }
  }, [device])

  const firstIncident = report && report.incidents && report.incidents.length ? report.incidents[0] : null
  const p = firstIncident && firstIncident.payload ? firstIncident.payload : {}

  const incidentSummary = firstIncident ? [
    { label: 'Date & Time', value: new Date(firstIncident.timestamp).toLocaleString() },
    { label: 'Location', value: p.location || 'Unknown' },
    { label: 'Weather', value: p.weather || 'Unknown' },
    { label: 'Speed at Impact', value: p.telemetry ? `${p.telemetry.speed || 'N/A'} mph` : 'N/A', valueClass: 'text-alert-red flex items-center gap-1.5' },
    { label: 'Posted Speed Limit', value: p.posted_speed_limit || 'Unknown' },
    { label: 'Impact Force', value: p.impact_force || 'N/A', valueClass: 'text-alert-red flex items-center gap-1.5' },
  ] : []

  const timelineItems = firstIncident && Array.isArray(p.events) ? p.events.map((ev, idx) => ({ icon: ev.icon || 'route', title: ev.title || 'Event', subtitle: ev.subtitle || JSON.stringify(ev), timeLabel: ev.timeLabel || `-${idx} min`, tone: ev.tone })) : []

  const notifications = firstIncident ? [
    { icon: 'car_crash', title: firstIncident.reason || p.reason || 'Accident Detected', subtitle: firstIncident.timestamp || '', toneClass: 'bg-alert-red/20 text-alert-red' }
  ] : []

  const diagnostics = firstIncident ? [
    { label: 'Report Count', value: `${report.incidents.length}`, valueClass: 'text-alert-red flex items-center gap-2' },
    { label: 'Severity', value: firstIncident.severity || 'Unknown' },
    { label: 'Score', value: `${firstIncident.score}` },
  ] : []

  return (
    <div>
      <PageHeader title="Accident Report" subtitle={device ? `Device: ${device}` : 'Accident Report'} backTo={'/reports'} />

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-6">
        <div className="lg:col-span-2 flex flex-col gap-6">
          <Card title="Incident Summary">
            {loading ? <div className="p-4">Loading...</div> : error ? <div className="p-4 text-red-500">{error}</div> : <InfoGrid items={incidentSummary} />}
          </Card>

          <Card>
            {loading ? <div className="p-4">Loading...</div> : error ? <div className="p-4 text-red-500">{error}</div> : <EventTimeline items={timelineItems} />}
          </Card>
        </div>

        <div className="flex flex-col gap-6">
          <Card title="Post-Incident Notifications">
            {loading ? <div className="p-4">Loading...</div> : error ? <div className="p-4 text-red-500">{error}</div> : <NotificationsList items={notifications} />}
          </Card>

          <Card title="Vehicle Diagnostics">
            {loading ? <div className="p-4">Loading...</div> : error ? <div className="p-4 text-red-500">{error}</div> : <DiagnosticsList items={diagnostics} />}
          </Card>
        </div>
      </div>
    </div>
  )
}
