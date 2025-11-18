import React from 'react'

export default function ToggleRow({ title, description, checked = false, onChange, children }) {
  return (
    <div className="flex items-center justify-between">
      <div>
        <p className="font-medium text-gray-800 dark:text-gray-200">{title}</p>
        {description && <p className="text-sm text-gray-500 dark:text-gray-400">{description}</p>}
      </div>

      {children ? (
        children
      ) : (
        <label className="relative inline-flex items-center cursor-pointer">
          <input checked={checked} onChange={onChange} className="sr-only peer" type="checkbox" />
          <div className="w-11 h-6 bg-gray-200 dark:bg-gray-700 rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-0.5 after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-primary"></div>
        </label>
      )}
    </div>
  )
}
