import React from 'react'

export default function RiskFactors({ items = [] }) {
  return (
    <div className="space-y-4">
      {items.map((it, idx) => (
        <div key={idx} className="flex items-center justify-between">
          <p className="font-medium">{it.label}</p>
          <div className="flex items-center gap-2">
            {it.badge && <span className={`text-${it.color} font-semibold`}>{it.badge}</span>}
            {it.progress ? (
              <div className="w-24 bg-gray-200 dark:bg-gray-700 rounded-full h-2">
                <div className={`${it.color ? `bg-${it.color}` : 'bg-info-teal'} h-2 rounded-full`} style={{ width: it.progress }}></div>
              </div>
            ) : (
              <span className="font-semibold text-gray-600 dark:text-gray-300">{it.value}</span>
            )}
          </div>
        </div>
      ))}
    </div>
  )
}
