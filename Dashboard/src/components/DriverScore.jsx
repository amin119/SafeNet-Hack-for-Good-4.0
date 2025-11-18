import React from 'react'
import ReportCard from './ReportCard'

export default function DriverScore({ score = 0, label = '/ 100', status = '' }) {
  return (
    <ReportCard>
      <div className="relative w-32 h-32">
        <svg className="w-full h-full" viewBox="0 0 36 36">
          <path className="stroke-current text-gray-200 dark:text-gray-700" d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831 a 15.9155 15.9155 0 0 1 0 -31.831" fill="none" strokeWidth="3"></path>
          <path className="stroke-current text-alert-red" d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831" fill="none" strokeDasharray="65, 100" strokeWidth="3"></path>
        </svg>
        <div className="absolute inset-0 flex flex-col items-center justify-center">
          <span className="text-3xl font-bold text-gray-900 dark:text-white">{score}</span>
          <span className="text-sm text-gray-500">{label}</span>
        </div>
      </div>
      <p className="font-semibold mt-2 text-lg">Overall Risk Score</p>
      {status && <p className="text-sm text-alert-red font-medium">{status}</p>}
    </ReportCard>
  )
}
