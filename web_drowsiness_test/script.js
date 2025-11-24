const videoElement = document.getElementById('video');
const canvasElement = document.getElementById('output_canvas');
const canvasCtx = canvasElement.getContext('2d');

// UI Elements
const safetyStatus = document.getElementById('safety-status');
const leftEyeLabel = document.getElementById('left-eye');
const rightEyeLabel = document.getElementById('right-eye');
const yawnLabel = document.getElementById('yawn-state');
const apiStatus = document.getElementById('api-status');

// Models
let eyeModelSession;
let yawnModelSession;
let isModelsLoaded = false;

// State
let leftEyeState = "Open";
let rightEyeState = "Open";
let yawnState = "No Yawn";
const DEVICE_ID = "web_test_client_001";
const API_URL = "http://localhost:8000/api/v1/telemetry/driver-state";

// Load Models
async function loadModels() {
    try {
        console.log("Loading models...");
        // Paths to ONNX models
        eyeModelSession = await ort.InferenceSession.create('./assets/models/eye.onnx');
        yawnModelSession = await ort.InferenceSession.create('./assets/models/yawn.onnx');

        console.log("Models loaded!");
        isModelsLoaded = true;
        safetyStatus.innerText = "Models Loaded. Starting Camera...";
    } catch (e) {
        console.error("Error loading models:", e);
        safetyStatus.innerText = "Error Loading Models (Check Console)";
    }
}

// MediaPipe Setup
const faceMesh = new FaceMesh({
    locateFile: (file) => {
        return `https://cdn.jsdelivr.net/npm/@mediapipe/face_mesh/${file}`;
    }
});

faceMesh.setOptions({
    maxNumFaces: 1,
    refineLandmarks: true,
    minDetectionConfidence: 0.5,
    minTrackingConfidence: 0.5
});

faceMesh.onResults(onResults);

const camera = new Camera(videoElement, {
    onFrame: async () => {
        await faceMesh.send({ image: videoElement });
    },
    width: 640,
    height: 480
});

function getBoundingBox(landmarks, indices, width, height, padding = 10) {
    let minX = width, minY = height, maxX = 0, maxY = 0;

    indices.forEach(idx => {
        const x = landmarks[idx].x * width;
        const y = landmarks[idx].y * height;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
    });

    return {
        x: Math.max(0, minX - padding),
        y: Math.max(0, minY - padding),
        w: Math.min(width, (maxX - minX) + 2 * padding),
        h: Math.min(height, (maxY - minY) + 2 * padding)
    };
}

// Preprocess for YOLOv8 (ONNX)
// Resize to 640x640, Normalize 0-1, Transpose to CHW (1, 3, 640, 640)
function preprocess(imageData, width, height) {
    const modelWidth = 640;
    const modelHeight = 640;

    // Create a temporary canvas to resize
    const tempCanvas = document.createElement('canvas');
    tempCanvas.width = modelWidth;
    tempCanvas.height = modelHeight;
    const ctx = tempCanvas.getContext('2d');
    ctx.drawImage(imageData, 0, 0, width, height, 0, 0, modelWidth, modelHeight);

    const resizedData = ctx.getImageData(0, 0, modelWidth, modelHeight).data;
    const float32Data = new Float32Array(3 * modelWidth * modelHeight);

    // HWC -> CHW and Normalize
    for (let i = 0; i < modelWidth * modelHeight; i++) {
        float32Data[i] = resizedData[i * 4] / 255.0; // R
        float32Data[modelWidth * modelHeight + i] = resizedData[i * 4 + 1] / 255.0; // G
        float32Data[2 * modelWidth * modelHeight + i] = resizedData[i * 4 + 2] / 255.0; // B
    }

    return new ort.Tensor('float32', float32Data, [1, 3, modelWidth, modelHeight]);
}

async function predictState(session, tensor) {
    if (!session) return null;

    try {
        const feeds = { images: tensor };
        const results = await session.run(feeds);
        const output = results.output0.data; // Float32Array
        // Shape: [1, 6, 8400] (Batch, Classes+4, Anchors)
        // We need to parse this.

        const numClasses = 2; // Open, Closed
        const numAnchors = 8400;
        const stride = 4 + numClasses; // 6

        // Find max confidence
        let maxConf = 0;
        let maxClass = -1;

        for (let i = 0; i < numAnchors; i++) {
            // The output is [Batch, Channel, Anchor] -> [1, 6, 8400]
            // So we access [0, c, i]
            // But the flat array is usually row-major?
            // Wait, ONNX Runtime web returns flat array.
            // If shape is [1, 6, 8400], then stride is 8400? No.
            // It's usually [Batch, Channel, Anchor] for YOLOv8 export.
            // So data[c * 8400 + i]

            // Class 0 score: index 4
            // Class 1 score: index 5

            const score0 = output[4 * numAnchors + i];
            const score1 = output[5 * numAnchors + i];

            if (score0 > maxConf && score0 > 0.5) {
                maxConf = score0;
                maxClass = 0;
            }
            if (score1 > maxConf && score1 > 0.5) {
                maxConf = score1;
                maxClass = 1;
            }
        }

        return maxClass;

    } catch (e) {
        console.error("Inference error:", e);
        return null;
    }
}

