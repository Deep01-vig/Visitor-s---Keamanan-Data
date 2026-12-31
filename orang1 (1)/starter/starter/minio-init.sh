#!/bin/sh
# Menyiapkan zona rilis: bucket per mitra (read-only untuk mitra), bucket backup (hanya akun backup).
set -e

mc alias set lokal http://minio:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
mc mb --ignore-existing lokal/"$BUCKET_RILIS"
mc mb --ignore-existing lokal/backup
mc anonymous set none lokal/"$BUCKET_RILIS"      # TIDAK publik
mc anonymous set none lokal/backup
mc version enable lokal/backup                     # versioning: lindungi backup dari penimpaan

cat > /tmp/mitra.json <<JSON
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetBucketLocation",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::$BUCKET_RILIS"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject"
      ],
      "Resource": [
        "arn:aws:s3:::$BUCKET_RILIS/*"
      ]
    }
  ]
}
JSON

cat > /tmp/backup.json <<JSON
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:*"],
      "Resource": [
        "arn:aws:s3:::backup",
        "arn:aws:s3:::backup/*"
      ]
    }
  ]
}
JSON

# Buat user (abaikan jika sudah ada)
mc admin user add lokal "$MITRA_USER" "$MITRA_PASSWORD" || true
mc admin user add lokal "$BACKUP_USER" "$BACKUP_PASSWORD" || true

# Buat ulang / perbarui policy agar bersih
mc admin policy rm lokal mitra-baca || true
mc admin policy rm lokal backup-rw || true
mc admin policy create lokal mitra-baca /tmp/mitra.json
mc admin policy create lokal backup-rw /tmp/backup.json

# Pasang policy ke masing-masing user
mc admin policy attach lokal mitra-baca --user "$MITRA_USER"
mc admin policy attach lokal backup-rw --user "$BACKUP_USER"

echo "minio-init selesai: bucket $BUCKET_RILIS (mitra read-only) dan backup (versioned)."