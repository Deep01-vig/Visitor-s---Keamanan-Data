-- Zona asli: skema & peran awal. Dijalankan otomatis SEKALI saat volume pgdata pertama kali dibuat.
CREATE EXTENSION IF NOT EXISTS pgcrypto;   -- untuk enkripsi kolom (Fase 2)
CREATE SCHEMA IF NOT EXISTS asli;
REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- Peran analis: hanya membaca (dipakai notebook untuk melatih generator). Kata sandi diatur oleh 02-peran.sh.
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'analis') THEN CREATE ROLE analis LOGIN; END IF;
END $$;
GRANT USAGE ON SCHEMA asli TO analis;
ALTER DEFAULT PRIVILEGES IN SCHEMA asli GRANT SELECT ON TABLES TO analis;

-- Tabel log akses sederhana (TODO Fase 2: isi lewat trigger/aplikasi atau ganti dengan pgaudit)
CREATE TABLE IF NOT EXISTS asli.log_akses (
  id bigserial PRIMARY KEY, waktu timestamptz DEFAULT now(), pengguna text DEFAULT current_user, aksi text, catatan text);

-- TODO (Fase 2): buat tabel asli.data_asli sesuai kolom domain tim Anda lalu muat CSV dari /data:
--   \copy asli.data_asli FROM '/data/data_asli_Txx_<domain>.csv' CSV HEADER
-- TODO (Fase 2): enkripsi kolom identitas langsung (pgp_sym_encrypt) atau buang dari tabel kerja.
