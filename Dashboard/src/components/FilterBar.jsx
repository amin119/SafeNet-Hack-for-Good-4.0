import React from 'react'

function FilterButton({ children }) {
  return (
    <button className="flex h-8 shrink-0 items-center justify-center gap-x-2 rounded-lg bg-white dark:bg-gray-800 border border-gray-200 dark:border-gray-700 pl-4 pr-2">
      <p className="text-gray-800 dark:text-gray-200 text-sm font-medium leading-normal">{children}</p>
      <span className="material-symbols-outlined text-gray-500">arrow_drop_down</span>
    </button>
  )
}

export default function FilterBar() {
  return (
    <div className="flex gap-3 overflow-x-auto">
      <FilterButton>Last 30 Days</FilterButton>
      <FilterButton>By Region</FilterButton>
      <FilterButton>By Risk Level</FilterButton>
    </div>
  )
}
