import React, { useEffect, useState } from 'react'
import { API_BASE } from '../context/AuthContext'
import { useNavigate } from 'react-router-dom'

export default function VulnerableDriversTable() {
  const [rows, setRows] = useState([])
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const navigate = useNavigate()

  useEffect(() => {
    let mounted = true
    const fetchDrivers = async () => {
      setLoading(true)
      try {
        const res = await fetch(`${API_BASE}/api/v1/drivers`)
        if (!res.ok) throw new Error(`failed to fetch drivers: ${res.status}`)
        const data = await res.json()
        if (!mounted) return
        // map api fields to table rows
        const mapped = (data || []).map((d) => ({
          id: d.id,
          name: d.name,
          category: d.category || '-',
          status: d.scoreLabel || '-',
          score: d.score || 0,
          last: d.lastTrip || '-',
        }))
        setRows(mapped)
      } catch (err) {
        console.error(err)
        if (mounted) setError(err.message)
      } finally {
        if (mounted) setLoading(false)
      }
    }

    fetchDrivers()
    return () => {
      mounted = false
    }
  }, [])

  return (
    <div>
      <h3 className="text-lg font-bold text-gray-900 dark:text-white">Suivi des conducteurs vulnérables</h3>
      <div className="overflow-x-auto mt-4">
        {loading ? (
          <p className="text-sm text-gray-500">Loading drivers...</p>
        ) : error ? (
          <p className="text-sm text-red-500">{error}</p>
        ) : (
          <table className="w-full text-left">
            <thead className="border-b border-gray-200 dark:border-gray-700">
              <tr>
                <th className="p-3 text-sm font-semibold text-gray-500 dark:text-gray-400">Driver Name</th>
                <th className="p-3 text-sm font-semibold text-gray-500 dark:text-gray-400">Category</th>
                <th className="p-3 text-sm font-semibold text-gray-500 dark:text-gray-400">Alert Status</th>
                <th className="p-3 text-sm font-semibold text-gray-500 dark:text-gray-400">Last Trip</th>
                <th className="p-3"></th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r, i) => (
                <tr key={r.id || i} className={i < rows.length - 1 ? 'border-b border-gray-200 dark:border-gray-700' : ''}>
                  <td className="p-3 font-medium">{r.name}</td>
                  <td className="p-3 text-gray-600 dark:text-gray-300">{r.category}</td>
                  <td className="p-3"><span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${r.score >= 80 ? 'bg-success-green/20 text-success-green' : (r.score >= 50 ? 'bg-warning-amber/20 text-warning-amber' : 'bg-alert-red/20 text-alert-red')}`}>{r.status}</span></td>
                  <td className="p-3 text-gray-600 dark:text-gray-300">{r.last}</td>
                  <td className="p-3 text-right"><button onClick={() => navigate(`/drivers?device=${encodeURIComponent(r.id)}`)} className="text-primary font-medium text-sm">View</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </div>
  )
}
