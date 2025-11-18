import React from 'react'

function Row({ label, value, valueClass = '' }) {
  return (
    <div className="flex items-center justify-between">
      <p className="text-gray-600 dark:text-gray-300">{label}</p>
      <span className={`font-semibold ${valueClass}`}>{value}</span>
    </div>
  )
}

export default function DiagnosticsList({ items = [] }) {
  return (
    <div className="space-y-3 text-sm">
      {items.map((it, idx) => (
        <Row key={idx} {...it} />
      ))}
    </div>
  )
}
