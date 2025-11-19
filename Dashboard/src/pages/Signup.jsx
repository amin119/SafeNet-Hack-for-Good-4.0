import React, { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import Card from '../components/Card'

export default function Signup(){
  const [fullName, setFullName] = useState('')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [carMark, setCarMark] = useState('')
  const [carModel, setCarModel] = useState('')
  const [licensePlate, setLicensePlate] = useState('')
  const [shareLocation, setShareLocation] = useState(false)
  const [shareCrash, setShareCrash] = useState(false)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)

  const auth = useAuth()
  const navigate = useNavigate()

  async function onSubmit(e){
    e.preventDefault()
    setLoading(true)
    setError(null)
    try{
      await auth.signup({
        email,
        password,
        full_name: fullName,
        car_mark: carMark,
        car_model: carModel,
        license_plate: licensePlate,
        share_anonymous_location: shareLocation,
        share_anonymous_crash: shareCrash,
      })

      // try to log in immediately
      await auth.login({ email, password })
      navigate('/dashboard', { replace: true })
    }catch(err){
      setError(err.message || 'Signup failed')
    }finally{
      setLoading(false)
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center p-6">
      <Card className="w-full max-w-lg">
        <h2 className="text-xl font-bold mb-2">Create an account</h2>
        <p className="text-sm text-gray-500 mb-4">Sign up as an admin (first user becomes admin) or a regular user.</p>
        <form onSubmit={onSubmit} className="space-y-4">
          <div>
            <label className="text-sm font-medium">Full name</label>
            <input value={fullName} onChange={(e)=>setFullName(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="text" required />
          </div>
          <div>
            <label className="text-sm font-medium">Email address</label>
            <input value={email} onChange={(e)=>setEmail(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="email" required />
          </div>
          <div>
            <label className="text-sm font-medium">Password</label>
            <input value={password} onChange={(e)=>setPassword(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="password" required />
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div>
              <label className="text-sm font-medium">Car mark</label>
              <input value={carMark} onChange={(e)=>setCarMark(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="text" />
            </div>
            <div>
              <label className="text-sm font-medium">Car model</label>
              <input value={carModel} onChange={(e)=>setCarModel(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="text" />
            </div>
            <div>
              <label className="text-sm font-medium">License plate</label>
              <input value={licensePlate} onChange={(e)=>setLicensePlate(e.target.value)} className="form-input mt-1 w-full rounded-lg" type="text" />
            </div>
          </div>

          <div className="flex items-center gap-4">
            <label className="flex items-center gap-2">
              <input type="checkbox" checked={shareLocation} onChange={(e)=>setShareLocation(e.target.checked)} />
              <span className="text-sm">Share anonymous location data</span>
            </label>
            <label className="flex items-center gap-2">
              <input type="checkbox" checked={shareCrash} onChange={(e)=>setShareCrash(e.target.checked)} />
              <span className="text-sm">Share anonymous crash data</span>
            </label>
          </div>

          {error && <div className="text-sm text-alert-red">{error}</div>}

          <div className="flex items-center justify-between">
            <button type="submit" disabled={loading} className="px-4 py-2 bg-primary text-white rounded-lg">{loading ? 'Creating...' : 'Create account'}</button>
            <button type="button" onClick={()=>navigate('/login')} className="text-sm text-primary">Already have an account?</button>
          </div>
        </form>
      </Card>
    </div>
  )
}
