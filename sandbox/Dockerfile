# syntax=docker/dockerfile:1
# Sandbox for the Analyst and Author agents.
# Build has network (downloads); runtime does not (run with --network none).
FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64

ARG TERRAFORM_VERSION=1.17.2
ARG CHECKOV_VERSION=3.4.5
ARG TARGETARCH=amd64

# Tools the agents use through the shell tool: search (ripgrep), JSON (jq), git for Checkov.
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl unzip ca-certificates git ripgrep jq \
 && rm -rf /var/lib/apt/lists/*

COPY ca-env.sh /opt/ca-env.sh

# Terraform, checksum-verified against HashiCorp's SHA256SUMS.
RUN --mount=type=secret,id=corp_ca set -eux; . /opt/ca-env.sh; cd /tmp; \
    base="https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}"; \
    curl -fsSLO "${base}/terraform_${TERRAFORM_VERSION}_linux_${TARGETARCH}.zip"; \
    curl -fsSLO "${base}/terraform_${TERRAFORM_VERSION}_SHA256SUMS"; \
    grep "_linux_${TARGETARCH}.zip" "terraform_${TERRAFORM_VERSION}_SHA256SUMS" | sha256sum -c -; \
    unzip "terraform_${TERRAFORM_VERSION}_linux_${TARGETARCH}.zip" -d /usr/local/bin; \
    rm -f /tmp/terraform_* /tmp/ca-bundle.pem; \
    terraform version

COPY checkov.lock.txt /tmp/checkov.lock.txt

RUN --mount=type=secret,id=corp_ca . /opt/ca-env.sh \
 && pip install --no-cache-dir -r /tmp/checkov.lock.txt \
 && rm -f /tmp/ca-bundle.pem \
 && checkov --version

# Provider allowlist: only what's in mirror/providers.tf is installable.
COPY mirror/providers.tf /opt/tf-mirror-src/providers.tf
RUN --mount=type=secret,id=corp_ca . /opt/ca-env.sh \
 && cd /opt/tf-mirror-src \
 && terraform providers mirror -platform="linux_${TARGETARCH}" /opt/tf-mirror \
 && rm -rf /opt/tf-mirror-src /tmp/ca-bundle.pem
COPY terraformrc /etc/terraformrc

RUN useradd --uid 10001 --create-home --shell /bin/sh agent \
 && mkdir -p /work/out && chown agent:agent /work/out

ENV TF_CLI_CONFIG_FILE=/etc/terraformrc \
    TF_DATA_DIR=/tmp/tf-data \
    TF_IN_AUTOMATION=1 \
    CHECKPOINT_DISABLE=1 \
    BC_SKIP_MAPPING=TRUE \
    HOME=/tmp \
    PYTHONDONTWRITEBYTECODE=1

USER agent
WORKDIR /work/out
CMD ["sleep", "infinity"]