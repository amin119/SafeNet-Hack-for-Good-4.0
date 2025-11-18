import React from 'react'
import Card from '../components/Card'
import PageHeader from '../components/PageHeader'
import InfoGrid from '../components/InfoGrid'
import EventTimeline from '../components/EventTimeline'
import NotificationsList from '../components/NotificationsList'
import DiagnosticsList from '../components/DiagnosticsList'
import useDocumentTitle from '../hooks/useDocumentTitle'

const incidentSummary = [
  { label: 'Date & Time', value: 'Oct 26, 2023, 3:15 PM' },
  { label: 'Location', value: 'Elm St & 5th Ave' },
  { label: 'Weather', value: 'Light Rain' },
  { label: 'Speed at Impact', value: '35 mph', valueClass: 'text-alert-red flex items-center gap-1.5' },
  { label: 'Posted Speed Limit', value: '25 mph' },
  { label: 'Impact Force', value: '4.2 G (Severe)', valueClass: 'text-alert-red flex items-center gap-1.5' },
]

const timelineItems = [
  { icon: 'route', title: 'Trip Start', subtitle: '3:05 PM - Trip initiated from 123 Main St.', timeLabel: '-10 min' },
  { icon: 'phone_iphone', title: 'Distracted Driving Alert', subtitle: 'Phone use detected for 15 seconds while moving.', timeLabel: '-3 min', tone: 'warn' },
  { icon: 'speed', title: 'Excessive Speeding Alert', subtitle: 'Vehicle speed reached 40 mph in a 25 mph zone.', timeLabel: '-1 min', tone: 'alert' },
  { icon: 'emergency', title: 'Hard Braking Event', subtitle: 'Sudden deceleration of 0.8g detected just before impact.', timeLabel: '-5 sec', tone: 'alert' },
]

const notifications = [
  { icon: 'car_crash', title: 'Automatic Crash Detection', subtitle: '3:15:02 PM - Severe impact detected.', toneClass: 'bg-alert-red/20 text-alert-red' },
  { icon: 'call', title: 'Emergency Services Contacted', subtitle: '3:15:10 PM - Operator dispatched emergency response.', toneClass: 'bg-info-teal/20 text-info-teal' },
  { icon: 'upload_file', title: 'Accident Data Uploaded', subtitle: '3:16:30 PM - Vehicle data successfully sent to servers.', toneClass: 'bg-success-green/20 text-success-green' },
]

const diagnostics = [
  { label: 'Airbags Deployed:', value: 'Yes (Driver, Passenger)', valueClass: 'text-alert-red flex items-center gap-2' },
  { label: 'Engine Status:', value: 'Stalled' },
  { label: 'Tire Pressure:', value: 'All Normal', valueClass: 'text-success-green flex items-center gap-2' },
  { label: 'Seatbelt Status:', value: 'Driver Belted', valueClass: 'text-success-green flex items-center gap-2' },
]

export default function AccidentReport() {
  useDocumentTitle('DriverShield - Accident Report')

  return (
    <div>
      <PageHeader title="Accident Report" subtitle="Driver: John Doe - Report #ACC987654" />

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-6">
        <div className="lg:col-span-2 flex flex-col gap-6">
          <Card title="Incident Summary">
            <InfoGrid items={incidentSummary} />
          </Card>

          <Card>
            <EventTimeline items={timelineItems} />
          </Card>
        </div>

        <div className="flex flex-col gap-6">
          <Card title="Post-Incident Notifications">
            <NotificationsList items={notifications} />
          </Card>

          <Card title="Vehicle Diagnostics">
            <DiagnosticsList items={diagnostics} />
          </Card>
        </div>
      </div>
    </div>
  )
}
