# Starter Tugas Besar — Rilis Data Sintetis yang Aman

Lingkungan lab lokal (Docker Compose) untuk Tugas Besar Keamanan Data (CDK3CAB3). Starter ini sengaja
**belum aman sepenuhnya**: tugas tim Anda adalah memperkuatnya pada Fase 2 dan mendokumentasikan setiap keputusan.

## Arsitektur awal

```
            ┌───────────── zona_asli (internal, tanpa internet) ─────────────┐
            │  postgres (kd-zona-asli)  ← data asli tim, peran admin & analis │
            └──────────────┬──────────────────────────────────────────────────┘
                           │ (profile lab)                     (profile backup)
                     jupyter (kd-lab)                      pgdump → volume dumps
                           │                                         │
            ┌──────────── zona_rilis ─────────────┐   ┌── jalur_backup (internal) ──┐
            │  minio (kd-zona-rilis)               │   │ restic-backup / restore      │
            │   bucket rilis-mitra (mitra: baca)   │◄──┤  → bucket "backup" (versioned)│
            └──────────────────────────────────────┘   └──────────────────────────────┘
```

## Prasyarat

- Docker Desktop (Windows/macOS) atau Docker Engine + Compose v2 (Linux). Cek: `docker compose version`.
- RAM bebas ±4 GB bila profile `lab` dinyalakan. Port 9000, 9001, 8888 di localhost tidak dipakai aplikasi lain.

## Menjalankan

```bash
cp .env.example .env          # lalu GANTI semua nilai GANTI_...
docker compose up -d          # postgres + minio + minio-init
docker compose ps             # postgres & minio harus "healthy"; minio-init "exited (0)"
docker compose logs minio-init
```

Konsol MinIO: http://127.0.0.1:9001 (login root dari `.env`).

Lab Jupyter (opsional; boleh juga memakai Python/Colab sendiri untuk eksperimen *tanpa* data asli tim). Notebook kerangka: `notebooks/starter_tubes.ipynb`, data latihan: `notebooks/data_contoh/`.

```bash
docker compose --profile lab up -d
# buka http://127.0.0.1:8888 , token = JUPYTER_TOKEN
```

## Memuat data asli tim ke zona asli

1. Salin `data_asli_<Txx>_<domain>.csv` ke folder `data/` (folder ini di-*ignore* Git — **jangan pernah commit data asli**).
2. Buat tabel `asli.data_asli` sesuai kolom domain Anda (lihat kamus data di KAK), lalu:

```bash
docker compose exec postgres psql -U <PG_ADMIN_USER> -d <PG_DB> \
  -c "\copy asli.data_asli FROM '/data/data_asli_<Txx>_<domain>.csv' CSV HEADER"
```

## Backup & uji restore (wajib didemokan di Fase 2)

```bash
docker compose --profile backup run --rm pgdump          # dump masih POLOS di volume 'dumps' — apa risikonya?
docker compose --profile backup run --rm restic-backup   # repositori restic terenkripsi di MinIO
docker compose --profile backup run --rm restic-restore  # pulihkan snapshot terakhir ke backup/restore/
# uji: buat database baru lalu pg_restore dari backup/restore/dumps/*.dump, bandingkan jumlah baris & checksum
```

Catat RPO/RTO yang Anda klaim dan buktikan dengan uji restore (tangkapan layar + waktu).

## Rilis ke mitra

Unggah berkas sintetis ke bucket rilis, lalu berikan akses berbatas waktu (presigned URL) atau akun mitra:

```bash
set -a; . ./.env; set +a
docker run --rm --network tubes-kd_zona_rilis -v "$PWD/notebooks:/w" \
  -e U="$MINIO_ROOT_USER" -e P="$MINIO_ROOT_PASSWORD" --entrypoint sh minio/mc -c \
  'mc alias set l http://minio:9000 "$U" "$P" && mc cp /w/rilis_v1.csv l/rilis-mitra/ && mc share download --expire 24h l/rilis-mitra/rilis_v1.csv'
```

## Yang SENGAJA belum ada (bagian pekerjaan tim)

- Enkripsi data asli *at rest* (kolom atau volume) dan pengelolaan kunci.
- Log akses ke data asli dan ke bucket rilis (siapa mengunduh apa, kapan).
- Pemisahan rahasia: `.env` berisi kata sandi polos — tentukan cara yang lebih baik dan jelaskan.
- Kebijakan retensi rilis & pencabutan akses mitra (dibutuhkan saat insiden Pekan 13).
- Model generator (`*.pkl`) adalah **aset sensitif**: simpan di zona asli, jangan pernah di bucket rilis.

## Masalah umum

| Gejala | Penyebab / solusi |
|---|---|
| `minio-init` gagal "password too short" | kata sandi MinIO minimal 8 karakter |
| perubahan `init-db/` tidak berpengaruh | skrip init hanya jalan saat volume baru: `docker compose down -v` (menghapus data!) |
| port 9000 dipakai | ubah pemetaan port di `docker-compose.yml` (tetap `127.0.0.1:`) |
| Mac Apple Silicon lambat di `lab` | wajar saat pertama (unduh image & pip install); CTGAN cukup 100–300 epoch |
