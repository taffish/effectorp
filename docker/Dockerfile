FROM debian:12-slim AS source

ARG EFFECTORP_VERSION=3.0
ARG EFFECTORP_COMMIT=157a99d54c9ee02101c6b7a4ed5fb55d69193f18
ARG EFFECTORP_COMMIT_DATE=2026-03-31T02:42:30Z
ARG EFFECTORP_SOURCE_SHA256=b2219812660b0e8b4f3380831cf4c7d304bb85f508214bcdcf22673580a5ea5b
ARG WEKA_VERSION=3.8.4
ARG WEKA_JAR_SHA256=fa3f39ad5ab77e665d56b7be162d85cf3838ecc8996059cc7454cbf752b9cc4c

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            ca-certificates \
            curl \
            tar \
            unzip; then \
        break; \
      fi; \
      if [ "$attempt" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/effectorp-build

COPY LICENSE /tmp/TAFFISH-APP-LICENSE

RUN set -eux; \
    source_url="https://github.com/JanaSperschneider/EffectorP-3.0/archive/${EFFECTORP_COMMIT}.tar.gz"; \
    curl --retry 5 --retry-delay 2 --retry-all-errors \
      --connect-timeout 20 --max-time 1800 -fsSL \
      "${source_url}" -o effectorp.tar.gz; \
    echo "${EFFECTORP_SOURCE_SHA256}  effectorp.tar.gz" | sha256sum -c -; \
    mkdir source-tree; \
    tar --no-same-owner -xzf effectorp.tar.gz \
      -C source-tree --strip-components=1; \
    mkdir -p \
      /opt/effectorp/weka-3-8-4 \
      /opt/effectorp/share/doc/effectorp \
      /opt/effectorp/share/licenses/effectorp \
      /opt/effectorp/share/licenses/taffish \
      /opt/effectorp/share/licenses/weka \
      /opt/effectorp/share/provenance \
      /opt/effectorp/share/source \
      /opt/effectorp/share/testdata; \
    install -m 0755 source-tree/EffectorP.py /opt/effectorp/EffectorP.py; \
    install -m 0644 source-tree/functions.py /opt/effectorp/functions.py; \
    install -m 0644 source-tree/Effectors.fasta \
      /opt/effectorp/share/testdata/Effectors.fasta; \
    install -m 0644 source-tree/README.md \
      /opt/effectorp/share/doc/effectorp/README-upstream.md; \
    install -m 0644 source-tree/LICENCE.txt \
      /opt/effectorp/share/licenses/effectorp/LICENCE.txt; \
    install -m 0644 source-tree/COPYING.txt \
      /opt/effectorp/share/licenses/effectorp/COPYING.txt; \
    install -m 0644 /tmp/TAFFISH-APP-LICENSE \
      /opt/effectorp/share/licenses/taffish/LICENSE; \
    unzip -p source-tree/weka-3-8-4.zip \
      weka-3-8-4/weka.jar > /opt/effectorp/weka-3-8-4/weka.jar; \
    echo "${WEKA_JAR_SHA256}  /opt/effectorp/weka-3-8-4/weka.jar" \
      | sha256sum -c -; \
    unzip -p source-tree/weka-3-8-4.zip \
      weka-3-8-4/COPYING > /opt/effectorp/share/licenses/weka/COPYING; \
    for model_dir in source-tree/TrainingData_*; do \
      model_name="$(basename "${model_dir}")"; \
      mkdir -p "/opt/effectorp/${model_name}"; \
      find "${model_dir}" -maxdepth 1 -type f -name '*.model' \
        -exec install -m 0644 '{}' "/opt/effectorp/${model_name}/" \;; \
    done; \
    test "$(find /opt/effectorp -type f -name '*.model' | wc -l)" -eq 90; \
    install -m 0644 effectorp.tar.gz \
      "/opt/effectorp/share/source/EffectorP-3.0-${EFFECTORP_COMMIT}.tar.gz"; \
    { \
      printf 'effectorp_version_label=%s\n' "${EFFECTORP_VERSION}"; \
      printf 'upstream_ref=main\n'; \
      printf 'upstream_commit=%s\n' "${EFFECTORP_COMMIT}"; \
      printf 'upstream_commit_date=%s\n' "${EFFECTORP_COMMIT_DATE}"; \
      printf 'source=%s\n' "${source_url}"; \
      printf 'source_sha256=%s\n' "${EFFECTORP_SOURCE_SHA256}"; \
      printf 'stable_release_tag=none\n'; \
      printf 'existing_prerelease_tag=v3.0.0-beta\n'; \
      printf 'weka_version=%s\n' "${WEKA_VERSION}"; \
      printf 'weka_jar_sha256=%s\n' "${WEKA_JAR_SHA256}"; \
      printf 'runtime_model_files=90\n'; \
      printf 'runtime_layout=Python source, WEKA jar, and prediction model files\n'; \
      printf 'source_archive_includes=EffectorP source, training data, bundled WEKA distribution and WEKA source jar\n'; \
    } > /opt/effectorp/share/provenance/source.txt; \
    chmod -R a+rX /opt/effectorp

FROM debian:12-slim AS java-runtime

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=3 update \
       && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
            binutils \
            openjdk-17-jdk-headless; then \
        break; \
      fi; \
      if [ "$attempt" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 5; \
    done

COPY --from=source /opt/effectorp/weka-3-8-4/weka.jar /tmp/weka.jar

RUN set -eux; \
    java_home="$(dirname "$(dirname "$(readlink -f "$(command -v jlink)")")")"; \
    modules="$("${java_home}/bin/jdeps" \
      --ignore-missing-deps \
      --multi-release 17 \
      --print-module-deps \
      /tmp/weka.jar)"; \
    "${java_home}/bin/jlink" \
      --add-modules "${modules},jdk.unsupported" \
      --compress=2 \
      --no-header-files \
      --no-man-pages \
      --strip-debug \
      --output /opt/java; \
    /opt/java/bin/java -cp /tmp/weka.jar weka.core.Version \
      | grep -Fx "3.8.4" >/dev/null

FROM python:3.11.13-slim-bookworm

LABEL org.opencontainers.image.title="effectorp" \
      org.opencontainers.image.description="TAFFISH runtime for EffectorP 3.0 fungal and oomycete effector classification" \
      org.opencontainers.image.source="https://github.com/JanaSperschneider/EffectorP-3.0" \
      org.opencontainers.image.licenses="Apache-2.0 AND GPL-3.0-or-later AND GPL-2.0-with-classpath-exception"

ARG EFFECTORP_VERSION=3.0
ARG EFFECTORP_COMMIT=157a99d54c9ee02101c6b7a4ed5fb55d69193f18
ARG DEBIAN_FRONTEND=noninteractive

ENV TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=effectorp \
    TAFFISH_VERSION=${EFFECTORP_VERSION} \
    TAFFISH_RELEASE=1 \
    EFFECTORP_HOME=/opt/effectorp \
    JAVA_HOME=/opt/java \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    PATH=/opt/java/bin:${PATH} \
    PYTHONDONTWRITEBYTECODE=1

COPY --from=java-runtime /opt/java /opt/java
COPY --from=source /opt/effectorp /opt/effectorp
COPY docker/effectorp-smoke.sh /opt/effectorp/share/testdata/effectorp-smoke.sh

RUN set -eux; \
    printf '%s\n' \
      '#!/bin/sh' \
      'exec python3 /opt/effectorp/EffectorP.py "$@"' \
      > /usr/local/bin/effectorp; \
    chmod 0755 \
      /usr/local/bin/effectorp \
      /opt/effectorp/EffectorP.py \
      /opt/effectorp/share/testdata/effectorp-smoke.sh; \
    ln -s /usr/local/bin/effectorp /usr/local/bin/EffectorP.py; \
    /opt/effectorp/share/testdata/effectorp-smoke.sh identity; \
    rm -rf /tmp/taf-effectorp-* /root/.cache

WORKDIR /work
