# Edge Inference Pipeline

Three ONNX inference pipelines — object detection, classification, and
segmentation — each decomposed into three containers that hand work to each
other over MQTT. An image arrives over DUST, gets preprocessed, runs through an
ONNX model, and the detections are published back out over DUST.

The stages are split because they have different resource profiles:
preprocessing is cheap and I/O-bound, inference is the expensive part and wants
the accelerator, postprocessing is CPU-bound drawing and serialisation. Running
them as separate containers means they can be scaled, swapped, or pinned to
different hardware independently — the interesting property when the target is
an edge device rather than a workstation.

## Architecture

```mermaid
flowchart LR
    PUB["publisher.py"] -->|"DUST"| PRE["preprocess"]
    PRE -->|"MQTT"| INF["inference"]
    INF -->|"MQTT"| POST["postprocess"]
    POST -->|"DUST"| VAL["validation.py"]
```

DUST carries traffic in and out of the pipeline; plain MQTT (paho) carries it
between the stages. Every stage is the same shape: subscribe, push arriving
payloads onto a stack, pop the newest one and work on it. Popping the newest
means a backed-up stage drops stale frames instead of queueing them, which is
what you want for a live stream where the latest frame is the only one that
matters.

Each pipeline is self-contained and namespaces its own topics, so all three can
run against one broker at once:

| Pipeline | Model | DUST in / out | Inter-stage topics |
| --- | --- | --- | --- |
| `object_detection` | Faster R-CNN, SSD-MobileNet | `input_OD` / `output_OD` | `preprocess_out`, `inference_out` |
| `classification` | SqueezeNet 1.1 | `input` / `output` | `cl_preprocess_out`, `cl_inference_out` |
| `segmentation` | Mask R-CNN | `input_seg` / `output_seg` | `seg_preprocess_out`, `seg_inference_out` |

The preprocessor decides which model to run via a `choice` parameter and passes
that choice downstream with the payload, so the inference and postprocess stages
apply the matching model-specific handling without needing their own
configuration.

## Layout

```
Dockerfile              one image per pipeline, TASK build-arg picks which
docker-compose.yml      the nine containers, wired and ordered
fetch_models.sh         pulls the ONNX weights (not committed)
vendor/                 DUST runtime, installed into every image
object_detection/       stage scripts, config, labels, demo image, harness
classification/
segmentation/
```

Each pipeline directory holds its three stage scripts, a `configuration.json`
naming its DUST channels, a demo image, and `publisher.py` / `validation.py` —
the manual harness that feeds an image in one end and prints what falls out the
other.

## Running

```bash
./fetch_models.sh                                       # ~360 MB, once
docker compose --profile object-detection up --build    # or: classification, segmentation
```

Then feed the pipeline an image and watch the far end. The harness talks DUST,
so it needs the DUST runtime from `vendor/` next to it:

```bash
cd object_detection
cp -r ../vendor/modules .
python validation.py &   # prints detections as they arrive
python publisher.py      # pushes demo.jpg into the pipeline
```

`standalone_squeezenet.py` and `standalone_maskrcnn.py` do the same work as
their pipelines in a single process, with no containers or messaging involved —
useful for checking a model in isolation before wiring it up.
(`standalone_maskrcnn.py` additionally needs `pycocotools`.)

## Notes

This is a consolidation of four earlier repos — `dockerfiles`,
`object_detection_mqtt`, `classification`, and `segmentation` — which between
them carried nine copies of the same Dockerfile (identical but for one
`ENTRYPOINT` line), nine copies of the DUST runtime, and nine copies of each
stage script. The stage code itself is unchanged; the packaging is what got
rebuilt:

- one parameterized Dockerfile plus `docker-compose.yml`, instead of nine
  hand-built images
- the DUST runtime vendored once, instead of once per container
- weights fetched from the ONNX Model Zoo, instead of ~360 MB committed to LFS

Rough edges, left as they were rather than papered over:

- The MQTT broker is hardcoded to the public `broker.mqttdashboard.com` test
  broker. Fine for a demo on a lab network, wrong for anything real.
- The postprocessor re-opens the local `demo.jpg` to draw onto instead of
  carrying the frame through the pipeline, so the visualisation only makes sense
  for the demo image. The JSON detections it emits are real.
- Payloads are JSON-serialised tensors, which is not what you would pick for
  throughput. Nothing here is benchmarked.
- No automated tests; `publisher.py` / `validation.py` are the manual harness.