async function onResults(results) {
    canvasCtx.save();
    canvasCtx.clearRect(0, 0, canvasElement.width, canvasElement.height);
    canvasCtx.drawImage(results.image, 0, 0, canvasElement.width, canvasElement.height);

    if (results.multiFaceLandmarks && results.multiFaceLandmarks.length > 0 && isModelsLoaded) {
        const landmarks = results.multiFaceLandmarks[0];
        const width = canvasElement.width;
        const height = canvasElement.height;

        // 1. Crop Eyes and Mouth
        const leftEyeIndices = [33, 133, 159, 145];
        const rightEyeIndices = [362, 263, 386, 374];
        const mouthIndices = [13, 14, 78, 308];

        const leftEyeBox = getBoundingBox(landmarks, leftEyeIndices, width, height, 20);
        const rightEyeBox = getBoundingBox(landmarks, rightEyeIndices, width, height, 20);
        const mouthBox = getBoundingBox(landmarks, mouthIndices, width, height, 30);

        // Draw ROIs
        canvasCtx.strokeStyle = '#00FF00';
        canvasCtx.strokeRect(leftEyeBox.x, leftEyeBox.y, leftEyeBox.w, leftEyeBox.h);
        canvasCtx.strokeRect(rightEyeBox.x, rightEyeBox.y, rightEyeBox.w, rightEyeBox.h);
        canvasCtx.strokeStyle = '#FF0000';
        canvasCtx.strokeRect(mouthBox.x, mouthBox.y, mouthBox.w, mouthBox.h);

        // 2. Predict
        // We need to extract the image data from the canvas for each ROI
        // Note: We can just use the video element or the canvas itself

        // Helper to get ImageData from ROI
        const getRoiData = (box) => {
            // Create a temp canvas to extract ROI
            const tCanvas = document.createElement('canvas');
            tCanvas.width = box.w;
            tCanvas.height = box.h;
            const tCtx = tCanvas.getContext('2d');
            tCtx.drawImage(canvasElement, box.x, box.y, box.w, box.h, 0, 0, box.w, box.h);
            return tCanvas; // Return canvas to be drawn into preprocess
        };

        try {
            const leftEyeCanvas = getRoiData(leftEyeBox);
            const rightEyeCanvas = getRoiData(rightEyeBox);
            const mouthCanvas = getRoiData(mouthBox);

            const leftTensor = preprocess(leftEyeCanvas, leftEyeBox.w, leftEyeBox.h);
            const rightTensor = preprocess(rightEyeCanvas, rightEyeBox.w, rightEyeBox.h);
            const mouthTensor = preprocess(mouthCanvas, mouthBox.w, mouthBox.h);

            // Run Inference
            // Class 0: Open, Class 1: Closed (Verify!)
            const leftRes = await predictState(eyeModelSession, leftTensor);
            const rightRes = await predictState(eyeModelSession, rightTensor);

            // Yawn: Class 0: Yawn, Class 1: No Yawn (Verify!)
            const yawnRes = await predictState(yawnModelSession, mouthTensor);

            // Update State
            leftEyeState = leftRes === 1 ? "Closed" : "Open";
            rightEyeState = rightRes === 1 ? "Closed" : "Open";
            yawnState = yawnRes === 0 ? "Yawn" : "No Yawn";

        } catch (e) {
            console.error("Prediction error:", e);
        }

        // 3. Update UI
        leftEyeLabel.innerText = leftEyeState;
        rightEyeLabel.innerText = rightEyeState;
        yawnLabel.innerText = yawnState;

        if (leftEyeState === "Closed" && rightEyeState === "Closed") {
            safetyStatus.innerText = "⚠️ EYES CLOSED";
            safetyStatus.className = "alert";
        } else if (yawnState === "Yawn") {
            safetyStatus.innerText = "⚠️ YAWNING";
            safetyStatus.className = "alert";
        } else {
            safetyStatus.innerText = "Safe";
            safetyStatus.className = "safe";
        }

        // 4. Send Telemetry
        sendTelemetry();
    }

    canvasCtx.restore();
}

let lastSent = 0;
async function sendTelemetry() {
    const now = Date.now();
    if (now - lastSent < 1000) return; // Send every 1s
    lastSent = now;

    const payload = {
        device_id: DEVICE_ID,
        timestamp: now / 1000,
        left_eye_open: leftEyeState === "Open",
        right_eye_open: rightEyeState === "Open",
        is_yawning: yawnState === "Yawn",
        latitude: 0,
        longitude: 0
    };

    try {
        const res = await fetch(API_URL, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload)
        });
        if (res.ok) {
            apiStatus.innerText = "Connected (200 OK)";
            apiStatus.style.color = "green";
        } else {
            apiStatus.innerText = `Error (${res.status})`;
            apiStatus.style.color = "red";
        }
    } catch (e) {
        apiStatus.innerText = "Connection Failed";
        apiStatus.style.color = "red";
    }
}

// Start
loadModels().then(() => {
    camera.start();
});
