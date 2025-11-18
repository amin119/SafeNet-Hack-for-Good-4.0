import React, { useState } from 'react'
import StatsCard from '../components/StatsCard'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import DriverList from '../components/DriverList'
import DriverProfile from '../components/DriverProfile'
import DriverScore from '../components/DriverScore'
import AlertLog from '../components/AlertLog'
import RiskFactors from '../components/RiskFactors'
import useDocumentTitle from '../hooks/useDocumentTitle'

export default function Drivers() {
  useDocumentTitle('DriverShield - Driver Details')

  const sampleDrivers = [
    { id: 'john_doe', name: 'John Doe', policy: 'POL123456789', email: 'john.doe@example.com', category: 'Elderly', vehicle: 'Old Car', lastTrip: '2h ago', miles: '12,450 mi', score: 65, scoreLabel: 'High Risk', avgRpm: '3,500', braking: '0.45 G', cornering: '0.38 G', speedingEvents: 12, history: ['No accidents reported in the last 24 months. 1 minor fender-bender reported on 03/15/2021.'] },
    { id: 'jane_smith', name: 'Jane Smith', policy: 'POL987654321', email: 'jane.smith@example.com', category: 'Adult', vehicle: 'Sedan', lastTrip: '1d ago', miles: '8,230 mi', score: 88, scoreLabel: 'Low Risk', avgRpm: '2,900', braking: '0.32 G', cornering: '0.25 G', speedingEvents: 2, history: ['No accidents reported.'] },
    { id: 'mike_johnson', name: 'Mike Johnson', policy: 'POL555666', email: 'mike.j@example.com', category: 'Young Adult', vehicle: 'Truck', lastTrip: '3h ago', miles: '20,100 mi', score: 72, scoreLabel: 'Medium Risk', avgRpm: '3,800', braking: '0.50 G', cornering: '0.45 G', speedingEvents: 5, history: ['1 minor accident reported in 2022.'] }
  ]

  const [selected, setSelected] = useState(sampleDrivers[0])

  const alertItems = [
    { icon: 'speed', title: 'Excessive Speeding Detected', subtitle: '15 mph over limit on I-95. Today at 2:45 PM.' },
    { icon: 'phone_iphone', title: 'Distracted Driving (Phone Use)', subtitle: 'Phone detected in hand for 25s. Yesterday at 9:12 AM.' },
    { icon: 'airline_stops', title: 'Sharp Cornering', subtitle: 'High G-force turn on Elm Street. 3 days ago at 6:30 PM.' },
    { icon: 'emergency', title: 'Hard Braking Event', subtitle: 'Sudden stop detected. 4 days ago at 8:05 AM.' },
  ]

  const riskItems = [
    { label: 'Night Driving Frequency', badge: 'High', color: 'warning-amber', progress: '80%' },
    { label: 'Urban vs Highway Driving', badge: '70% Urban', color: 'info-teal', progress: '70%' },
    { label: 'Fatigue Alerts', value: '2 events' },
    { label: 'Unusual Route Deviation', value: '1 instance' },
    { label: 'Weather Condition Driving', value: 'Frequent (Rain)' },
  ]

  return (
    <div>
      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6 mt-6">
        <div className="lg:col-span-1">
          <Card title="Drivers">
            <DriverList drivers={sampleDrivers} selectedId={selected.id} onSelect={setSelected} />
          </Card>
        </div>

        <div className="lg:col-span-3">
          <div className="flex items-center justify-between gap-4">
            <div className="flex items-center gap-4">
              <button className="flex items-center justify-center size-10 text-gray-500 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-800/50 rounded-lg">
                <span className="material-symbols-outlined">arrow_back</span>
              </button>
              <div>
                <p className="text-gray-900 dark:text-white text-2xl sm:text-3xl font-bold leading-tight tracking-[-0.03em]">{selected.name}</p>
                <p className="text-gray-500 dark:text-gray-400">Policy #{selected.policy}</p>
              </div>
            </div>
            <div className="flex gap-3 overflow-x-auto">
              <button className="flex h-8 shrink-0 items-center justify-center gap-x-2 rounded-lg bg-surface border border-surface pl-4 pr-2">
                <p className="text-gray-800 dark:text-gray-200 text-sm font-medium leading-normal">Last 30 Days</p>
                <span className="material-symbols-outlined text-gray-500">arrow_drop_down</span>
              </button>
              <button className="flex h-8 shrink-0 items-center justify-center gap-x-2 rounded-lg bg-primary text-white border border-primary/50 px-4">
                <span className="material-symbols-outlined text-base">download</span>
                <p className="text-sm font-medium leading-normal">Export Data</p>
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-6">
            <div className="lg:col-span-2">
              <Card title="Driver Profile">
                <DriverProfile driver={selected} />
              </Card>
            </div>

            <DriverScore score={selected.score} status={selected.scoreLabel} />
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mt-6">
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. RPM</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{selected.avgRpm}</p>
              <p className="text-warning-amber text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_upward</span>Higher than avg.</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. Braking Force</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{selected.braking}</p>
              <p className="text-success-green text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_downward</span>Within safe range</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Avg. Sharp Cornering</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{selected.cornering}</p>
              <p className="text-warning-amber text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">arrow_upward</span>Borderline aggressive</p>
            </div>
            <div className="flex flex-col gap-2 rounded-xl p-4 bg-surface border border-surface">
              <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">Speeding Events</p>
              <p className="text-gray-900 dark:text-gray-100 text-2xl font-bold">{selected.speedingEvents}</p>
              <p className="text-alert-red text-sm font-medium flex items-center gap-1"><span className="material-symbols-outlined text-base">dangerous</span>Action required</p>
            </div>
          </div>

          <div className="grid grid-cols-1 xl:grid-cols-2 gap-6 mt-6">
            <div className="flex flex-col gap-4 rounded-xl p-6 bg-surface border border-surface">
              <h3 className="text-lg font-bold text-gray-900 dark:text-white">Alert Log</h3>
              <AlertLog items={alertItems} />
            </div>
            <div className="flex flex-col gap-4 rounded-xl p-6 bg-surface border border-surface">
              <h3 className="text-lg font-bold text-gray-900 dark:text-white">Additional Risk Factors</h3>
              <RiskFactors items={riskItems} />
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}
