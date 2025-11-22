import queue
import threading
import time
import sys
import os
from datetime import datetime
import cv2
import numpy as np
import requests # <--- ADDED for API calls
from ultralytics import YOLO
import mediapipe as mp

# Note: winsound is Windows-specific and remains commented out for broader compatibility
# import winsound 

# PyQt5 imports for GUI
from PyQt5.QtWidgets import QApplication, QLabel, QMainWindow, QHBoxLayout, QWidget
from PyQt5.QtGui import QImage, QPixmap
from PyQt5.QtCore import Qt

class DrowsinessDetector(QMainWindow):
    def __init__(self):
        super().__init__()

        # --- API Configuration ---
        self.API_URL = "http://localhost:8000/api/v1/events"
        self.DEVICE_ID = os.getenv("DEVICE_ID", "device_001")
        self.LATITUDE = float(os.getenv("LATITUDE", 37.7749))
        self.LONGITUDE = float(os.getenv("LONGITUDE", -122.4194))
        self.ALERT_INTERVAL = 15 # Seconds cooldown between API alerts
        self.last_api_alert_time = 0

        # --- Alert Thresholds ---
        self.YAWN_DURATION_THRESHOLD = 5.0  # New: 5.0 seconds
        self.EYE_CLOSED_DURATION_THRESHOLD = 3.0  # New: 3.0 seconds
        self.YAWN_RATE_THRESHOLD = 4      # New: 4 yawns per minute
        self.BLINK_RATE_THRESHOLD = 5      # New: 5 blinks per minute
        self.RATE_WINDOW_SECONDS = 60

        # --- State Variables ---
        self.yawn_state = ''
        self.left_eye_state =''
        self.right_eye_state= ''
        self.alert_text = ''
        self.current_alert_reason = "" # Stores the reason for the most recent alert

        # Rate Tracking (New: Store timestamps for rate calculation)
        self.blink_timestamps = []
        self.yawn_timestamps = []

        # Duration/Count variables
        self.blinks = 0
        self.microsleeps = 0
        self.yawns = 0
        self.yawn_duration = 0 
        
        self.left_eye_still_closed = False  
        self.right_eye_still_closed = False 
        self.yawn_in_progress = False
        
        # Yawn duration filtering
        self.mouth_open_start_time = None
        self.mouth_open_duration_threshold = 2.0  # 2 seconds - adjusted for detect.py
        
        # --- MediaPipe and YOLO Models (Paths should be correct) ---
        self.face_mesh = mp.solutions.face_mesh.FaceMesh(min_detection_confidence=0.5, min_tracking_confidence=0.5)
        self.points_ids = [187, 411, 152, 68, 174, 399, 298]

        # --- GUI Setup ---
        self.setWindowTitle("Somnolence Detection")
        self.setGeometry(100, 100, 800, 600)
        self.setStyleSheet("background-color: #f0f0f0;")

        self.central_widget = QWidget(self)
        self.setCentralWidget(self.central_widget)

        self.layout = QHBoxLayout(self.central_widget)

        self.video_label = QLabel(self)
        self.video_label.setStyleSheet("border: 2px solid #333; background-color: black;")
        self.video_label.setFixedSize(640, 480)
        self.layout.addWidget(self.video_label)

        self.info_label = QLabel()
        self.info_label.setStyleSheet("background-color: white; border: 1px solid #4CAF50; padding: 15px; min-width: 250px; border-radius: 8px;")
        self.info_label.setAlignment(Qt.AlignTop)
        self.layout.addWidget(self.info_label)

        self.update_info()
        
        # --- Model Loading ---
        # Note: These paths must be valid for the application to run.
        self.detectyawn = YOLO("./detectyawn/train/weights/best.pt")
        self.detecteye = YOLO("./detecteye/train/weights/best.pt")
        
        # --- Video Capture and Threading ---
        self.cap = cv2.VideoCapture(1) # Using camera index 1 as in original code
        time.sleep(1.000)

        self.frame_queue = queue.Queue(maxsize=2)
        self.stop_event = threading.Event()

        self.capture_thread = threading.Thread(target=self.capture_frames)
        self.process_thread = threading.Thread(target=self.process_frames)

        self.capture_thread.start()
        self.process_thread.start()
        
    def filter_timestamps(self, timestamps):
        """Filters timestamps to only include events in the last 60 seconds."""
        cutoff = time.time() - self.RATE_WINDOW_SECONDS
        # Filter and keep only timestamps newer than the cutoff
        return [t for t in timestamps if t >= cutoff]

    def update_info(self):
        # Reset alert text at the start of the cycle
        self.alert_text = ""
        self.current_alert_reason = ""
        
        current_time = time.time()
        should_send_api_alert = False

        # --- Rate Calculation ---
        self.blink_timestamps = self.filter_timestamps(self.blink_timestamps)
        self.yawn_timestamps = self.filter_timestamps(self.yawn_timestamps)
        
        blinks_per_minute = len(self.blink_timestamps)
        yawns_per_minute = len(self.yawn_timestamps)


        # --- 1. Check Duration Warnings (Microsleep) ---
        if self.microsleeps > self.EYE_CLOSED_DURATION_THRESHOLD:
            self.alert_text = "<p style='color: red; font-weight: bold;'>🚨 ALERT: PROLONGED MICROSLEEP DETECTED!</p>"
            self.current_alert_reason = f"Microsleep exceeded {self.EYE_CLOSED_DURATION_THRESHOLD}s"
            should_send_api_alert = True
        
        # --- 2. Check Duration Warnings (Yawn) ---
        elif self.yawn_duration > self.YAWN_DURATION_THRESHOLD:
            self.alert_text = "<p style='color: orange; font-weight: bold;'>⚠️ WARNING: PROLONGED YAWN DETECTED!</p>"
            self.current_alert_reason = f"Yawn duration exceeded {self.YAWN_DURATION_THRESHOLD}s"
            should_send_api_alert = True
        
        # --- 3. Check Rate Warnings (Yawns/Min) ---
        elif yawns_per_minute >= self.YAWN_RATE_THRESHOLD:
            self.alert_text = "<p style='color: red; font-weight: bold;'>🚨 ALERT: HIGH YAWN RATE DETECTED!</p>"
            self.current_alert_reason = f"Yawn rate exceeded {self.YAWN_RATE_THRESHOLD}/min"
            should_send_api_alert = True

        # --- 4. Check Rate Warnings (Blinks/Min) ---
        elif blinks_per_minute >= self.BLINK_RATE_THRESHOLD:
            self.alert_text = "<p style='color: orange; font-weight: bold;'>⚠️ WARNING: HIGH BLINK RATE DETECTED!</p>"
            self.current_alert_reason = f"Blink rate exceeded {self.BLINK_RATE_THRESHOLD}/min"
            should_send_api_alert = True
        
        # --- API ALERT LOGIC ---
        if should_send_api_alert and (current_time - self.last_api_alert_time) > self.ALERT_INTERVAL:
            self.send_alert_to_api_in_thread()
            self.last_api_alert_time = current_time # Reset alert timer
        # -----------------------

        # Define the safe status string separately to avoid backslash error in f-string expression
        safe_status_html = "<p style='color: green; font-weight: bold;'>Status: Driving Safely</p>"

        info_text = (
            f"<div style='font-family: Arial, sans-serif; color: #333;'>"
            f"<h2 style='text-align: center; color: #1e90ff;'>Drowsiness Monitor</h2>"
            f"<hr style='border: 1px solid #1e90ff; margin-bottom: 15px;'>"
            
            f"{self.alert_text if self.alert_text else safe_status_html}" # FIXED LINE: Now uses the safe variable
            f"<p style='margin-top: 10px; font-size: 14px;'>Last Alert Reason: {self.current_alert_reason if self.current_alert_reason else 'None'}</p>"

            f"<h3 style='color: #333; margin-top: 20px;'>Duration/Count</h3>"
            f"<p><b>👁️ Total Blinks:</b> {self.blinks}</p>"
            f"<p><b>💤 Eye Closure:</b> {round(self.microsleeps, 2)} / {self.EYE_CLOSED_DURATION_THRESHOLD}s</p>"
            f"<p><b>😮 Total Yawns:</b> {self.yawns}</p>"
            f"<p><b>⏳ Yawn Duration:</b> {round(self.yawn_duration, 2)} / {self.YAWN_DURATION_THRESHOLD}s</p>"

            f"<h3 style='color: #333; margin-top: 20px;'>Rate per Minute (60s)</h3>"
            f"<p><b>👁️ Blink Rate:</b> {blinks_per_minute} / {self.BLINK_RATE_THRESHOLD}</p>"
            f"<p><b>😮 Yawn Rate:</b> {yawns_per_minute} / {self.YAWN_RATE_THRESHOLD}</p>"
            
            f"<hr style='border: 1px solid #1e90ff; margin-top: 15px;'>"
            f"</div>"
        )
        self.info_label.setText(info_text)

    # def play_alert_sound(self):
    #     frequency = 1000 
    #     duration = 500  
    #     winsound.Beep(frequency, duration)

    # def play_sound_in_thread(self):
    #     sound_thread = threading.Thread(target=self.play_alert_sound)
    #     sound_thread.start()

    def send_alert_to_api(self):
        """Constructs and sends the POST request to the FastAPI server."""
        payload = {
            "category": "driver",
            "sub_category": "drowsiness",
            "device_id": self.DEVICE_ID,
            "latitude": self.LATITUDE,
            "longitude": self.LONGITUDE,
            "timestamp": datetime.utcnow().isoformat().replace('+00:00', 'Z')
        }
        
        try:
            print(f"Sending API alert for reason: {self.current_alert_reason}...")
            response = requests.post(self.API_URL, json=payload, timeout=5)
            response.raise_for_status() # Raises an HTTPError for bad responses (4xx or 5xx)
            print(f"API Alert Sent Successfully. Status: {response.status_code}")
        except requests.exceptions.ConnectionError:
            print(f"❌ API Connection Error: Could not reach {self.API_URL}. Is the FastAPI server running?")
        except requests.exceptions.Timeout:
            print("❌ API Timeout Error: Request took too long.")
        except requests.exceptions.RequestException as e:
            print(f"❌ API Request Error: {e}")

    def send_alert_to_api_in_thread(self):
        """Starts a new thread to send the API request without blocking the GUI/video loop."""
        api_thread = threading.Thread(target=self.send_alert_to_api)
        api_thread.daemon = True # Allow program to exit even if thread is running
        api_thread.start()
        
    def predict_eye(self, eye_frame, eye_state):
        # ... (predict_eye method remains the same) ...
        results_eye = self.detecteye.predict(eye_frame)
        boxes = results_eye[0].boxes
        if len(boxes) == 0:
            return eye_state

        confidences = boxes.conf.cpu().numpy()  
        class_ids = boxes.cls.cpu().numpy()  
        max_confidence_index = np.argmax(confidences)
        class_id = int(class_ids[max_confidence_index])

        if class_id == 1 :
            eye_state = "Close Eye"
        elif class_id == 0 and confidences[max_confidence_index] > 0.30:
            eye_state = "Open Eye"
                            
        return eye_state

    def predict_yawn(self, yawn_frame):
        results_yawn = self.detectyawn.predict(yawn_frame)
        boxes = results_yawn[0].boxes

        if len(boxes) == 0:
            # No mouth open detected - reset timer and state
            self.mouth_open_start_time = None
            self.yawn_state = "No Yawn"
            return self.yawn_state

        confidences = boxes.conf.cpu().numpy()  
        class_ids = boxes.cls.cpu().numpy()  
        max_confidence_index = np.argmax(confidences)
        class_id = int(class_ids[max_confidence_index])

        # class_id == 0 means mouth open detected by YOLO
        if class_id == 0:
            # Start tracking duration when mouth first opens
            if self.mouth_open_start_time is None:
                self.mouth_open_start_time = time.time()
            
            # Check if mouth has been open long enough to be a yawn (not just talking)
            mouth_open_duration = time.time() - self.mouth_open_start_time
            
            if mouth_open_duration >= self.mouth_open_duration_threshold:
                self.yawn_state = "Yawn"  # Valid yawn detected
            # else: still too short, don't classify as yawn yet (could be talking)
        
        elif class_id == 1 and confidences[max_confidence_index] > 0.50:
            # Mouth closed - reset timer
            self.mouth_open_start_time = None
            self.yawn_state = "No Yawn"
                            

    def capture_frames(self):
        # ... (capture_frames method remains the same) ...
        while not self.stop_event.is_set():
            ret, frame = self.cap.read()
            if ret:
                if self.frame_queue.qsize() < 2:
                    self.frame_queue.put(frame)
            else:
                break

    def process_frames(self):
        while not self.stop_event.is_set():
            try:
                frame = self.frame_queue.get(timeout=1)         
                image_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                results = self.face_mesh.process(image_rgb)

                if results.multi_face_landmarks:
                    for face_landmarks in results.multi_face_landmarks:
                        ih, iw, _ = frame.shape
                        points = []

                        for point_id in self.points_ids:
                            lm = face_landmarks.landmark[point_id]
                            x, y = int(lm.x * iw), int(lm.y * ih)
                            points.append((x, y))

                        if len(points) != 0:
                            x1, y1 = points[0]  
                            x2, _ = points[1]   
                            _, y3 = points[2]   

                            x4, y4 = points[3]  
                            x5, y5 = points[4]  

                            x6, y6 = points[5]  
                            x7, y7 = points[6]  

                            x6, x7 = min(x6, x7), max(x6, x7)
                            y6, y7 = min(y6, y7), max(y6, y7)

                            mouth_roi = frame[y1:y3, x1:x2]
                            right_eye_roi = frame[y4:y5, x4:x5]
                            left_eye_roi = frame[y6:y7, x6:x7]

                            try:
                                self.left_eye_state = self.predict_eye(left_eye_roi, self.left_eye_state)
                                self.right_eye_state = self.predict_eye(right_eye_roi, self.right_eye_state)
                                self.predict_yawn(mouth_roi)

                            except Exception as e:
                                print(f"Error al realizar la predicción: {e}")

                            # --- Blink/Microsleep Logic ---
                            if self.left_eye_state == "Close Eye" and self.right_eye_state == "Close Eye":
                                if not self.left_eye_still_closed and not self.right_eye_still_closed:
                                    self.left_eye_still_closed, self.right_eye_still_closed = True , True
                                    self.blinks += 1 
                                    self.blink_timestamps.append(time.time()) # <<< NEW: Record timestamp
                                self.microsleeps += 45 / 1000
                            else:
                                if self.left_eye_still_closed and self.right_eye_still_closed :
                                    self.left_eye_still_closed, self.right_eye_still_closed = False , False
                                self.microsleeps = 0

                            # --- Yawn Logic ---
                            if self.yawn_state == "Yawn":
                                if not self.yawn_in_progress:
                                    self.yawn_in_progress = True
                                    self.yawns += 1 
                                    self.yawn_timestamps.append(time.time()) # <<< NEW: Record timestamp
                                self.yawn_duration += 45 / 1000
                            else:
                                if self.yawn_in_progress:
                                    self.yawn_in_progress = False
                                self.yawn_duration = 0 # Reset duration immediately after yawn ends

                            self.update_info()
                            self.display_frame(frame)

            except queue.Empty:
                continue

            if cv2.waitKey(1) & 0xFF == ord('q'):
                self.stop_event.set()

    def display_frame(self, frame):
        # ... (display_frame method remains the same) ...
        rgb_image = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        h, w, ch = rgb_image.shape
        bytes_per_line = ch * w
        convert_to_Qt_format = QImage(rgb_image.data, w, h, bytes_per_line, QImage.Format_RGB888)
        p = convert_to_Qt_format.scaled(640, 480, Qt.KeepAspectRatio)
        self.video_label.setPixmap(QPixmap.fromImage(p))

    def show_alert_on_frame(self, frame, text="Alerta!"):
        # ... (show_alert_on_frame method remains the same) ...
        font = cv2.FONT_HERSHEY_SIMPLEX
        position = (50, 50)
        font_scale = 1
        font_color = (0, 0, 255) 
        line_type = 2

        cv2.putText(frame, text, position, font, font_scale, font_color, line_type)


if __name__ == "__main__":
    # Ensure 'requests' is installed: pip install requests
    app = QApplication(sys.argv)
    window = DrowsinessDetector()
    window.show()
    sys.exit(app.exec_())