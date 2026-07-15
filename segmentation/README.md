# Segmentation

Mask R-CNN over ONNX, split across the same three stages as
[object detection](../object_detection/README.md). Preprocessing and inference
follow the same pattern; the difference is that the model returns per-instance
masks alongside the boxes, so the postprocessor has real work to do.

## Stages

**`seg_preprocessing.py`** — Subscribes to the `seg_image` DUST channel and
applies the Mask R-CNN transform (shortest side to 800, BGR, CHW,
mean-normalised, padded to a multiple of 32), then publishes on
`seg_preprocess_out`.

**`seg_inference.py`** — Runs the Mask R-CNN session. Four outputs come back —
boxes, labels, scores, masks — and go out on `seg_inference_out`.

**`seg_postprocessing.py`** — For each detection above threshold, resizes the
mask to its box, thresholds it into a binary mask, finds its contours with
OpenCV, and draws them onto the frame. The composited image is published on the
`pub_postProcess_seg` DUST channel, and `validation.py` renders what it receives.

Unlike the other two pipelines, this one sends an image back rather than JSON,
which is why its `validation.py` unpickles and plots instead of printing.

`standalone_maskrcnn.py` runs the whole thing in one process, no containers or
messaging. It needs `pycocotools` on top of `requirements.txt`.
