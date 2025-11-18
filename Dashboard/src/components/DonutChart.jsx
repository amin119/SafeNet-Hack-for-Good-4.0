import React from 'react'

export default function DonutChart({ value = 12, label = 'Events' }) {
  return (
    <div className="relative w-40 h-40 mx-auto">
      <svg className="w-full h-full" viewBox="0 0 36 36" aria-hidden>
        <path d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831 a 15.9155 15.9155 0 0 1 0 -31.831" fill="none" stroke="#D9534F" strokeWidth="3"></path>
        <path d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831" fill="none" stroke="#F0AD4E" strokeDasharray="60, 100" strokeWidth="3"></path>
        <path d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831" fill="none" stroke="#28A7C5" strokeDasharray="25, 100" strokeWidth="3"></path>
      </svg>
      <div className="absolute inset-0 flex flex-col items-center justify-center">
        <span className="text-3xl font-bold text-gray-900 dark:text-white">{value}</span>
        <span className="text-sm text-gray-500">{label}</span>
      </div>
    </div>
  )
}
