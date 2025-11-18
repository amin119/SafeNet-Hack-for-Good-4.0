import React from 'react'

function AlertRow({ icon, title, subtitle }) {
  return (
    <div className="flex items-start gap-4">
      <div className="flex items-center justify-center size-8 rounded-full bg-alert-red/20 text-alert-red mt-1"><span className="material-symbols-outlined text-base">{icon}</span></div>
      <div>
        <p className="font-medium">{title}</p>
        <p className="text-sm text-gray-500 dark:text-gray-400">{subtitle}</p>
      </div>
    </div>
  )
}

export default function AlertLog({ items = [] }) {
  return (
    <div className="space-y-4">
      {items.map((it, idx) => (
        <AlertRow key={idx} {...it} />
      ))}
    </div>
  )
}
