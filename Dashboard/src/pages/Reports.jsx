import React, { useEffect, useState } from 'react'
import { API_BASE } from '../context/AuthContext'
import { useNavigate } from 'react-router-dom'
import SimpleTable from '../components/SimpleTable'
import PageHeader from '../components/PageHeader'
import useDocumentTitle from '../hooks/useDocumentTitle'

export default function Reports() {
  const navigate = useNavigate()
  useDocumentTitle('DriverShield - Reports Overview')

  const [rowsData, setRowsData] = useState([])
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)

  useEffect(() => {
    let mounted = true
    const fetchOverview = async () => {
      setLoading(true)
      try {
        const res = await fetch(`${API_BASE}/api/v1/reports/overview`)
        if (!res.ok) throw new Error(`fetch reports overview failed: ${res.status}`)
        const data = await res.json()
        if (!mounted) return
        setRowsData(data)
      } catch (err) {
        console.error(err)
        if (mounted) setError(err.message)
      } finally {
        if (mounted) setLoading(false)
      }
    }
    fetchOverview()
    return () => { mounted = false }
  }, [])

  // filtering / sorting state
  const [filterRisk, setFilterRisk] = useState('All')
  const [filterAccident, setFilterAccident] = useState('all') // 'all' | 'yes' | 'no'
  const [sortBy, setSortBy] = useState('client')
  const [sortDir, setSortDir] = useState('asc')

  const riskOrder = { 'High Risk': 3, 'Medium Risk': 2, 'Low Risk': 1 }

  const displayedData = React.useMemo(() => {
    let out = Array.isArray(rowsData) ? rowsData.slice() : []
    // filter by risk
    if (filterRisk && filterRisk !== 'All') {
      out = out.filter((r) => (r.risk || '').toLowerCase() === filterRisk.toLowerCase())
    }
    // filter by accident presence
    if (filterAccident === 'yes') out = out.filter((r) => !!r.hasAccident)
    if (filterAccident === 'no') out = out.filter((r) => !r.hasAccident)

    // sort
    out.sort((a, b) => {
      let av, bv
      if (sortBy === 'client') {
        av = (a.client || '').toLowerCase(); bv = (b.client || '').toLowerCase()
        return sortDir === 'asc' ? av.localeCompare(bv) : bv.localeCompare(av)
      }
      if (sortBy === 'policy') {
        av = (a.policy || '').toLowerCase(); bv = (b.policy || '').toLowerCase()
        return sortDir === 'asc' ? av.localeCompare(bv) : bv.localeCompare(av)
      }
      if (sortBy === 'risk') {
        av = riskOrder[a.risk] || 0; bv = riskOrder[b.risk] || 0
        return sortDir === 'asc' ? av - bv : bv - av
      }
      return 0
    })

    return out
  }, [rowsData, filterRisk, filterAccident, sortBy, sortDir])

  const columns = [
    { header: 'Client', key: 'client', render: (r) => (
      <div className="flex items-center gap-3">
        <div className="bg-center bg-no-repeat aspect-square bg-cover rounded-full size-10" style={{ backgroundImage: "url('https://via.placeholder.com/48')" }}></div>
        <div>
          <p className="font-medium text-gray-900 dark:text-white">{r.client}</p>
          <p className="text-sm text-gray-500 dark:text-gray-400">{(r.client || '').toLowerCase().replace(' ', '')}@example.com</p>
        </div>
      </div>
    ) },
    { header: 'Policy Number', key: 'policy' },
    { header: 'Risk Level', key: 'risk', render: (r) => (
      <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${r.risk === 'High Risk' ? 'bg-alert-red/10 text-alert-red' : r.risk === 'Low Risk' ? 'bg-success-green/10 text-success-green' : 'bg-warning-amber/10 text-warning-amber'}`}>{r.risk}</span>
    ) }
  ]

  const rows = (rowsData || []).map((r) => ({
    ...r,
    actions: (
      <div className="text-right">
        <button onClick={() => navigate(`/reports/accident?device=${encodeURIComponent(r.id)}`)} className={`inline-flex h-9 shrink-0 items-center justify-center gap-x-1.5 rounded-md px-3 text-sm font-medium ${r.hasAccident ? 'border border-alert-red/50 bg-alert-red/10 text-alert-red' : 'border border-gray-300 dark:border-gray-600'}`}>
          <span className="material-symbols-outlined text-base">car_crash</span>
          <span>{r.hasAccident ? 'Accident Report' : 'No Accidents'}</span>
        </button>
        <button onClick={() => navigate(`/reports/monthly?device=${encodeURIComponent(r.id)}`)} className="inline-flex ml-2 h-9 shrink-0 items-center justify-center gap-x-1.5 rounded-md border border-gray-300 dark:border-gray-600 px-3 text-sm font-medium hover:bg-gray-50 dark:hover:bg-white/5">
          <span className="material-symbols-outlined text-base">calendar_month</span>
          <span>Monthly Report</span>
        </button>
      </div>
    )
  }))

  // use displayedData (filtered/sorted) to create table rows
  const rowsToRender = (displayedData || []).map((r) => ({
    ...r,
    actions: (
      <div className="text-right">
        <button onClick={() => navigate(`/reports/accident?device=${encodeURIComponent(r.id)}`)} className={`inline-flex h-9 shrink-0 items-center justify-center gap-x-1.5 rounded-md px-3 text-sm font-medium ${r.hasAccident ? 'border border-alert-red/50 bg-alert-red/10 text-alert-red' : 'border border-gray-300 dark:border-gray-600'}`}>
          <span className="material-symbols-outlined text-base">car_crash</span>
          <span>{r.hasAccident ? 'Accident Report' : 'No Accidents'}</span>
        </button>
        <button onClick={() => navigate(`/reports/monthly?device=${encodeURIComponent(r.id)}`)} className="inline-flex ml-2 h-9 shrink-0 items-center justify-center gap-x-1.5 rounded-md border border-gray-300 dark:border-gray-600 px-3 text-sm font-medium hover:bg-gray-50 dark:hover:bg-white/5">
          <span className="material-symbols-outlined text-base">calendar_month</span>
          <span>Monthly Report</span>
        </button>
      </div>
    )
  }))

  return (
    <div>
      <PageHeader title={'Reports Overview'} subtitle={'Manage and view all client reports.'} />

      <div className="flex items-center gap-2 mt-6">
        <div className="flex items-center gap-2">
          <label className="text-sm text-gray-600">Risk:</label>
          <select value={filterRisk} onChange={(e) => setFilterRisk(e.target.value)} className="rounded-md border px-2 py-1 text-sm">
            <option>All</option>
            <option>High Risk</option>
            <option>Medium Risk</option>
            <option>Low Risk</option>
          </select>
        </div>

        <div className="flex items-center gap-2">
          <label className="text-sm text-gray-600">Accident:</label>
          <select value={filterAccident} onChange={(e) => setFilterAccident(e.target.value)} className="rounded-md border px-2 py-1 text-sm">
            <option value="all">All</option>
            <option value="yes">Has Accident</option>
            <option value="no">No Accident</option>
          </select>
        </div>

        <div className="flex items-center gap-2">
          <label className="text-sm text-gray-600">Sort:</label>
          <select value={sortBy} onChange={(e) => setSortBy(e.target.value)} className="rounded-md border px-2 py-1 text-sm">
            <option value="client">Client</option>
            <option value="policy">Policy</option>
            <option value="risk">Risk</option>
          </select>
          <button onClick={() => setSortDir((s) => s === 'asc' ? 'desc' : 'asc')} className="rounded-md border px-2 py-1 text-sm">{sortDir === 'asc' ? '▲' : '▼'}</button>
        </div>
      </div>

      <div className="rounded-xl bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700 overflow-hidden mt-6">
        {loading ? (
          <div className="p-6">Loading...</div>
        ) : error ? (
          <div className="p-6 text-red-500">{error}</div>
        ) : (
          <>
            <SimpleTable columns={columns} rows={rowsToRender} />
            <div className="p-4 border-t border-gray-200 dark:border-gray-700 flex items-center justify-between">
              <p className="text-sm text-gray-500 dark:text-gray-400">Showing 1 to {rowsToRender.length} of {rowsToRender.length} results</p>
              <div className="flex items-center gap-2">
                <button className="inline-flex items-center justify-center size-8 rounded-md border border-gray-300 dark:border-gray-600 text-sm font-medium hover:bg-gray-50 dark:hover:bg-white/5 disabled:opacity-50" disabled><span className="material-symbols-outlined text-base">chevron_left</span></button>
                <button className="inline-flex items-center justify-center size-8 rounded-md border border-gray-300 dark:border-gray-600 text-sm font-medium hover:bg-gray-50 dark:hover:bg-white/5"><span className="material-symbols-outlined text-base">chevron_right</span></button>
              </div>
            </div>
          </>
        )}
      </div>
    </div>
  )
}
