import React from 'react'

export default function TipItem({ icon, title, children, toneClass = 'bg-primary/20 text-primary' }) {
  return (
    <div className="flex items-start gap-4">
      <div className={`flex items-center justify-center size-8 rounded-full ${toneClass} mt-1`}>
        <span className="material-symbols-outlined text-base">{icon}</span>
      </div>
      <div>
        <p className="font-medium">{title}</p>
        {children && <p className="text-sm text-gray-500 dark:text-gray-400">{children}</p>}
      </div>
    </div>
  )
}
