import React from 'react'
import PageHeader from '../components/PageHeader'
import Card from '../components/Card'
import ReportCard from '../components/ReportCard'
import DonutChart from '../components/DonutChart'
import TipItem from '../components/TipItem'
import ComparisonList from '../components/ComparisonList'
import useDocumentTitle from '../hooks/useDocumentTitle'

const stats = [
  { title: 'Avg. Speed', value: '42 mph', foot: '-5% from last month', tone: 'success' },
  { title: 'Avg. Braking Force', value: '0.32 G', foot: '-10% from last month', tone: 'success' },
  { title: 'Avg. Cornering', value: '0.25 G', foot: 'Improved', tone: 'success' },
]

const overview = [
  { label: 'SafeNet Model Detections', value: '38', detail: 'Total events logged this month' },
  { label: 'True Positives', value: '35', detail: '92% Accuracy', toneClass: 'text-success-green' },
  { label: 'False Positives', value: '3', detail: '8% Error Rate', toneClass: 'text-warning-amber' },
  { label: 'Risk Events', value: '2', detail: 'Required review', toneClass: 'text-alert-red' },
]

const tips = [
  { icon: 'local_gas_station', title: 'Maintain Smooth Acceleration', text: "Gentle acceleration improves fuel efficiency. You've done a great job this month!", tone: 'bg-success-green/20 text-success-green' },
  { icon: 'tire_repair', title: 'Check Tire Pressure', text: 'With winter approaching, ensure your tires are properly inflated for better grip in wet conditions.', tone: 'bg-info-teal/20 text-info-teal' },
  { icon: 'light_mode', title: 'Mindful Night Driving', text: 'Continue to be extra cautious during night drives. Remember to use your high beams on empty roads.', tone: 'bg-warning-amber/20 text-warning-amber' },
  { icon: 'oil_barrel', title: 'Upcoming Maintenance', text: 'Your vehicle is due for an oil change in the next 500 miles. Schedule a service soon!', tone: 'bg-primary/20 text-primary' },
]

const comparisonItems = [
  { label: 'Safety Score vs. Average', badge: 'Top 15%', badgeClass: 'text-success-green font-semibold', progress: 85 },
  { label: 'Speeding Events vs. Average', badge: 'Below Avg', badgeClass: 'text-success-green font-semibold', progress: 20 },
  { label: 'Hard Braking vs. Average', value: 'On Par' },
  { label: 'Miles Driven This Month', value: '890 miles' },
  { label: 'Most Active Day', value: 'Wednesday' },
]

export default function MonthlyReport() {
  useDocumentTitle('DriverShield - Monthly Report')

  return (
    <div>
      <PageHeader title={"John Doe's Monthly Report"} subtitle={'October 1 - October 31, 2023'} />

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-6">
        <div className="lg:col-span-2">
          <Card title="Monthly Driving Summary">
            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 text-sm">
              {stats.map((s, i) => (
                <ReportCard key={i} highlight>
                  <p className="text-gray-600 dark:text-gray-300 font-medium">{s.title}</p>
                  <p className="text-gray-900 dark:text-white text-2xl font-bold">{s.value}</p>
                  <p className="text-success-green font-medium flex items-center gap-1">{s.foot}</p>
                </ReportCard>
              ))}
            </div>
          </Card>
        </div>

        <ReportCard>
          <DonutChart value={88} label={'/ 100'} />
          <p className="font-semibold mt-2 text-lg">Monthly Safety Score</p>
          <p className="text-sm text-success-green font-medium">Excellent</p>
        </ReportCard>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-2 xl:grid-cols-4 gap-6 mt-6">
        {overview.map((o, idx) => (
          <div key={idx} className="flex flex-col gap-2 rounded-xl p-4 bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700">
            <p className="text-gray-600 dark:text-gray-300 text-sm font-medium">{o.label}</p>
            <p className="text-gray-900 dark:text-white text-2xl font-bold">{o.value}</p>
            <p className={`text-sm font-medium ${o.toneClass || 'text-gray-500'}`}>{o.detail}</p>
          </div>
        ))}
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-2 gap-6 mt-6">
        <div className="flex flex-col gap-4 rounded-xl p-6 bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700">
          <h3 className="text-lg font-bold text-gray-900 dark:text-white">Personalized Tips &amp; Advice</h3>
          <div className="space-y-4">
            {tips.map((t, i) => (
              <TipItem key={i} icon={t.icon} title={t.title} toneClass={t.tone}>
                {t.text}
              </TipItem>
            ))}
          </div>
        </div>

        <div className="flex flex-col gap-4 rounded-xl p-6 bg-white dark:bg-[#0A2A4E] border border-gray-200 dark:border-gray-700">
          <h3 className="text-lg font-bold text-gray-900 dark:text-white">How You Compare</h3>
          <ComparisonList items={comparisonItems} />
        </div>
      </div>
    </div>
  )
}
