import React from 'react'
import StatsCard from '../components/StatsCard'
import VulnerableDriversTable from '../components/VulnerableDriversTable'
import RiskAnalysis from '../components/RiskAnalysis'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import FilterBar from '../components/FilterBar'
import DonutChart from '../components/DonutChart'
import LegendList from '../components/LegendList'
import useDocumentTitle from '../hooks/useDocumentTitle'

const legendItems = [
  { label: 'Phone Use', value: 6, color: 'bg-alert-red' },
  { label: 'Drowsiness', value: 4, color: 'bg-warning-amber' },
  { label: 'Inattention', value: 2, color: 'bg-info-teal' },
]

export default function Dashboard() {
  useDocumentTitle('DriverShield - Dashboard')

  return (
    <div>
      <div className="flex flex-wrap justify-between items-center gap-4">
        <PageHeader title="Dashboard" />
        <FilterBar />
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6 mt-6">
        <StatsCard title="Total Drivers Monitored" value="1,482" delta="+1.5%" deltaType="up" />
        <StatsCard title="Active High-Risk Alerts" value="31" delta="+8.2%" deltaType="up" />
        <StatsCard title="Average Fleet Score" value="82/100" delta="-2.1%" deltaType="down" />
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-3 gap-6 mt-6">
        <div className="xl:col-span-2">
          <Card>
            <VulnerableDriversTable />
          </Card>
        </div>
        <Card>
          <h3 className="text-lg font-bold text-gray-900 dark:text-white">Détection de Distraction &amp; Fatigue</h3>
          <DonutChart value={12} label="Events" />
          <LegendList items={legendItems} />
        </Card>
      </div>

      <div className="rounded-xl p-6 bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700 mt-6">
        <RiskAnalysis />
      </div>
    </div>
  )
}
