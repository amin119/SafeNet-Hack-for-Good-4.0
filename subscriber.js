// --- CONFIGURATION ---
const MQTT_HOST = "e397e60bce8f4bea88570d6e596d34d1.s1.eu.hivemq.cloud";
const MQTT_PORT = 8884;
const MQTT_USER = "hivemq.webclient.1763722536978";
const MQTT_PASS = "u7T9&%so0iD2*UgIAS<y";
const TOPIC_PREFIX = "/events/";
const PRECISION = 6;

// SET THIS TO FALSE to use Real GPS. Set to TRUE to match your Python script manually.
const SIMULATE_MODE = true; 
INCIDENT_LAT =36.829333 
INCIDENT_LON =10.196726 

// --- GLOBALS ---
let client = null;
const clientID = "Web_Sub_" + Math.random().toString(16).substr(2, 8);

// --- 1. STARTUP LOGIC ---
function init() {
    updateStatus("Determining location...", "disconnected");
    
    if (SIMULATE_MODE) {
        console.log("Using SIMULATED location.");
        handleLocation(SIM_LAT, SIM_LON);
    } else {
        if (navigator.geolocation) {
            navigator.geolocation.watchPosition(
                (pos) => handleLocation(pos.coords.latitude, pos.coords.longitude),
                (err) => updateStatus("GPS Error: " + err.message, "disconnected")
            );
        } else {
            updateStatus("Geolocation not supported", "disconnected");
        }
    }
}

// --- 2. CALCULATE GEOHASH & CONNECT ---
function handleLocation(lat, lon) {
    // A. Encode Logic
    const currentHash = ngeohash.encode(lat, lon, PRECISION);
    const mainTopic = TOPIC_PREFIX + currentHash;

    // Display Debug Info
    const debugText = `Lat: ${lat.toFixed(4)}, Lon: ${lon.toFixed(4)} <br> 
                       <strong>🎯 My Geohash: ${currentHash}</strong> <br>
                       Listening to: ${mainTopic}`;
    document.getElementById('location-debug').innerHTML = debugText;

    // B. Connect if not connected
    if (!client) {
        connectMQTT(mainTopic);
    }
}

// --- 3. MQTT CONNECTION ---
function connectMQTT(topicToSubscribe) {
    updateStatus("Connecting to HiveMQ...", "disconnected");
    
    client = new Paho.MQTT.Client(MQTT_HOST, MQTT_PORT, clientID);

    client.onConnectionLost = (responseObj) => {
        updateStatus("Connection Lost: " + responseObj.errorMessage, "disconnected");
    };

    client.onMessageArrived = (message) => {
        displayMessage(message);
    };

    const options = {
        useSSL: true,
        userName: MQTT_USER,
        password: MQTT_PASS,
        onSuccess: () => {
            updateStatus("✅ Connected Securely", "connected");
            
            // Subscribe to the Geohash topic
            client.subscribe(topicToSubscribe);
            console.log("Subscribed to:", topicToSubscribe);
        },
        onFailure: (err) => {
            updateStatus("Connection Failed: " + err.errorMessage, "disconnected");
        }
    };

    client.connect(options);
}

// --- 4. UI HELPERS ---
function updateStatus(msg, className) {
    const statusBox = document.getElementById('status-box');
    const statusText = document.getElementById('connection-status');
    statusBox.className = className;
    statusText.innerHTML = msg;
}

function displayMessage(mqttMessage) {
    const container = document.getElementById('messages-container');
    const topic = mqttMessage.destinationName;
    const payload = mqttMessage.payloadString;

    // Try to format JSON nicely
    let content = payload;
    try {
        const json = JSON.parse(payload);
        content = `<strong>${json.type || 'ALERT'}</strong>: ${json.message}<br>
                   <small>Coords: ${json.latitude}, ${json.longitude}</small>`;
    } catch(e) {}

    const html = `
        <div class="message-card">
            <div class="timestamp">${new Date().toLocaleTimeString()}</div>
            <span class="topic-tag">${topic}</span>
            <div style="margin-top:5px;">${content}</div>
        </div>
    `;

    // Remove "Waiting..." text if it exists
    if(container.innerText.includes("Waiting for events")) container.innerHTML = "";
    
    container.insertAdjacentHTML('afterbegin', html);
}

// Start
window.onload = init;