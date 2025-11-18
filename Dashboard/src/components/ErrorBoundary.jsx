import React from 'react'

export default class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props)
    this.state = { hasError: false, error: null, info: null }
  }

  static getDerivedStateFromError(error) {
    return { hasError: true, error }
  }

  componentDidCatch(error, info) {
    this.setState({ error, info })
    // Optionally: send error to remote logging here
    // console.error('ErrorBoundary caught', error, info)
  }

  render() {
    if (this.state.hasError) {
      const message = this.state.error && this.state.error.message ? this.state.error.message : 'Unknown error'
      const stack = this.state.error && this.state.error.stack ? this.state.error.stack : ''
      return (
        <div className="min-h-screen flex items-start justify-center p-8">
          <div className="max-w-3xl w-full bg-white dark:bg-[#021427] rounded-lg shadow-lg p-6 border border-red-200">
            <h2 className="text-xl font-bold text-alert-red mb-2">An error occurred</h2>
            <p className="text-sm text-gray-700 dark:text-gray-300 mb-4">The app encountered a runtime error. The details are shown below; share them with me and I'll fix it.</p>
            <div className="bg-gray-50 dark:bg-[#001827] p-4 rounded text-xs overflow-auto border border-gray-200 dark:border-gray-700">
              <pre className="whitespace-pre-wrap break-words text-[12px]">{message + (stack ? '\n\n' + stack : '')}</pre>
            </div>
            <div className="mt-4 flex gap-2">
              <button onClick={() => location.reload()} className="px-3 py-1 bg-primary text-white rounded">Reload</button>
            </div>
          </div>
        </div>
      )
    }

    return this.props.children
  }
}
