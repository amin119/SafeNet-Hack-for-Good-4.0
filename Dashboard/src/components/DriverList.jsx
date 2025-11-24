import React from 'react'

export default function DriverList({ drivers = [], selectedId, onSelect }) {
  return (
    <div className="space-y-2">
      {drivers.map((d) => {
        const carInfo = [d.car_make, d.car_model, d.car_year]
          .filter(v => v)
          .join(' ')
        
        return (
          <button
            key={d.id}
            onClick={() => onSelect(d)}
            className={`w-full text-left p-3 rounded-lg ${selectedId === d.id ? 'bg-primary/10 text-primary dark:bg-primary/20 dark:text-white' : 'hover:bg-gray-50 dark:hover:bg-white/5'}`}>
            <div className="flex items-start justify-between gap-2">
              <div className="flex-1">
                <p className="font-medium">{d.name || d.full_name}</p>
                <p className="text-sm text-gray-500 dark:text-gray-400">{d.policy || 'No policy'}</p>
                {carInfo && (
                  <p className="text-xs text-gray-600 dark:text-gray-500 mt-1">{carInfo}</p>
                )}
              </div>
              {d.medical_status && d.medical_status.length > 0 && (
                <div className="text-xs bg-orange-100 dark:bg-orange-900/30 text-orange-800 dark:text-orange-300 px-2 py-1 rounded whitespace-nowrap">
                  ⚕️ Medical
                </div>
              )}
            </div>
          </button>
        )
      })}
    </div>
  )
}
