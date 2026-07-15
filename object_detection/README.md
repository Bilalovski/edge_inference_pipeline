# Object detection

Faster R-CNN or SSD-MobileNet over ONNX Runtime, split across three containers.
Two models are supported, selected by the `choice` parameter: `1` for Faster
R-CNN, `2` for SSD-MobileNet.

## Stages

**`preprocess.py`** — Subscribes to the `OD_image` DUST channel and expects a
pickled `PIL` image. Applies the preprocessing the chosen model wants: Faster
R-CNN gets resized to a shortest side of 800, converted to BGR, transposed to
CHW, mean-normalised, and padded to a multiple of 32; SSD-MobileNet just gets
reshaped to a uint8 `NHWC` tensor. Publishes to `preprocess_out`:

```python
{'choice': choice, 'data': result.tolist(), 'onnx_path': model_path, 'label_path': label_path}
```

The model and label paths ride along with the payload, so only this stage needs
to know which model is in play — the rest of the pipeline follows the `choice`.

**`onnx_inference.py`** — Runs the tensor through the ONNX session named by
`choice` and forwards the raw outputs on `inference_out`. Faster R-CNN returns
three outputs (boxes, labels, scores), SSD-MobileNet four (the extra one being
the detection count), which is why the payload shape differs per choice.

**`postprocessor.py`** — Keeps detections scoring above 0.7, converts boxes back
to the original image scale, and publishes them on the `pub_postProcess_OD` DUST
channel as JSON:

```python
data.append({str(classes[int(label)]): {"x": x1, "y": y1, "z": 100, "width": x2 - x1, "height": y2 - y1}})
```

## Adding a model

Add a preprocessing branch under a new `choice` value, and a matching
postprocessing branch. If the model has an output count the inference stage does
not already handle (3 or 4), that needs a branch too. Channel names live in
`configuration.json`.
