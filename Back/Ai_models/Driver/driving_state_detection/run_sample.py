"""Small runner to execute the DrivingStateDetector with a hardcoded sample.

This avoids shell quoting issues when passing negative numbers in PowerShell.
"""

from driving_state_detection import DrivingStateDetector


def main() -> None:
    sample = [0.5129715,0.1584896,0.2572117,0.040927973,-0.005879578,0.33215797]
    detector = DrivingStateDetector()
    try:
        detector.load()
    except FileNotFoundError as exc:
        print(exc)
        return

    label, probs = detector.predict(sample)
    print(f"Sample: {sample}")
    print(f"Label: {label}")
    if probs is not None:
        print("Probabilities:")
        for i, p in enumerate(probs):
            print(f"  class_{i}: {p:.4f}")


if __name__ == "__main__":
    main()
