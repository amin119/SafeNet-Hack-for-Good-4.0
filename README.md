# SafeNet — AI-Powered Road Safety Network

## Project Overview

SafeNet is an innovative road safety solution that uses artificial intelligence and real-time communication to create a collaborative network where vehicles warn each other about dangerous driving conditions. By combining mobile sensor data, machine learning models, and geolocation technology, SafeNet helps prevent accidents before they happen.

### The Problem We're Solving
- **Road accidents** are one of the leading causes of death worldwide
- **Driver fatigue, distraction, and aggressive driving** contribute to 90% of serious traffic crashes
- **Current systems** only react after accidents occur, not prevent them
- **Isolated vehicles** have no way to warn others about dangerous drivers nearby

### Our Solution
SafeNet creates a **real-time safety network** where:
1. **Mobile devices** continuously monitor driver behavior using built-in sensors
2. **AI models** detect dangerous driving patterns (drowsiness, aggression, distraction)
3. **Geolocation technology** immediately alerts nearby vehicles about potential hazards
4. **Voice notifications** warn drivers: *"Caution: Aggressive driver detected 200m ahead in white sedan"*

## System Architecture

### **Mobile App** (`app_mobile/`)
- **Flutter-based** cross-platform application
- **Captures sensor data**: accelerometer, gyroscope, GPS, camera
- **Real-time monitoring**: detects sudden movements, erratic driving patterns
- **Push notifications**: receives and displays safety alerts from nearby vehicles
- **Voice alerts**: uses text-to-speech to warn drivers without visual distraction

### **Backend Server** (`Back/`)
- **FastAPI-powered** Python backend with machine learning integration
- **Real-time processing**: analyzes sensor data and computes risk scores
- **AI-powered detection**: uses XGBoost models to classify driving behavior
- **Geohash routing**: publishes alerts to location-specific message channels
- **Database management**: stores user profiles, incidents, and safety analytics

### **Admin Dashboard** (`Dashboard/`)
- **React-based** web interface for fleet managers and administrators
- **Real-time monitoring**: tracks active drivers and safety incidents
- **Analytics & reporting**: visualizes safety trends and driver performance
- **Alert management**: allows manual intervention and emergency response

## AI & Machine Learning

### **Driving Behavior Detection**
Our XGBoost-powered model analyzes real-time sensor data to classify driving behavior:

- **Input sensors**: 6-axis motion data (accelerometer + gyroscope)
- **Classifications**: NORMAL, AGGRESSIVE, SLOW driving patterns
- **Accuracy**: Trained on extensive driving behavior datasets
- **Real-time processing**: Sub-second response times for immediate alerts

**Model Details:**
- **Algorithm**: XGBoost Classifier with label encoding
- **Features**: AccX, AccY, AccZ, GyroX, GyroY, GyroZ
- **Output**: Probability scores for each driving state + confidence levels
- **Location**: `Back/Ai_models/Driver/driving_state_detection/models/xgboost_model.joblib`

## 🗺️ How the Real-Time Alert System Works

### **Step 1: Data Collection**
Mobile devices continuously collect:
- Motion sensor data (accelerometer, gyroscope)
- GPS coordinates and speed
- Camera snapshots (for visual context)
- Device orientation and movement patterns

### **Step 2: AI Analysis**
Backend server processes data through:
- **Risk scoring algorithm** (`rules.py`)
- **Machine learning models** for behavior classification
- **Severity assessment** (low, moderate, high risk levels)
- **Incident detection** when risk thresholds are exceeded

### **Step 3: Geolocation Routing**
For dangerous incidents:
- **Geohash calculation** pinpoints exact location areas
- **Topic-based publishing** to message broker channels `/events/:geohash`
- **Radius-based distribution** ensures nearby vehicles receive alerts
- **Multi-geohash broadcasting** prevents edge-case missed alerts

### **Step 4: Real-Time Notifications**
Nearby vehicles receive:
- **Instant push notifications** with incident details
- **Voice alerts** via text-to-speech: *"Alert: Drowsy driver 150m ahead"*
- **Visual indicators** showing vehicle description and distance
- **Route suggestions** to avoid dangerous areas when possible

## 🛠️ Technical Implementation

### **Backend Architecture** (`Back/`)

**Core Components:**
- **`main.py`**: FastAPI application entry point with route registration
- **`models.py`**: Database schema (User, Device, Event, Incident, AdminSettings)  
- **`db.py`**: Database connection and session management (MySQL/SQLite)
- **`rules.py`**: Risk assessment algorithms and severity classification
- **`services.py`**: Business logic for driver management and analytics

**API Endpoints:**
- **`routers/auth.py`**: User authentication and account management
- **`routers/drivers.py`**: Driver profile and device management  
- **`routers/reports.py`**: Safety analytics and incident reporting
- **`routers/dashboard.py`**: Admin interface data endpoints
- **`routers/settings.py`**: System configuration and preferences

**Utility Scripts:**
- **`scripts/seed_admin.py`**: Create admin users for dashboard access
- **`scripts/backfill_user_devices.py`**: Sync existing users with device records
- **`scripts/inspect_devices.py`**: Database debugging and verification tools

### **AI Model Integration**

**Driving State Detection:**
- **Model file**: `xgboost_model.joblib` - serialized XGBoost classifier
- **Python wrapper**: `driving_state_detection.py` - loads model and provides prediction API  
- **Test runner**: `run_sample.py` - programmatic testing without shell complexity
- **Label mapping**: `0 → AGGRESSIVE`, `1 → NORMAL`, `2 → SLOW`

