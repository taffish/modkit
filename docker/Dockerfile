FROM rust:1.90.0-slim-bookworm AS builder

ARG MODKIT_VERSION=0.6.4
ARG MODKIT_COMMIT=cd85862f71d3bfc289f12adc1052a2e574c95e0f
ARG MODKIT_SOURCE_SHA256=0197d49c0313551c1bb4fd6399a6ee4e44abb2233c9704bed2019389bee2fd61
ARG MODKIT_LOCK_SHA256=c7fc96d5c75961ac65f3b507baf044354c297dca8e8570b6aff2d026f3be3e6a

ENV DEBIAN_FRONTEND=noninteractive \
    CARGO_HOME=/tmp/cargo-home \
    RUSTFLAGS="-C target-cpu=generic"

RUN set -eux; \
    apt-get -o Acquire::Retries=5 update; \
    apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        perl \
        pkg-config; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/modkit-build

COPY docker/Cargo.lock /tmp/packaging/Cargo.lock

RUN set -eux; \
    echo "${MODKIT_LOCK_SHA256}  /tmp/packaging/Cargo.lock" | sha256sum -c -; \
    curl --retry 5 --retry-delay 2 --retry-all-errors -fL \
      "https://github.com/nanoporetech/modkit/archive/refs/tags/v${MODKIT_VERSION}.tar.gz" \
      -o modkit.tar.gz; \
    echo "${MODKIT_SOURCE_SHA256}  modkit.tar.gz" | sha256sum -c -; \
    mkdir src; \
    tar -xzf modkit.tar.gz -C src --strip-components=1; \
    cp /tmp/packaging/Cargo.lock src/Cargo.lock; \
    cd src; \
    grep -F "version = \"${MODKIT_VERSION}\"" modkit/Cargo.toml >/dev/null; \
    cargo build --locked --release --package modkit; \
    strip target/release/modkit; \
    install -Dm0755 target/release/modkit /opt/modkit/bin/modkit; \
    install -Dm0644 LICENCE.txt /opt/modkit/share/licenses/modkit/LICENCE.txt; \
    install -Dm0644 README.md /opt/modkit/share/doc/modkit/README.md; \
    install -Dm0644 CHANGELOG.md /opt/modkit/share/doc/modkit/CHANGELOG.md; \
    install -Dm0644 Cargo.lock /opt/modkit/share/provenance/Cargo.lock; \
    install -Dm0644 ochm/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0/model_config.json \
      /opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0/model_config.json; \
    install -Dm0644 ochm/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0/model.mpk \
      /opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0/model.mpk; \
    for fixture in \
      bc_anchored_10_reads.sorted.bam \
      bc_anchored_10_reads.sorted.bam.bai \
      CGI_ladder_3.6kb_ref.fa \
      CGI_ladder_3.6kb_ref.fa.fai \
      modbam.modpileup_nofilt.methyl.bed \
      lung_00733-m_primary-tumour_5mc-5hmc_chr20_cpg_pileup.bed.gz \
      lung_00733-m_primary-tumour_5mc-5hmc_chr20_cpg_pileup.bed.gz.tbi \
      cs_test_hac52.bam \
      cs_test_hac52.bam.bai; do \
        install -Dm0644 "tests/resources/${fixture}" \
          "/opt/modkit/share/testdata/${fixture}"; \
    done; \
    { \
      echo "modkit ${MODKIT_VERSION}"; \
      echo "upstream_tag=v${MODKIT_VERSION}"; \
      echo "upstream_commit=${MODKIT_COMMIT}"; \
      echo "source=https://github.com/nanoporetech/modkit/archive/refs/tags/v${MODKIT_VERSION}.tar.gz"; \
      echo "source_sha256=${MODKIT_SOURCE_SHA256}"; \
      echo "rust_toolchain=1.90.0"; \
      echo "rustflags=-C target-cpu=generic"; \
      echo "cargo_lock=TAFFISH packaging lock generated from the unmodified v${MODKIT_VERSION} workspace on 2026-08-11; hts-sys pinned to rust-htslib 0.46.0 declared version 2.1.1"; \
      echo "cargo_lock_sha256=${MODKIT_LOCK_SHA256}"; \
      echo "open_chromatin_backend=Burn ndarray CPU"; \
      echo "upstream_license=Oxford Nanopore Technologies PLC Public License v1.0; Research Purposes only"; \
      echo "upstream_source_offer=https://github.com/nanoporetech/modkit/tree/v${MODKIT_VERSION}"; \
      echo "rustc=$(rustc --version)"; \
      echo "cargo=$(cargo --version)"; \
    } > /opt/modkit/share/provenance/source.txt

FROM debian:12-slim

LABEL org.opencontainers.image.title="modkit" \
      org.opencontainers.image.description="TAFFISH wrapper for Oxford Nanopore modkit modified-base analysis" \
      org.opencontainers.image.source="https://github.com/nanoporetech/modkit" \
      org.opencontainers.image.licenses="Apache-2.0 AND LicenseRef-ONT-Public-License-1.0"

ARG MODKIT_VERSION=0.6.4

ENV DEBIAN_FRONTEND=noninteractive \
    PATH=/opt/modkit/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    apt-get -o Acquire::Retries=5 update; \
    apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
        ca-certificates \
        coreutils \
        grep \
        libc-bin \
        libgcc-s1 \
        mawk; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

COPY --from=builder /opt/modkit /opt/modkit
COPY docker/modkit-smoke.sh /opt/modkit/share/testdata/modkit-smoke.sh

RUN set -eux; \
    chmod 0755 /opt/modkit/share/testdata/modkit-smoke.sh; \
    dpkg-query -W -f='${Package}\t${Version}\n' \
      > /opt/modkit/share/provenance/debian-packages.tsv; \
    modkit --version 2>&1 | grep -Fx "modkit ${MODKIT_VERSION}" >/dev/null; \
    modkit --help 2>&1 | grep -F "open-chromatin" >/dev/null; \
    ldd "$(command -v modkit)" > /tmp/modkit-ldd.txt; \
    if grep -F "not found" /tmp/modkit-ldd.txt; then exit 1; fi; \
    /opt/modkit/share/testdata/modkit-smoke.sh \
      buildtime /tmp/taf-modkit-buildtime; \
    rm -f /tmp/modkit-ldd.txt

ENV TAFFISH_ENV=TAFFISH \
    TAFFISH_NAME=modkit \
    TAFFISH_VERSION=${MODKIT_VERSION} \
    TAFFISH_RELEASE=1 \
    MODKIT_OPEN_CHROMATIN_MODEL=/opt/modkit/share/models/r1041_e82_400bps_hac_v5.2.0@v0.1.0

WORKDIR /work
