"""Bridge loading the pretrained pure-NumPy Transformer from fall_detection_ai/."""

from __future__ import annotations

import importlib.util
import json
from collections import deque
from pathlib import Path
from types import ModuleType
from typing import Deque, Optional, Tuple

import numpy as np

from .config import RAW_TO_MS2, AxisMapping

_REPO_ROOT = Path(__file__).resolve().parents[2]
_DEFAULT_AI_DIR = _REPO_ROOT / "fall_detection_ai"


def _load_np_model(ai_dir: Path) -> ModuleType:
    module_path = ai_dir / "np_model.py"
    if not module_path.is_file():
        raise FileNotFoundError(
            f"Expected ML inference module at '{module_path}'."
        )
    spec = importlib.util.spec_from_file_location(
        "fall_detection_ai_np_model", module_path
    )
    if spec is None or spec.loader is None:
        raise ImportError(f"Unable to load module spec from '{module_path}'.")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class TransformerFallBridge:
    """Sliding-window inference wrapper over fall_detection_ai/np_model.py."""

    def __init__(
        self,
        ai_dir: Path | None = None,
        axis_map: AxisMapping | None = None,
        max_gap_ms: int = 200,
        rearm_s: float = 10.0,
    ) -> None:
        resolved_dir = ai_dir or _DEFAULT_AI_DIR
        config_path = resolved_dir / "config.json"
        with config_path.open("r", encoding="utf-8") as handle:
            cfg = json.load(handle)

        self._np_model = _load_np_model(resolved_dir)
        self.window: int = int(cfg["window"])
        self.step: int = int(cfg["step"])
        self.threshold: float = float(cfg["threshold"])
        self.consecutive: int = int(cfg["consecutive"])
        self.axis_map = axis_map or AxisMapping()
        self.max_gap_ms = max_gap_ms
        self.rearm_ms = int(round(rearm_s * 1000))

        self._buf: Deque[Tuple[float, float, float]] = deque(maxlen=self.window)
        self._count: int = 0
        self._run: int = 0
        self._last_ms: Optional[int] = None
        self._last_alert_ms: Optional[int] = None

    def reset(self) -> None:
        """Clears the buffered sample window without erasing rearm state."""
        self._buf.clear()
        self._count = 0
        self._run = 0
        self._last_ms = None

    def add_raw(
        self,
        ms: int,
        ax_raw: int,
        ay_raw: int,
        az_raw: int,
    ) -> Tuple[Optional[float], bool]:
        """Feeds one raw ADXL345 sample and returns (fall_probability, triggered)."""
        if self._last_ms is not None and not (0 <= ms - self._last_ms <= self.max_gap_ms):
            self.reset()
            self._last_alert_ms = None

        self._last_ms = ms
        x_ms2 = ax_raw * RAW_TO_MS2
        y_ms2 = ay_raw * RAW_TO_MS2
        z_ms2 = az_raw * RAW_TO_MS2
        mapped = self.axis_map.apply(x_ms2, y_ms2, z_ms2)
        self._buf.append(mapped)

        if len(self._buf) < self.window:
            return None, False

        self._count += 1
        if (self._count - 1) % self.step != 0:
            return None, False

        prob = float(self._np_model.predict(np.array(self._buf, dtype=np.float64)))
        self._run = self._run + 1 if prob > self.threshold else 0

        rearmed = (
            self._last_alert_ms is None
            or (ms - self._last_alert_ms) >= self.rearm_ms
        )
        if self._run >= self.consecutive and rearmed:
            self._last_alert_ms = ms
            return prob, True

        return prob, False
