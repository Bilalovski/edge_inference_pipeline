# Classification

SqueezeNet 1.1 over ONNX, split across the same three stages as
[object detection](../object_detection/README.md). The preprocessing and
inference stages follow the same pattern; what differs is the output — there are
no bounding boxes, just a score per class.

## Stages

**`cl_preprocessing.py`** — Subscribes to the `classify_image` DUST channel.
Applies the standard ImageNet transform via MXNet's `gluon` vision transforms
(resize to 256, centre-crop to 224, to-tensor, normalise with the ImageNet mean
and standard deviation) and publishes the tensor on `cl_preprocess_out`.

**`cl_inference.py`** — Imports the ONNX model into MXNet, binds it to a module
at a fixed `(1, 3, 224, 224)` input shape, runs a forward pass, and softmaxes the
output into probabilities before forwarding them on `cl_inference_out`. It picks
`mx.gpu(0)` when MXNet reports a GPU and falls back to `mx.cpu()` otherwise, so
the same image runs on an accelerator or a bare edge board without a change.

**`cl_postprocessing.py`** — Sorts the class scores highest-first and publishes
the winning label on the `pub_postProcess` DUST channel:

```python
a = np.argsort(scores)[::-1]
```

Labels come from `synset.txt` (the 1000 ImageNet classes).

## Note on MXNet

This is the odd one out: object detection and segmentation load their models
straight into ONNX Runtime, whereas this pipeline goes through MXNet for both
halves of the job — `gluon` for the ImageNet transform, and
`mxnet.contrib.onnx` to import and run the model. `onnxruntime` is listed in
`requirements.txt` but nothing here actually imports it.

MXNet has since been retired by the Apache Software Foundation, so the useful
piece of work on this pipeline would be porting both stages onto ONNX Runtime
and NumPy, matching the other two and dropping the heaviest dependency in the
repo.

`standalone_squeezenet.py` runs the whole thing in one process, no containers or
messaging.
