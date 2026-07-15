FROM python:3.8.7-buster

# The DUST core links against libmosquitto, which buster does not package at a
# new enough version, so build it from source.
RUN apt-get update -y \
    && apt-get install -y --no-install-recommends git cmake \
    && rm -rf /var/lib/apt/lists/*

RUN git clone https://github.com/eclipse/mosquitto.git \
    && cd mosquitto \
    && git checkout v1.6.9 \
    && mkdir build && cd build \
    && cmake -DCMAKE_BUILD_TYPE=Release -DWITH_BUNDLED_DEPS=ON \
             -DDOCUMENTATION=OFF -DWITH_PIC=ON -DWITH_STATIC_LIBRARIES=ON .. \
    && make -j4 install \
    && cd ../.. && rm -rf mosquitto

WORKDIR /app

# DUST runtime and its transport modules. See vendor/README.md for provenance.
# The stage scripts load the transports from ./modules at runtime.
COPY vendor/ /app/
RUN dpkg -i ./dust_2.0.0_amd64.deb \
    && pip3 install --no-cache-dir ./pydust_core-2.0.0-cp38-cp38-linux_x86_64.whl \
    && rm -f ./dust_2.0.0_amd64.deb ./pydust_core-2.0.0-cp38-cp38-linux_x86_64.whl

# Which pipeline gets baked in: object_detection | classification | segmentation.
# Dependencies are installed before the source is copied so that editing a stage
# script does not invalidate the pip layer.
ARG TASK
COPY ${TASK}/requirements.txt /app/requirements.txt
RUN pip3 install --no-cache-dir -r requirements.txt

COPY ${TASK}/ /app/

# All three stages of a pipeline share this image; docker-compose.yml picks which
# stage script each container runs.
ENTRYPOINT ["python3", "-u"]
