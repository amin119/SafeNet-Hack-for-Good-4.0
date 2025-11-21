"""Driving state detection wrapper.

Provides a small helper class to load the serialized XGBoost model
(`models/xgboost_model.joblib`) and predict driving state for a
single sample or a batch. Also includes a lightweight CLI for
quick local testing.

Expected features (in a single sample or per-row order):
  AccX, AccY, AccZ, GyroX, GyroY, GyroZ

The predict API accepts lists, tuples, numpy arrays, pandas DataFrame,
or dicts with the above keys. Returns predicted class label and,
when available, the model probabilities.
"""

from __future__ import annotations

import os
from typing import Any, Dict, Iterable, List, Optional, Tuple, Union

import joblib
import numpy as np


DEFAULT_MODEL_PATH = os.path.join(
	os.path.dirname(__file__), "models", "xgboost_model.joblib"
)


class DrivingStateDetector:
	def __init__(self, model_path: Optional[str] = None) -> None:
		self.model_path = model_path or DEFAULT_MODEL_PATH
		self.model = None

	def load(self) -> None:
		"""Load the joblib serialized model from disk.

		Raises FileNotFoundError if the file cannot be found.
		"""
		if not os.path.exists(self.model_path):
			raise FileNotFoundError(f"Model not found: {self.model_path}")

		loaded = joblib.load(self.model_path)

		# Some pipelines save a dict or wrapper; try to extract the estimator
		if hasattr(loaded, "predict"):
			self.model = loaded
			return

		if isinstance(loaded, dict):
			# find first value that looks like an estimator
			for k, v in loaded.items():
				if hasattr(v, "predict"):
					self.model = v
					return
			# try nested 'model' or 'estimator' keys
			for key in ("model", "estimator", "pipeline"):
				if key in loaded and hasattr(loaded[key], "predict"):
					self.model = loaded[key]
					return

		# fallback: set model to loaded and let later code raise a helpful error
		self.model = loaded

	def _ensure_loaded(self) -> None:
		if self.model is None:
			self.load()

	def _normalize_input(
		self,
		features: Union[Dict[str, Any], Iterable[float], np.ndarray],
	) -> np.ndarray:
		"""Turn a single-sample feature input into a 2D numpy array.

		Accepts:
		- dict with keys 'AccX','AccY','AccZ','GyroX','GyroY','GyroZ'
		- iterable/sequence of 6 floats
		- numpy array of shape (6,) or (1,6)
		"""
		if isinstance(features, dict):
			order = ["AccX", "AccY", "AccZ", "GyroX", "GyroY", "GyroZ"]
			row = [float(features[k]) for k in order]
			return np.array([row], dtype=float)

		arr = np.asarray(features, dtype=float)
		if arr.ndim == 1:
			if arr.size != 6:
				raise ValueError("Expected 6 features for a single sample")
			return arr.reshape(1, -1)
		if arr.ndim == 2:
			if arr.shape[1] != 6:
				raise ValueError("Expected 6 features per row")
			return arr
		raise ValueError("Unsupported feature array shape")

	def predict(
		self,
		features: Union[Dict[str, Any], Iterable[float], np.ndarray],
	) -> Tuple[str, Optional[np.ndarray]]:
		"""Predict the driving state for a single sample.

		Returns a tuple (label, probs) where `probs` is a numpy array of class
		probabilities if the underlying model supports `predict_proba`, or
		`None` otherwise.
		"""
		self._ensure_loaded()
		X = self._normalize_input(features)
		preds = self.model.predict(X)
		label = preds[0]
		probs = None
		if hasattr(self.model, "predict_proba"):
			probs = self.model.predict_proba(X)[0]
		return label, probs

	def predict_batch(
		self, features_batch: Union[Iterable[Iterable[float]], np.ndarray]
	) -> Tuple[List[str], Optional[np.ndarray]]:
		"""Predict a batch of samples.

		Returns (labels, probs_matrix) where `probs_matrix` is None if the
		model doesn't implement `predict_proba`.
		"""
		self._ensure_loaded()
		X = np.asarray(features_batch, dtype=float)
		if X.ndim != 2:
			raise ValueError("Batch input must be 2-dimensional (n_samples, 6)")
		preds = self.model.predict(X)
		probs = None
		if hasattr(self.model, "predict_proba"):
			probs = self.model.predict_proba(X)
		return list(preds), probs


def _demo_using_random_sample() -> None:
	"""Simple demo when run as a script. Prints a prediction for a
	random sample or a handcrafted sample.
	"""
	detector = DrivingStateDetector()
	try:
		detector.load()
	except FileNotFoundError as e:
		print(e)
		return

	# small synthetic sample (six values)
	sample = [0.1, 0.0, -0.05, 0.02, -0.01, 0.0]
	label, probs = detector.predict(sample)
	print(f"Predicted label: {label}")
	if probs is not None:
		print(f"Probabilities: {probs}")


if __name__ == "__main__":
	import argparse

	parser = argparse.ArgumentParser(description="Driving state prediction CLI")
	parser.add_argument(
		"--model",
		help="Path to joblib model file (defaults to models/xgboost_model.joblib)",
	)
	parser.add_argument(
		"--sample",
		help=(
			"Comma-separated sample values: AccX,AccY,AccZ,GyroX,GyroY,GyroZ. "
			"If omitted a small synthetic sample is used."
		),
	)
	args = parser.parse_args()

	detector = DrivingStateDetector(model_path=args.model) if args.model else DrivingStateDetector()
	try:
		detector.load()
	except FileNotFoundError as e:
		print(e)
		raise SystemExit(1)

	if args.sample:
		parts = [p.strip() for p in args.sample.split(",") if p.strip()]
		if len(parts) != 6:
			print("Please provide exactly 6 comma-separated values for --sample")
			raise SystemExit(1)
		sample = [float(x) for x in parts]
	else:
		sample = [0.1, 0.0, -0.05, 0.02, -0.01, 0.0]

	label, probs = detector.predict(sample)
	print(f"Label: {label}")
	if probs is not None:
		print("Probabilities:")
		for i, p in enumerate(probs):
			print(f"  class_{i}: {p:.4f}")

