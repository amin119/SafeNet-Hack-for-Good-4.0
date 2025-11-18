import React from 'react'

export default function LegendList({ items = [] }) {
  return (
    <div className="space-y-3 mt-4">
      {items.map((it, idx) => (
        <div key={idx} className="flex justify-between items-center text-sm">
          <span className="flex items-center gap-2"><div className={`w-3 h-3 rounded-full ${it.color}`}></div>{it.label}</span>
          <span className="font-semibold">{it.value}</span>
        </div>
      ))}
    </div>
  )
}
