# Target deployment berbasis container (pengganti VM Ubuntu pada modul asli).
# Image ini hanya menyediakan lingkungan Python + direktori /opt/data-cluster
# dengan user non-root (prinsip least privilege). Kode proyek tidak dimasukkan
# ke image: kode di-mount saat container dijalankan, lalu scripts/deploy.sh
# menyalinnya ke direktori release.
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    DEPLOY_BASE_DIR=/opt/data-cluster

RUN useradd --create-home --uid 1000 --shell /bin/bash deployer \
    && mkdir -p /opt/data-cluster/releases /workspace \
    && chown -R deployer:deployer /opt/data-cluster \
    && chmod 750 /opt/data-cluster

USER deployer
WORKDIR /workspace

CMD ["sleep", "infinity"]
