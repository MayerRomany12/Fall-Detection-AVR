"""The fall-detection Transformer in plain NumPy (no TensorFlow needed). Weights come from model_weights.npz."""
import os
import numpy as np

_W = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "model_weights.npz"))


def _ln(x, g, b, eps=1e-6):
    mu = x.mean(-1, keepdims=True)
    var = x.var(-1, keepdims=True)
    return (x - mu) / np.sqrt(var + eps) * g + b


def predict(x):
    """x: (200, 3) float array in m/s^2. Returns the probability of FALL."""
    x = np.asarray(x, np.float64)
    norm = (x - _W["norm_mean"]) / np.maximum(np.sqrt(_W["norm_var"]), 1e-7)
    h = _ln(norm, _W["layer_normalization/0"], _W["layer_normalization/1"])
    q = np.einsum("td,dhk->htk", h, _W["multi_head_attention/0"]) + _W["multi_head_attention/1"][:, None]
    k = np.einsum("td,dhk->htk", h, _W["multi_head_attention/2"]) + _W["multi_head_attention/3"][:, None]
    v = np.einsum("td,dhk->htk", h, _W["multi_head_attention/4"]) + _W["multi_head_attention/5"][:, None]
    s = np.einsum("htk,hsk->hts", q, k) / np.sqrt(q.shape[-1])
    s = np.exp(s - s.max(-1, keepdims=True))
    s /= s.sum(-1, keepdims=True)
    att = np.einsum("hts,hsk->htk", s, v)
    att = np.einsum("htk,hkd->td", att, _W["multi_head_attention/6"]) + _W["multi_head_attention/7"]
    res = att + norm
    y = _ln(res, _W["layer_normalization_1/0"], _W["layer_normalization_1/1"])
    y = np.maximum(y @ _W["conv1d/0"][0] + _W["conv1d/1"], 0)
    y = y @ _W["conv1d_1/0"][0] + _W["conv1d_1/1"] + res
    y = y.mean(axis=1)                                   # global average pooling over the 3 axes -> (200,)
    y = np.maximum(y @ _W["dense/0"] + _W["dense/1"], 0)
    z = y @ _W["dense_1/0"] + _W["dense_1/1"]
    z = np.exp(z - z.max())
    return float(z[1] / z.sum())
