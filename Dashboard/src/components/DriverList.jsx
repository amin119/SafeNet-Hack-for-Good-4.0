import React from 'react'

export default function DriverList({ drivers = [], selectedId, onSelect }) {
  return (
    <div className="space-y-2">
      {drivers.map((d) => (
        <button
          key={d.id}
          onClick={() => onSelect(d)}
          className={`w-full text-left p-3 rounded-lg ${selectedId === d.id ? 'bg-primary/10 text-primary dark:bg-primary/20 dark:text-white' : 'hover:bg-gray-50 dark:hover:bg-white/5'}`}>
          <p className="font-medium">{d.name}</p>
          <p className="text-sm text-gray-500 dark:text-gray-400">{d.policy}</p>
        </button>
      ))}
    </div>
  )
}
