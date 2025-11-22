from fastapi.testclient import TestClient
from main import app

client = TestClient(app)

def run():
    print('Starting smoke tests...')
    # vehicle create
    r = client.post('/api/v1/vehicles/', json={'make':'Test','model':'X','license_plate':'XYZ123'})
    print('vehicles create', r.status_code, r.json())

    # device pairing
    r2 = client.post('/api/v1/devices/connect_camera', json={'device_identifier':'cam-xxx'})
    print('device pair', r2.status_code, r2.json())

    # start session
    s = client.post('/api/v1/sessions/start', json={'user_id':1, 'device_id':'dev-1'})
    print('start session', s.status_code, s.json())
    sid = s.json().get('session_id')

    # v2x broadcast
    v = client.post('/api/v1/v2x/threat_broadcast', json={'user_id':1, 'device_id':'dev-1', 'type':'accident', 'payload':{'severity':'high'}})
    print('v2x broadcast', v.status_code, v.json())

    # notifications
    n = client.get('/api/v1/notifications/history', params={'user_id':1})
    print('notifications', n.status_code, n.json())

    # stop session
    st = client.post('/api/v1/sessions/stop', json={'session_id': sid, 'distance_meters':12.3})
    print('stop session', st.status_code, st.json())

if __name__ == '__main__':
    run()
