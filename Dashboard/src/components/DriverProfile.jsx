import React from 'react'
import InfoGrid from './InfoGrid'

export default function DriverProfile({ driver = {} }) {
  // Build vehicle info from car fields
  const vehicleInfo = [driver.car_make, driver.car_model, driver.car_year]
    .filter(v => v)
    .join(' ') || (driver.vehicle || '-')
  
  const items = [
    { label: 'Name', value: driver.name || driver.full_name || '-' },
    { label: 'Vehicle', value: vehicleInfo },
    { label: 'License Plate', value: driver.license_plate || driver.licensePlate || '-' },
    { label: 'Car Color', value: driver.car_color || driver.carColor || '-' },
    { label: 'Last Trip', value: driver.lastTrip ? driver.lastTrip : '-' },
    { label: 'Total Miles', value: driver.miles ? driver.miles : '-' },
  ]

  // Parse medical status if it's an array or string
  let medicalStatusDisplay = '-'
  if (driver.medical_status) {
    if (Array.isArray(driver.medical_status)) {
      medicalStatusDisplay = driver.medical_status.length > 0 ? driver.medical_status.join(', ') : '-'
    } else if (typeof driver.medical_status === 'string') {
      medicalStatusDisplay = driver.medical_status
    }
  }

  // Parse emergency contact
  let emergencyContactDisplay = '-'
  if (driver.emergency_contact) {
    if (typeof driver.emergency_contact === 'object' && driver.emergency_contact.name) {
      emergencyContactDisplay = `${driver.emergency_contact.name} (${driver.emergency_contact.relation || 'contact'})`
    } else if (typeof driver.emergency_contact === 'string') {
      emergencyContactDisplay = driver.emergency_contact
    }
  }

  return (
    <div>
      <InfoGrid items={items} />
      
      <div className="border-t border-gray-200 dark:border-gray-700 pt-4 mt-4">
        <h4 className="font-semibold text-gray-900 dark:text-white mb-2">Medical Information</h4>
        <div className="space-y-2">
          <div>
            <p className="text-xs text-gray-500 dark:text-gray-400">Medical Conditions</p>
            <p className="text-sm text-gray-700 dark:text-gray-300">{medicalStatusDisplay}</p>
          </div>
          <div>
            <p className="text-xs text-gray-500 dark:text-gray-400">Emergency Contact</p>
            <p className="text-sm text-gray-700 dark:text-gray-300">{emergencyContactDisplay}</p>
          </div>
        </div>
      </div>

      <div className="border-t border-gray-200 dark:border-gray-700 pt-4 mt-4">
        <h4 className="font-semibold text-gray-900 dark:text-white mb-2">Driving History</h4>
        <p className="text-gray-600 dark:text-gray-300 text-sm">{(driver.history || []).join(' ')}</p>
      </div>
    </div>
  )
}
