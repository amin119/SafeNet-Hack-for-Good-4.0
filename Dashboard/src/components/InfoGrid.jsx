import React from 'react'

export default function InfoGrid({ items = [] }) {
  return (
    <div className="grid grid-cols-2 md:grid-cols-3 gap-6 text-sm">
      {items.map((it, idx) => (
        <div key={idx}>
          <p className="text-gray-500 dark:text-gray-400">{it.label}</p>
          <p className={`font-medium mt-1 ${it.valueClass || ''}`}>{it.value}</p>
        </div>
      ))}
    </div>
  )
}
