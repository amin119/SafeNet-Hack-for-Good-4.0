from ultralytics import YOLO
import os

def export_model(model_path):
    print(f"Exporting {model_path}...")
    try:
        model = YOLO(model_path)
        # Export to ONNX first
        path = model.export(format='onnx')
        print(f"Successfully exported {model_path} to {path}")
    except Exception as e:
        print(f"Error exporting {model_path}: {e}")
        with open("export_log.txt", "a") as f:
            f.write(f"Error exporting {model_path}: {e}\n")

if __name__ == "__main__":
    base_path = os.getcwd()
    eye_model = os.path.join(base_path, "eye.pt")
    yawn_model = os.path.join(base_path, "yawn.pt")

    if os.path.exists(eye_model):
        export_model(eye_model)
    else:
        print(f"File not found: {eye_model}")

    if os.path.exists(yawn_model):
        export_model(yawn_model)
    else:
        print(f"File not found: {yawn_model}")
