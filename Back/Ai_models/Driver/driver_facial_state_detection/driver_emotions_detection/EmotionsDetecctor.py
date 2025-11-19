# emotion_detection_live.py
import cv2
from deepface import DeepFace
import numpy as np
import time # Import the time module

# --- 1. SET UP THE CAMERA ---
# 0 refers to the primary camera. If you have multiple cameras, you might need 1, 2, etc.
cap = cv2.VideoCapture(1)

# Check if the camera opened successfully
if not cap.isOpened():
    print("❌ Error: Could not open webcam.")
    exit()

print("✅ Camera opened. Press 's' to capture and analyze, or 'q' to quit.")

# --- 2. CAPTURE IMAGE FROM CAMERA ---
while True:
    # Capture frame-by-frame
    ret, frame = cap.read()
    
    if not ret:
        print("❌ Error: Failed to grab frame.")
        break
        
    # Display the resulting frame
    cv2.imshow('Webcam - Press "s" to capture', frame)
    
    # Wait for a key press
    key = cv2.waitKey(1) & 0xFF
    
    # Capture and save the image when 's' is pressed
    if key == ord('s'):
        # Generate a unique filename using the current timestamp
        img_name = f"captured_face_{int(time.time())}.jpg"
        
        # Save the frame to the file
        cv2.imwrite(img_name, frame)
        print(f"🖼️ Image captured and saved as {img_name}")
        
        # Break the loop to proceed to analysis
        break
        
    # Quit when 'q' is pressed
    elif key == ord('q'):
        print("Quitting camera stream.")
        cap.release()
        cv2.destroyAllWindows()
        exit()

# --- 3. RELEASE CAMERA AND CLEAN UP ---
cap.release()
cv2.destroyAllWindows()

# --- 4. ANALYZE THE CAPTURED IMAGE ---
print("\n🔍 Analyzing captured image...")
try:
    analyze = DeepFace.analyze(
        img_path = img_name, # Use the path of the recently saved image
        actions = ['emotion']
    )
    
    # Access the first dictionary (index 0) in the list and get the emotion
    emotion = analyze[0]['dominant_emotion']
    print(f"🥳 **The detected dominant emotion is: {emotion.upper()}**")
    
except IndexError:
    print("⚠️ Could not detect a face in the captured image. Please try again.")
except Exception as e:
    print(f"❌ An error occurred during analysis: {e}")