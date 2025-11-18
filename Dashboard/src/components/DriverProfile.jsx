import React from 'react'
import InfoGrid from './InfoGrid'

export default function DriverProfile({ driver = {} }) {
  const items = [
    { label: 'Category', value: driver.category ? driver.category : '-' },
    { label: 'Vehicle', value: driver.vehicle ? driver.vehicle : '-' },
    { label: 'Last Trip', value: driver.lastTrip ? driver.lastTrip : '-' },
    { label: 'Total Miles', value: driver.miles ? driver.miles : '-' },
  ]

  return (
    <div>
      <InfoGrid items={items} />
      <div className="border-t border-gray-200 dark:border-gray-700 pt-4">
        <h4 className="font-semibold text-gray-900 dark:text-white mb-2">Driving History</h4>
        <p className="text-gray-600 dark:text-gray-300 text-sm">{(driver.history || []).join(' ')}</p>
      </div>
    </div>
  )
}
