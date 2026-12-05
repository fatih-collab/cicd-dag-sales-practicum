# Panduan Adaptasi Docker (pengganti Bagian 6 dan 10)

Arahan dari admin komunitas: arsitektur memakai **Docker**; hal yang berkaitan dengan **VM dan Ubuntu diabaikan**
(Bagian 6 *Menyiapkan VM Ubuntu* dan Bagian 10 *Self-hosted runner* dilewati). Dokumen ini menjelaskan apa yang
berubah dan urutan pengerjaan paling singkat sampai laporan siap.

## 1. Apa yang berubah dibanding modul asli

| Modul asli (VM) | Versi Docker |
|---|---|
| VM Ubuntu sebagai target | Container `python:3.11-slim` (`Dockerfile`), user non-root `deployer` |
| `/opt/data-cluster` di disk VM | `/opt/data-cluster` di dalam container (volume `data-cluster` pada compose lokal) |
| User `ghrunner` + self-hosted runner | Tidak diperlukan. Job deploy memakai runner GitHub-hosted `ubuntu-latest` yang menjalankan container target |
| Riwayat release ada di disk VM | Disimpan antar-run sebagai arsip di GitHub Actions cache (runner hosted bersifat sementara) |
| Rollback via `rollback.sh` di VM | Workflow **Rollback-DAG** (manual) atau `docker compose exec target bash scripts/rollback.sh` |
| Repo wajib privat (karena self-hosted runner) | Boleh privat atau publik; privat tetap disarankan |

Yang **tidak berubah**: Black, Flake8, `unittest`, `needs: validate`, `if: github.ref == 'refs/heads/main'`,
mekanisme release + symlink `current`/`previous`, dan seluruh tugas A–D.

```text
git push main
   |
   v
GitHub Actions
 ├─ job validate (ubuntu-latest): Black -> Flake8 -> unittest
 └─ job deploy   (needs: validate, hanya main)
      ├─ docker build target image
      ├─ pulihkan riwayat release (cache)
      ├─ docker run target: scripts/deploy.sh   -> releases/<sha>-<run>, current, previous
      ├─ docker run target: verifikasi file + python -m dags.sales_daily_dag
      └─ simpan riwayat release (cache) + ringkasan current/previous
```

## 2. Prasyarat

- Git, Python 3.11 (untuk tes lokal), akun GitHub.
- Docker Desktop (opsional, untuk verifikasi target di laptop; pipeline GitHub **tidak** memerlukannya di laptop Anda).

## 3. Urutan pengerjaan + bukti yang harus di-screenshot

