import queue
import threading
import time
import winsound
import cv2
import numpy as np
from ultralytics import YOLO
import mediapipe as mp
import sys
import json
from datetime import datetime
from PyQt5.QtWidgets import QApplication, QLabel, QMainWindow, QHBoxLayout, QWidget
from PyQt5.QtGui import QImage, QPixmap
from PyQt5.QtCore import Qt

class DrowsinessDetector(QMainWindow):
    def __init__(self):
        super().__init__()

        self.yawn_state = ''
        self.left_eye_state =''
        self.right_eye_state= ''
        self.alert_text = ''

        self.blinks = 0
        self.microsleeps = 0
        self.yawns = 0
        self.yawn_duration = 0 

        self.left_eye_still_closed = False  
        self.right_eye_still_closed = False 
        self.yawn_in_progress = False  
        
        # NEW: Drowsiness scoring and warning variables
        self.drowsiness_score = 0
        self.session_start_time = time.time()
        self.last_yawn_time = 0
        self.last_blink_time = 0
        self.yawn_timestamps = []
        self.blink_timestamps = []
        
        # Warning thresholds
        self.thresholds = {
            'prolonged_yawn': 7.0,      # seconds
            'prolonged_microsleep': 4.0, # seconds
            'yawns_per_minute': 3,       # yawns per minute
            'blinks_per_minute_low': 8,  # too few blinks (staring)
            'blinks_per_minute_high': 25 # too many blinks (fatigue)
        }

        self.face_mesh = mp.solutions.face_mesh.FaceMesh(min_detection_confidence=0.5, min_tracking_confidence=0.5)
        self.points_ids = [187, 411, 152, 68, 174, 399, 298]

        self.setWindowTitle("Somnolence Detection")
        self.setGeometry(100, 100, 800, 600)
        self.setStyleSheet("background-color: white;")

        self.central_widget = QWidget(self)
        self.setCentralWidget(self.central_widget)

        self.layout = QHBoxLayout(self.central_widget)

        self.video_label = QLabel(self)
        self.video_label.setStyleSheet("border: 2px solid black;")
        self.video_label.setFixedSize(640, 480)
        self.layout.addWidget(self.video_label)

        self.info_label = QLabel()
        self.info_label.setStyleSheet("background-color: white; border: 1px solid black; padding: 10px;")
        self.layout.addWidget(self.info_label)

        self.update_info()
        
        self.detectyawn = YOLO("./detectyawn/train/weights/best.pt")
        self.detecteye = YOLO("./detecteye/train/weights/best.pt")
        
        self.cap = cv2.VideoCapture(1)
        time.sleep(1.000)

        self.frame_queue = queue.Queue(maxsize=2)
        self.stop_event = threading.Event()

        self.capture_thread = threading.Thread(target=self.capture_frames)
        self.process_thread = threading.Thread(target=self.process_frames)

        self.capture_thread.start()
        self.process_thread.start()

    # NEW: Warning creation method
    def create_warning(self, warning_type, severity, details):
        warning = {
            'timestamp': datetime.now().isoformat(),
            'type': warning_type,
            'severity': severity,
            'details': details,
            'metrics': {
                'drowsiness_score': self.drowsiness_score,
                'microsleep_duration': round(self.microsleeps, 2),
                'yawn_duration': round(self.yawn_duration, 2),
                'total_yawns': self.yawns,
                'total_blinks': self.blinks
            }
        }
        
        # Write to file
        with open('warnings.log', 'a') as f:
            f.write(json.dumps(warning) + '\n')
        
        return warning

    # NEW: Helper method for recent events
    def get_recent_events(self, timestamps, time_window):
        current_time = time.time()
        return len([ts for ts in timestamps if current_time - ts <= time_window])

    # NEW: Drowsiness score calculation
    def calculate_drowsiness_score(self):
        score = 0
        
        # Microsleep contribution (0-40 points)
        if self.microsleeps > 0:
            score += min(40, (self.microsleeps / self.thresholds['prolonged_microsleep']) * 40)
        
        # Yawn duration contribution (0-25 points)  
        if self.yawn_duration > 0:
            score += min(25, (self.yawn_duration / self.thresholds['prolonged_yawn']) * 25)
        
        # Yawn frequency contribution (0-20 points)
        recent_yawns = self.get_recent_events(self.yawn_timestamps, 60)  # Last 60 seconds
        if recent_yawns >= self.thresholds['yawns_per_minute']:
            score += min(20, (recent_yawns / self.thresholds['yawns_per_minute']) * 20)
        
        # Blink pattern contribution (0-15 points)
        recent_blinks = self.get_recent_events(self.blink_timestamps, 60)
        if recent_blinks < self.thresholds['blinks_per_minute_low']:  # Staring
            score += 10
        elif recent_blinks > self.thresholds['blinks_per_minute_high']:  # Frequent blinking
            score += 5
        
        self.drowsiness_score = min(100, score)
        return self.drowsiness_score

    # NEW: Warning checking method
    def check_warnings(self):
        # Prolonged microsleep warning
        if self.microsleeps >= self.thresholds['prolonged_microsleep']:
            self.create_warning(
                'PROLONGED_MICROSLEEP', 
                'HIGH',
                f'Eyes closed for {round(self.microsleeps, 1)} seconds'
            )
            self.play_sound_in_thread()
        
        # Prolonged yawn warning  
        if self.yawn_duration >= self.thresholds['prolonged_yawn']:
            self.create_warning(
                'PROLONGED_YAWN',
                'MEDIUM', 
                f'Yawn lasting {round(self.yawn_duration, 1)} seconds'
            )
            self.play_sound_in_thread()
        
        # Frequent yawning warning
        recent_yawns = self.get_recent_events(self.yawn_timestamps, 60)
        if recent_yawns >= self.thresholds['yawns_per_minute']:
            self.create_warning(
                'FREQUENT_YAWNING',
                'MEDIUM',
                f'{recent_yawns} yawns in the last minute'
            )
        
        # Abnormal blink pattern warning
        recent_blinks = self.get_recent_events(self.blink_timestamps, 60)
        if recent_blinks < self.thresholds['blinks_per_minute_low']:
            self.create_warning(
                'LOW_BLINK_RATE',
                'LOW',
                f'Only {recent_blinks} blinks in the last minute (possible staring)'
            )
        elif recent_blinks > self.thresholds['blinks_per_minute_high']:
            self.create_warning(
                'HIGH_BLINK_RATE', 
                'LOW',
                f'{recent_blinks} blinks in the last minute (possible fatigue)'
            )
        
        # High drowsiness score warning
        if self.drowsiness_score > 70:
            self.create_warning(
                'HIGH_DROWSINESS_SCORE',
                'HIGH',
                f'Overall drowsiness score: {int(self.drowsiness_score)}'
            )
        
    def update_info(self):
        if round(self.yawn_duration, 2) > 7.0:
            # self.play_sound_in_thread()
            self.alert_text = "<p style='color: orange; font-weight: bold;'>⚠️ Alert: Prolonged Yawn Detected!</p>"

        if round(self.microsleeps, 2) > 4.0:
            # self.play_sound_in_thread()
            self.alert_text = "<p style='color: red; font-weight: bold;'>⚠️ Alert: Prolonged Microsleep Detected!</p>"


        info_text = (
            f"<div style='font-family: Arial, sans-serif; color: #333;'>"
            f"<h2 style='text-align: center; color: #4CAF50;'>Drowsiness Detector</h2>"
            f"<hr style='border: 1px solid #4CAF50;'>"
            f"{self.alert_text}"  # Display alert if it exists
            f"<p><b>👁️ Blinks:</b> {self.blinks}</p>"
            f"<p><b>💤 Microsleeps:</b> {round(self.microsleeps,2)} seconds</p>"
            f"<p><b>😮 Yawns:</b> {self.yawns}</p>"
            f"<p><b>⏳ Yawn Duration:</b> {round(self.yawn_duration,2)} seconds</p>"
            f"<p><b>😪 Drowsiness Score:</b> {int(self.drowsiness_score)}/100</p>"  # NEW: Added drowsiness score
            f"<hr style='border: 1px solid #4CAF50;'>"
            f"</div>"
        )
        self.info_label.setText(info_text)


    def predict_eye(self, eye_frame, eye_state):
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
            return self.yawn_state

        confidences = boxes.conf.cpu().numpy()  
        class_ids = boxes.cls.cpu().numpy()  
        max_confidence_index = np.argmax(confidences)
        class_id = int(class_ids[max_confidence_index])

        if class_id == 0:
            self.yawn_state = "Yawn"
        elif class_id == 1 and confidences[max_confidence_index] > 0.50 :
            self.yawn_state = "No Yawn"
                            

    def capture_frames(self):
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

                            if self.left_eye_state == "Close Eye" and self.right_eye_state == "Close Eye":
                                if not self.left_eye_still_closed and not self.right_eye_still_closed:
                                    self.left_eye_still_closed, self.right_eye_still_closed = True , True
                                    self.blinks += 1 
                                    self.blink_timestamps.append(time.time())  # NEW: Track blink timestamp
                                self.microsleeps += 45 / 1000
                            else:
                                if self.left_eye_still_closed and self.right_eye_still_closed :
                                    self.left_eye_still_closed, self.right_eye_still_closed = False , False
                                self.microsleeps = 0

                            if self.yawn_state == "Yawn":
                                if not self.yawn_in_progress:
                                    self.yawn_in_progress = True
                                    self.yawns += 1  
                                    self.yawn_timestamps.append(time.time())  # NEW: Track yawn timestamp
                                self.yawn_duration += 45 / 1000
                            else:
                                if self.yawn_in_progress:
                                    self.yawn_in_progress = False
                                    self.yawn_duration = 0

                            # NEW: Calculate drowsiness score and check warnings
                            self.calculate_drowsiness_score()
                            self.check_warnings()

                            self.update_info()
                            self.display_frame(frame)

            except queue.Empty:
                continue

            if cv2.waitKey(1) & 0xFF == ord('q'):
                self.stop_event.set()

    def display_frame(self, frame):
        rgb_image = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        h, w, ch = rgb_image.shape
        bytes_per_line = ch * w
        convert_to_Qt_format = QImage(rgb_image.data, w, h, bytes_per_line, QImage.Format_RGB888)
        p = convert_to_Qt_format.scaled(640, 480, Qt.KeepAspectRatio)
        self.video_label.setPixmap(QPixmap.fromImage(p))

    def play_alert_sound(self):
            frequency = 1000 
            duration = 500  
            winsound.Beep(frequency, duration)

    def play_sound_in_thread(self):
        sound_thread = threading.Thread(target=self.play_alert_sound)
        sound_thread.start()
        
    def show_alert_on_frame(self, frame, text="Alerta!"):
        font = cv2.FONT_HERSHEY_SIMPLEX
        position = (50, 50)
        font_scale = 1
        font_color = (0, 0, 255) 
        line_type = 2

        cv2.putText(frame, text, position, font, font_scale, font_color, line_type)


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = DrowsinessDetector()
    window.show()
    sys.exit(app.exec_())