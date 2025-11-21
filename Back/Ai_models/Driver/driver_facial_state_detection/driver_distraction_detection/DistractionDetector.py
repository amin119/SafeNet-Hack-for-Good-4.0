import cv2
import numpy as np
from keras.models import Model
from keras.layers import Dense, GlobalAveragePooling2D
from keras.applications.vgg16 import VGG16
from keras.preprocessing import image

# Define the class names based on your activity_map
activity_map = {
    0: 'Safe driving', 
    1: 'Texting - right', 
    2: 'Talking on the phone - right', 
    3: 'Texting - left', 
    4: 'Talking on the phone - left', 
    5: 'Operating the radio', 
    6: 'Drinking', 
    7: 'Reaching behind', 
    8: 'Hair and makeup', 
    9: 'Talking to passenger'
}

# Load the pre-trained VGG16 model without the top layers
# For grayscale, we'll use 3 channels but convert grayscale to 3 channels
base_model = VGG16(weights=None, include_top=False, input_shape=(64, 64, 3))

# Add custom top layers for your 10-class classification
x = base_model.output
x = GlobalAveragePooling2D()(x)
x = Dense(1024, activation='relu')(x)
predictions = Dense(10, activation='softmax')(x)

# Create the complete model
model = Model(inputs=base_model.input, outputs=predictions)

# Load your trained weights
model.load_weights('saved_models/weights_best_vgg16.hdf5')

def preprocess_grayscale_image(img_path, img_rows=64, img_cols=64):
    """
    Preprocess grayscale image for prediction (convert to 3 channels)
    """
    # Load image as grayscale
    img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
    
    # Resize to match model input size
    img = cv2.resize(img, (img_rows, img_cols))
    
    # Convert grayscale to 3 channels by repeating the same channel
    img = np.stack([img, img, img], axis=-1)
    
    # Normalize pixel values to [0, 1]
    img = img.astype('float32') / 255.0
    
    # Expand dimensions to create batch of size 1
    img = np.expand_dims(img, axis=0)
    
    return img

def predict_grayscale_image(img_path):
    """
    Predict the class of a grayscale image
    """
    # Preprocess the image
    processed_img = preprocess_grayscale_image(img_path)
    
    # Make prediction
    predictions = model.predict(processed_img)
    
    # Get the predicted class
    predicted_class = np.argmax(predictions[0])
    confidence = np.max(predictions[0])
    
    # Get class name
    class_name = activity_map[predicted_class]
    
    # Get top 3 predictions
    top3_indices = np.argsort(predictions[0])[-3:][::-1]
    top3_predictions = [(activity_map[i], predictions[0][i]) for i in top3_indices]
    
    return class_name, confidence, top3_predictions, predictions[0]

# Example usage for grayscale images
if __name__ == "__main__":
    # Replace with the path to your test image
    test_image_path = "img.jpg"
    
    try:
        # Make prediction
        predicted_class, confidence, top3, all_predictions = predict_grayscale_image(test_image_path)
        
        print(f"Predicted class: {predicted_class}")
        print(f"Confidence: {confidence:.4f}")
        print(f"\nTop 3 predictions:")
        for i, (class_name, prob) in enumerate(top3, 1):
            print(f"{i}. {class_name}: {prob:.4f}")
        
        print(f"\nAll predictions:")
        for class_idx, class_name in activity_map.items():
            print(f"{class_name}: {all_predictions[class_idx]:.4f}")
            
    except Exception as e:
        print(f"Error: {e}")
        print("Make sure the image path is correct and the image exists.")