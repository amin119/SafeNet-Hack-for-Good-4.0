# emotion_detection.py (With Logging - CORRECTED)
import cv2
from deepface import DeepFace
import numpy as np
import json
from datetime import datetime
import time

class EmotionDetector:
    def __init__(self):
        self.face_cascade_name = cv2.data.haarcascades + 'haarcascade_frontalface_alt.xml'
        self.face_cascade = cv2.CascadeClassifier() 
        if not self.face_cascade.load(cv2.samples.findFile(self.face_cascade_name)):
            print("Error loading xml file")
        
        # Emotion tracking variables
        self.emotion_history = []
        self.session_start_time = time.time()
        self.last_emotion_log_time = 0
        self.emotion_counts = {
            'angry': 0, 'disgust': 0, 'fear': 0, 'happy': 0,
            'sad': 0, 'surprise': 0, 'neutral': 0
        }
        
        # Thresholds for emotion alerts
        self.thresholds = {
            'high_stress_alert': 30,  # seconds of continuous negative emotions
            'frequent_anger': 3,      # anger detections per minute
            'prolonged_sadness': 20,  # seconds of continuous sadness
        }
        
        self.current_emotion = 'neutral'
        self.emotion_start_time = time.time()
        self.consecutive_negative_time = 0

    def create_emotion_warning(self, warning_type, severity, details, emotion_data):
        warning = {
            'timestamp': datetime.now().isoformat(),
            'type': warning_type,
            'severity': severity,
            'details': details,
            'emotion_metrics': emotion_data
        }
        
        # Write to file
        with open('emotion_warnings.log', 'a') as f:
            f.write(json.dumps(warning) + '\n')
        
        print(f"😊 EMOTION WARNING: {warning_type} - {details}")
        return warning

    def analyze_emotion_patterns(self):
        current_time = time.time()
        emotion_duration = current_time - self.emotion_start_time
        
        # Check for negative emotion patterns
        negative_emotions = ['angry', 'fear', 'sad', 'disgust']
        
        emotion_data = {
            'current_emotion': self.current_emotion,
            'emotion_duration': round(emotion_duration, 2),
            'emotion_counts': self.emotion_counts.copy(),
            'consecutive_negative_time': round(self.consecutive_negative_time, 2)
        }
        
        # High stress alert (continuous negative emotions)
        if self.current_emotion in negative_emotions:
            self.consecutive_negative_time += (current_time - self.last_emotion_log_time)
            if self.consecutive_negative_time >= self.thresholds['high_stress_alert']:
                self.create_emotion_warning(
                    'HIGH_STRESS_DETECTED',
                    'MEDIUM',
                    f'Continuous negative emotions for {round(self.consecutive_negative_time, 1)} seconds',
                    emotion_data
                )
                self.consecutive_negative_time = 0  # Reset after alert
        else:
            self.consecutive_negative_time = 0
        
        # Frequent anger detection
        recent_anger = sum(1 for em, ts in self.emotion_history[-60:] if em == 'angry')
        if recent_anger >= self.thresholds['frequent_anger']:
            self.create_emotion_warning(
                'FREQUENT_ANGER_DETECTED',
                'HIGH',
                f'{recent_anger} anger detections in the last minute',
                emotion_data
            )
        
        # Prolonged sadness
        if self.current_emotion == 'sad' and emotion_duration >= self.thresholds['prolonged_sadness']:
            self.create_emotion_warning(
                'PROLONGED_SADNESS',
                'MEDIUM',
                f'Sadness detected for {round(emotion_duration, 1)} seconds',
                emotion_data
            )
        
        # Extreme fear detection
        if self.current_emotion == 'fear' and emotion_duration >= 15:
            self.create_emotion_warning(
                'EXTREME_FEAR_DETECTED',
                'HIGH',
                f'Fear detected for {round(emotion_duration, 1)} seconds',
                emotion_data
            )
        
        self.last_emotion_log_time = current_time

    def run_detection(self):
        video = cv2.VideoCapture(1)
        
        while True:  
            ret, frame = video.read()
            if not ret:
                break

            # 1. HAARCASCADE DETECTION
            gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
            faces = self.face_cascade.detectMultiScale(gray, scaleFactor=1.1, minNeighbors=5)  # FIXED: self.face_cascade

            emotion_detected = False
            
            for x, y, w, h in faces:
                # Draw the rectangle on the original frame
                img = cv2.rectangle(frame, (x, y), (x+w, y+h), (0, 0, 255), 2)
                
                # 2. CROP THE FACE REGION
                face_crop = frame[y:y+h, x:x+w]
                
                try:
                    # 3. ANALYZE THE CROPPED FACE
                    analyze = DeepFace.analyze(face_crop, actions=['emotion'], enforce_detection=False) 
                    
                    emotion = analyze[0]['dominant_emotion']
                    emotion_confidence = analyze[0]['emotion'][emotion]
                    
                    # Only update emotion if confidence is reasonable
                    if emotion_confidence > 40:  # 40% confidence threshold
                        # Track emotion change
                        if emotion != self.current_emotion:
                            self.current_emotion = emotion
                            self.emotion_start_time = time.time()
                        
                        # Update emotion counts
                        self.emotion_counts[emotion] += 1
                        self.emotion_history.append((emotion, time.time()))
                        
                        # Keep only last 2 minutes of history
                        current_time = time.time()
                        self.emotion_history = [(em, ts) for em, ts in self.emotion_history 
                                              if current_time - ts <= 120]
                        
                        # Analyze patterns and create warnings
                        self.analyze_emotion_patterns()
                        
                        emotion_detected = True
                    
                    # Display emotion and confidence
                    display_text = f"{emotion} ({emotion_confidence:.1f}%)"
                    cv2.putText(frame, display_text, (x, y - 10), 
                               cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
                    
                    # Display emotion statistics
                    stats_text = f"Anger: {self.emotion_counts['angry']} | Stress: {self.consecutive_negative_time:.1f}s"
                    cv2.putText(frame, stats_text, (10, 30), 
                               cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 2)

                except IndexError:
                    print("DeepFace could not analyze the cropped region.")
                    
                except Exception as e:
                    print(f"Analysis error: {e}") 

            # If no face detected, reset emotion tracking
            if not emotion_detected and len(faces) == 0:
                self.current_emotion = 'neutral'
                self.consecutive_negative_time = 0

            # Display the output
            cv2.imshow('Emotion Detection', frame)
              
            key = cv2.waitKey(1) & 0xFF
            if key == ord('q'):
                cv2.destroyAllWindows()
                video.release()
                
                # Create session summary log
                session_duration = time.time() - self.session_start_time
                summary = {
                    'session_end': datetime.now().isoformat(),
                    'session_duration_seconds': round(session_duration, 2),
                    'total_emotion_detections': sum(self.emotion_counts.values()),
                    'emotion_distribution': self.emotion_counts,
                    'most_frequent_emotion': max(self.emotion_counts, key=self.emotion_counts.get)
                }
                
                with open('emotion_session_summary.log', 'a') as f:
                    f.write(json.dumps(summary) + '\n')
                
                print("Emotion detection session ended. Summary saved.")
                break

if __name__ == "__main__":
    detector = EmotionDetector()
    detector.run_detection()