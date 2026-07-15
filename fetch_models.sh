#!/usr/bin/env bash
# Downloads the four pretrained ONNX models the pipelines run on.
#
# They are not committed to this repo: all four are stock ONNX Model Zoo files
# (~360 MB together), so it is cheaper to pull them from upstream than to carry
# them in git. Run this once before building the containers - the Dockerfile
# copies whatever sits in the task directory, so the models must be on disk
# first.
set -euo pipefail

ZOO="https://media.githubusercontent.com/media/onnx/models/main/validated/vision"

fetch() {
    local dest=$1 url=$2
    if [ -f "$dest" ]; then
        echo "present, skipping: $dest"
        return
    fi
    echo "fetching: $dest"
    curl -fL --progress-bar -o "$dest" "$url"
}

cd "$(dirname "$0")"

fetch object_detection/FasterRCNN-10.onnx \
      "$ZOO/object_detection_segmentation/faster-rcnn/model/FasterRCNN-10.onnx"
fetch object_detection/ssd_mobilenet_v1_10.onnx \
      "$ZOO/object_detection_segmentation/ssd-mobilenetv1/model/ssd_mobilenet_v1_10.onnx"
fetch classification/squeezenet1.1-7.onnx \
      "$ZOO/classification/squeezenet/model/squeezenet1.1-7.onnx"
fetch segmentation/MaskRCNN-10.onnx \
      "$ZOO/object_detection_segmentation/mask-rcnn/model/MaskRCNN-10.onnx"

echo "all models present."
