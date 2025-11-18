import React from 'react'

function NotificationRow({ icon, title, subtitle, toneClass = '' }) {
  return (
    <div className="flex items-start gap-4">
      <div className={`flex items-center justify-center size-10 rounded-full ${toneClass} mt-1`}><span className="material-symbols-outlined">{icon}</span></div>
      <div>
        <p className="font-medium">{title}</p>
        <p className="text-sm text-gray-500 dark:text-gray-400">{subtitle}</p>
      </div>
    </div>
  )
}

export default function NotificationsList({ items = [] }) {
  return (
    <div className="space-y-4">
      {items.map((it, idx) => (
        <NotificationRow key={idx} {...it} />
      ))}
    </div>
  )
}
