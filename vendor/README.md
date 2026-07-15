# vendor

DUST is the messaging framework used to get images into the first stage of a
pipeline and results back out of the last one. It is research software from
IDLab (University of Antwerp), not something on PyPI or apt, so the runtime is
committed here:

| File | What it is |
| --- | --- |
| `dust_2.0.0_amd64.deb` | DUST core, installed with `dpkg -i` |
| `pydust_core-2.0.0-cp38-cp38-linux_x86_64.whl` | Python bindings (`pydust`), CPython 3.8 / linux-x86_64 only |
| `modules/*.so` | Transport and addon modules loaded at runtime from `./modules` |

The Dockerfile installs all of this once and copies `modules/` next to the stage
scripts, which is where `core.Core(..., "./modules")` looks for it.

These were originally downloaded from
`https://dai.idlab.uantwerpen.be/dust/downloads-index/`, which is not reachable
from the public internet, so vendoring them is what keeps the build
reproducible. The wheel and the `.so` files pin this project to Python 3.8 on
linux-x86_64 — that is the reason the base image is `python:3.8.7-buster`.
