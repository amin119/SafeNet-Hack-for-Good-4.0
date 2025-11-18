import React from 'react'
import { useNavigate } from 'react-router-dom'

export default function PageHeader({ title, subtitle, backTo = '/drivers' }) {
  const navigate = useNavigate()

  return (
    <div className="flex items-center gap-4">
      <button onClick={() => navigate(backTo)} aria-label="Back" className="flex items-center justify-center size-10 text-gray-500 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-800/50 rounded-lg">
        <span className="material-symbols-outlined">arrow_back</span>
      </button>
      <div>
        <p className="text-gray-900 dark:text-white text-2xl sm:text-3xl font-bold leading-tight tracking-[-0.03em]">{title}</p>
        {subtitle && <p className="text-gray-500 dark:text-gray-400">{subtitle}</p>}
      </div>
    </div>
  )
}