Setiap tanda **[S#]** = satu screenshot untuk laporan.

### Langkah 1 — Repository (Praktik 3)
1. Buat repository GitHub baru `cicd-dag-sales-practicum` (tanpa README).
2. Ekstrak paket ini, masuk ke foldernya, lalu:
```bash
git init
git branch -M main
git config user.name "Nama Anda"
git config user.email "email-github-anda"
git add .
git status
git commit -m "Initial commit: CI/CD DAG sales practicum (Docker target)"
git remote add origin https://github.com/USERNAME/cicd-dag-sales-practicum.git
```
**Jangan push dulu.** Selesaikan Langkah 2 agar bukti lokal ada.

### Langkah 2 — Uji lokal (Praktik 4, Tugas A)
```bash
python3 -m venv .venv
source .venv/bin/activate            # Windows PowerShell: .\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
python -m dags.sales_daily_dag
black --check .
flake8 .
python -m unittest discover -s tests -v
```
**[S1]** struktur repo (nanti di GitHub) · **[S2]** output Black, Flake8, dan unittest sukses (4 test, `OK`).

Hasil acuan DAG: 2026-10-01 → 3 transaksi / 146.000; 2026-10-02 → 3 / 121.000; 2026-10-03 → 2 / 84.000.
**Total omzet = Rp351.000.**

> ⚠️ **Koreksi modul:** catatan di Bagian 8.5 modul yang menyebut total "Rp318.000" **keliru**. Hitungan 8 baris data
> (146.000 + 121.000 + 84.000) = **351.000**, sama dengan Bagian 8.2 modul dan dengan assertion pada
> `tests/test_sales_transform.py`. Jangan mengubah test menjadi 318000, nanti pipeline gagal. Sebutkan koreksi ini di laporan.

### Langkah 3 — Verifikasi target Docker lokal (opsional, nilai tambah)
```bash
docker compose up -d --build
# Linux/macOS/Git Bash:
docker compose exec -e GITHUB_SHA="$(git rev-parse HEAD)" target bash scripts/deploy.sh
# PowerShell:
#   $env:SHA = git rev-parse HEAD
#   docker compose exec -e GITHUB_SHA=$env:SHA target bash scripts/deploy.sh
docker compose exec target bash -c "ls -la /opt/data-cluster && cd /opt/data-cluster/current && python -m dags.sales_daily_dag"
```
**[S3]** output deploy + `ls -la` (terlihat `current -> releases/...`). Hentikan dengan `docker compose down`.

### Langkah 4 — Deployment pertama dan kedua (Praktik 6, Tugas A)
```bash
git push -u origin main
```
Buka tab **Actions → CI-CD-DAG**: **[S4]** job `validate` dan `deploy` hijau · **[S5]** log step *Verify deployed files*
dan halaman *Summary* (tabel commit, current, previous).

Lalu ubah satu baris deskripsi/komentar di `dags/sales_daily_dag.py` (mis. `DESCRIPTION`), kemudian:
```bash
git add dags/sales_daily_dag.py
git commit -m "Update deskripsi DAG penjualan"
git push origin main
```
**[S6]** run kedua sukses; Summary kini menampilkan `previous` terisi (dua deployment sukses, syarat rollback).

### Langkah 5 — Tugas B: pipeline gagal
Tambahkan `unused_variable = 123` di `src/sales_transform.py` (di dalam fungsi, mis. di awal `total_revenue`, agar
Flake8 melapor F841. Cara di modul asli, yaitu menaruh variabel di level modul, tidak memicu F841; hasilnya bergantung pada jumlah baris kosong, jadi tidak andal).
```bash
flake8 .                              # [S7a] temuan F841
git add . && git commit -m "Experiment: introduce lint error" && git push origin main
```
**[S7b]** job `validate` merah (step Flake8), job `deploy` berstatus *Skipped*.
Perbaiki (hapus variabel), jalankan `black . && flake8 . && python -m unittest discover -s tests -v`, commit, push:
```bash
git add . && git commit -m "Fix lint error" && git push origin main
```
**[S8]** pipeline kembali hijau dan deploy berjalan.

*(Praktik 8, opsional tapi menambah nilai)*: ubah satu nilai ekspektasi di test (mis. `8` jadi `9`), push, **[S8b]** gagal di
step *Unit tests*, deploy skipped; kembalikan nilainya dan push.

### Langkah 6 — Tugas C: fungsi rata-rata nilai transaksi
Fungsi `average_order_value()` dan 3 test sudah disiapkan sebagai patch. Pelajari isinya, lalu terapkan:
```bash
git apply extras/tugas-c.patch
git diff                                   # baca perubahan
black --check . && flake8 . && python -m unittest discover -s tests -v   # 7 test OK
git add . && git commit -m "Tugas C: tambah average_order_value dan unit test" && git push origin main
```
**[S9]** 7 test lulus (lokal) dan log step *Unit tests* di Actions memuat tiga test `average_order_value`.
Rata-rata acuan: 351.000 / 8 = **43.875**.

### Langkah 7 — Tugas D: rollback
Syarat: minimal dua deployment sukses (sudah terpenuhi).
1. Catat state sekarang dari Summary run terakhir: `current` dan `previous`.
2. **Actions → Rollback-DAG → Run workflow** (branch `main`).
3. **[S10]** log step *Prepare target volume* (blok `SEBELUM rollback`) dan halaman *Summary* (`current` dan `previous`
   sudah bertukar). Ini bukti bahwa `current` kembali ke release sebelumnya.

Versi lokal (jika Docker terpasang): `docker compose exec target bash scripts/rollback.sh` lalu
`docker compose exec target readlink -f /opt/data-cluster/current`.

### Langkah 8 — Keterlacakan Git (Praktik 10–11)
```bash
git log --oneline --decorate -10        # [S11]
git diff HEAD~1 HEAD
git switch -c feature/update-summary
# ubah README (satu baris) lalu:
git add . && git commit -m "Update summary feature" && git push -u origin feature/update-summary
```
Amati: push ke branch fitur **tidak** memicu workflow. Buat Pull Request ke `main` lalu merge **[S12]**; pipeline berjalan setelah merge.

## 4. Batasan yang perlu disebut di laporan

- Riwayat release disimpan di **GitHub Actions cache**. Cache dihapus GitHub bila tidak diakses selama 7 hari, sehingga
  `current`/`previous` bisa hilang. Itu hanya batasan praktikum; di server nyata, riwayat release ada di volume/disk target.
- Target deployment berupa container sementara di runner. Praktikum membuktikan alur *Git → validasi → deploy → verifikasi → rollback*,
  bukan menjalankan DAG pada platform orkestrasi sungguhan (DAG pada proyek ini netral-platform).
- Pada `ci-cd.yml` baris `environment: practicum` dari modul asli dihapus karena tidak diperlukan tanpa aturan persetujuan.

## 5. Troubleshooting khusus Docker

| Gejala | Penyebab / solusi |
|---|---|
| Job deploy gagal di *Deploy release*: `Permission denied` | Pastikan `docker run` memakai `--user "$(id -u):$(id -g)"` seperti pada workflow |
| Rollback: "Riwayat release tidak ditemukan" | Belum ada deployment sukses, atau cache kedaluwarsa. Jalankan deploy (push ke `main`) dulu |
| Rollback: "Release sebelumnya tidak ditemukan" | Baru satu deployment. Lakukan satu deployment lagi |
| `docker compose exec`: `set: -: invalid option` | Script berakhiran baris CRLF (Windows). `.gitattributes` sudah memaksa LF; jalankan `git add --renormalize .` |
| `docker compose exec`: nama container tidak ditemukan | Jalankan `docker compose up -d --build` lebih dulu |
| Flake8 tidak melapor `unused_variable` | F841 hanya berlaku untuk variabel lokal; letakkan di dalam fungsi (di level modul hasilnya tidak andal) |
| Deploy *Skipped* padahal validate hijau | Push bukan ke `main` |
