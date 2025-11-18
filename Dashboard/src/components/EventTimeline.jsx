import React from 'react'

function TimelineItem({ icon, title, subtitle, timeLabel, tone }) {
  const toneClass = tone === 'warn' ? 'text-warning-amber' : tone === 'alert' ? 'text-alert-red' : 'text-info-teal'
  const bgClass = tone === 'warn' ? 'bg-warning-amber/20' : tone === 'alert' ? 'bg-alert-red/20' : 'bg-info-teal/20'

  return (
    <div className="flex items-start gap-4 relative">
      <div className={`flex items-center justify-center size-8 rounded-full ${bgClass} ${toneClass} z-10 ring-4 ring-white dark:ring-[#0A2A4E]`}>
        <span className="material-symbols-outlined text-base">{icon}</span>
      </div>
      <div>
        <p className={`font-medium ${toneClass}`}>{title}</p>
        <p className="text-sm text-gray-500 dark:text-gray-400">{subtitle}</p>
      </div>
      {timeLabel && <p className="text-xs text-gray-400 dark:text-gray-500 ml-auto shrink-0">{timeLabel}</p>}
    </div>
  )
}

export default function EventTimeline({ items = [] }) {
  return (
    <div className="p-0">
      <h3 className="text-lg font-bold text-gray-900 dark:text-white p-6">Events Timeline (Pre-Incident)</h3>
      <div className="border-t border-gray-200 dark:border-gray-700 p-6 space-y-6 relative">
        <div className="absolute left-9 top-0 bottom-0 w-0.5 bg-gray-200 dark:bg-gray-700"></div>
        {items.map((it, idx) => (
          <TimelineItem key={idx} {...it} />
        ))}
      </div>
    </div>
  )
}
