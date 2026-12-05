# Praktikum CI/CD & Deployment Workflow

Studi kasus: otomatisasi validasi dan deployment definisi DAG pemrosesan data penjualan.

## Versi Docker (tanpa VM/Ubuntu)

Proyek ini sudah diadaptasi: target deployment adalah **container Docker**, bukan VM Ubuntu
(Bagian 6 dan 10 pada modul asli dilewati). Baca **`PANDUAN_DOCKER.md`** untuk alur kerja
lengkap, daftar bukti (screenshot), dan cara rollback.

## Isi proyek
- `dags/`: definisi DAG Python demonstrasi.
- `src/`: fungsi transformasi data.
- `data/`: dataset CSV latihan.
- `tests/`: unit test menggunakan `unittest`.
- `.github/workflows/ci-cd.yml`: pipeline GitHub Actions.
- `scripts/deploy.sh`: deployment dengan release directory dan symlink `current`.
- `scripts/rollback.sh`: rollback ke release sebelumnya.
- `Dockerfile`, `docker-compose.yml`: target deployment berbasis container (user non-root).
- `.github/workflows/rollback.yml`: workflow rollback manual.
- `extras/tugas-c.patch`: patch Tugas C (fungsi rata-rata nilai transaksi + 3 test).
- `PANDUAN_DOCKER.md`: panduan adaptasi Docker dan alur pengerjaan.

Ikuti panduan lengkap pada `PANDUAN_PRAKTIKUM_CICD.md` (file MD terpisah dalam paket unduhan).

> Catatan: DAG di proyek ini adalah representasi Python yang netral-platform, bukan DAG Apache Airflow. Tujuannya mempraktikkan alur CI/CD dan pemindahan file. Integrasi dengan platform orkestrasi tertentu memerlukan penyesuaian.

Catatan: ringkasan penjualan dapat dikembangkan dengan fungsi rata-rata nilai transaksi.