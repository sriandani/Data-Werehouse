-- ============================================================
-- MODUL 1 - SQL
-- Guided Exercise A, C, D dan Problem Challenge
-- Database: uadw_lab
-- Schema source: src
-- ============================================================

-- ============================================================
-- POINT 7 - MEMBUAT DATABASE DAN SCHEMA
-- Jalankan CREATE DATABASE satu kali dari koneksi PostgreSQL
-- Jika database sudah dibuat oleh dosen, lewati baris CREATE DATABASE.
-- ============================================================

CREATE DATABASE uadw_lab;

-- Setelah database dibuat, reconnect ke database uadw_lab.

CREATE SCHEMA IF NOT EXISTS src;

-- Cek schema src
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name = 'src';


-- ============================================================
-- SOURCE TABLES
-- Semua kolom dibuat longgar/TEXT karena source layer
-- mengutamakan ingestion dan preservation.
-- ============================================================

CREATE TABLE IF NOT EXISTS src.program_studi (
    kode_prodi TEXT,
    nama_prodi TEXT,
    fakultas TEXT,
    departemen TEXT,
    status TEXT
);

CREATE TABLE IF NOT EXISTS src.semester (
    semester_id TEXT,
    tahun_akademik TEXT,
    term TEXT,
    urutan_tahun TEXT,
    tanggal_mulai TEXT,
    tanggal_selesai TEXT
);

CREATE TABLE IF NOT EXISTS src.mahasiswa (
    nim TEXT,
    nama TEXT,
    jk_raw TEXT,
    tanggal_lahir_raw TEXT,
    kota_asal_raw TEXT,
    kode_prodi_raw TEXT,
    prodi_raw TEXT,
    angkatan TEXT,
    tanggal_masuk_raw TEXT,
    status_raw TEXT,
    email_kampus TEXT
);

CREATE TABLE IF NOT EXISTS src.dosen (
    nidn TEXT,
    nama_dosen TEXT,
    jk_raw TEXT,
    unit_prodi_raw TEXT,
    jabatan_akademik TEXT,
    tanggal_masuk_raw TEXT,
    status TEXT
);

CREATE TABLE IF NOT EXISTS src.mata_kuliah (
    kode_mk TEXT,
    nama_mk TEXT,
    kode_prodi TEXT,
    sks TEXT,
    semester_rekomendasi TEXT,
    kategori TEXT,
    aktif TEXT
);

-- Cek lima tabel source
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'src'
  AND table_name IN
      ('program_studi','semester','mahasiswa','dosen','mata_kuliah')
ORDER BY table_name;


-- ============================================================
-- POINT 9 - DATA INVENTORY
-- ============================================================

SELECT 'program_studi' AS tabel, COUNT(*) AS jumlah_baris
FROM src.program_studi
UNION ALL
SELECT 'semester', COUNT(*) FROM src.semester
UNION ALL
SELECT 'mahasiswa', COUNT(*) FROM src.mahasiswa
UNION ALL
SELECT 'dosen', COUNT(*) FROM src.dosen
UNION ALL
SELECT 'mata_kuliah', COUNT(*) FROM src.mata_kuliah;


-- Jumlah kolom setiap tabel
SELECT table_name, COUNT(*) AS jumlah_kolom
FROM information_schema.columns
WHERE table_schema = 'src'
  AND table_name IN
      ('program_studi','semester','mahasiswa','dosen','mata_kuliah')
GROUP BY table_name
ORDER BY table_name;


-- ============================================================
-- POINT 10 - EKSPLORASI AWAL
-- ============================================================

-- 10.1 Mahasiswa unik dan indikasi duplicate
SELECT
    COUNT(*) AS raw_rows,
    COUNT(DISTINCT nim) AS distinct_nim,
    COUNT(*) - COUNT(DISTINCT nim) AS excess_duplicate_rows
FROM src.mahasiswa;


-- 10.2 Daftar NIM yang muncul lebih dari satu kali
SELECT
    nim,
    COUNT(*) AS jumlah
FROM src.mahasiswa
GROUP BY nim
HAVING COUNT(*) > 1
ORDER BY jumlah DESC, nim;


-- 10.3 Missing kota asal
SELECT COUNT(*) AS missing_kota
FROM src.mahasiswa
WHERE TRIM(COALESCE(kota_asal_raw, '')) = '';


-- 10.4 Variasi label program studi
SELECT
    prodi_raw,
    COUNT(*) AS jumlah
FROM src.mahasiswa
GROUP BY prodi_raw
ORDER BY prodi_raw;


-- 10.5 Jumlah label prodi_raw yang berbeda
SELECT COUNT(DISTINCT prodi_raw) AS jumlah_label_prodi_raw
FROM src.mahasiswa;


-- 10.6 Rentang angkatan
SELECT
    MIN(CAST(angkatan AS INTEGER)) AS angkatan_terlama,
    MAX(CAST(angkatan AS INTEGER)) AS angkatan_terbaru
FROM src.mahasiswa;


-- 10.7 Variasi jenis kelamin raw
SELECT jk_raw, COUNT(*) AS jumlah
FROM src.mahasiswa
GROUP BY jk_raw
ORDER BY jk_raw;


-- 10.8 Variasi status mahasiswa
SELECT status_raw, COUNT(*) AS jumlah
FROM src.mahasiswa
GROUP BY status_raw
ORDER BY status_raw;


-- ============================================================
-- POINT 11 - PROBLEM CHALLENGE
-- ============================================================

-- 11.1 Jumlah baris masing-masing lima tabel
SELECT 'program_studi' AS tabel, COUNT(*) AS jumlah_baris
FROM src.program_studi
UNION ALL
SELECT 'semester', COUNT(*) FROM src.semester
UNION ALL
SELECT 'mahasiswa', COUNT(*) FROM src.mahasiswa
UNION ALL
SELECT 'dosen', COUNT(*) FROM src.dosen
UNION ALL
SELECT 'mata_kuliah', COUNT(*) FROM src.mata_kuliah;


-- 11.2 Jumlah NIM unik dan perbandingan dengan jumlah baris
SELECT
    COUNT(*) AS jumlah_baris,
    COUNT(DISTINCT nim) AS jumlah_nim_unik,
    COUNT(*) - COUNT(DISTINCT nim) AS excess_duplicate_rows
FROM src.mahasiswa;


-- 11.3 NIM yang duplicate
SELECT
    nim,
    COUNT(*) AS jumlah_kemunculan
FROM src.mahasiswa
GROUP BY nim
HAVING COUNT(*) > 1
ORDER BY nim;


-- 11.4 Rentang angkatan
SELECT
    MIN(CAST(angkatan AS INTEGER)) AS angkatan_min,
    MAX(CAST(angkatan AS INTEGER)) AS angkatan_max
FROM src.mahasiswa;


-- 11.5 Mahasiswa dengan kota_asal_raw kosong
SELECT COUNT(*) AS jumlah_kota_kosong
FROM src.mahasiswa
WHERE TRIM(COALESCE(kota_asal_raw, '')) = '';


-- 11.6 Jumlah label prodi_raw berbeda dan jumlah prodi canonical
SELECT COUNT(DISTINCT prodi_raw) AS label_prodi_raw
FROM src.mahasiswa;

SELECT COUNT(DISTINCT nama_prodi) AS program_studi_canonical
FROM src.program_studi;


-- 11.7 Contoh pola yang menunjukkan source belum siap
-- Pola 1: duplicate NIM
SELECT COUNT(*) - COUNT(DISTINCT nim) AS duplicate_excess
FROM src.mahasiswa;

-- Pola 2: kota asal kosong
SELECT COUNT(*) AS missing_kota
FROM src.mahasiswa
WHERE TRIM(COALESCE(kota_asal_raw, '')) = '';

-- Pola 3: variasi label program studi
SELECT COUNT(DISTINCT prodi_raw) AS variasi_label_prodi
FROM src.mahasiswa;

-- Pola tambahan: variasi label jenis kelamin
SELECT COUNT(DISTINCT jk_raw) AS variasi_label_jk
FROM src.mahasiswa;


-- ============================================================
-- 11.8 PENGELOMPOKAN DATA
-- ============================================================
-- Kelima file merupakan master/reference data pada tahap ini:
-- 1. program_studi -> master program studi
-- 2. semester -> master kalender/semester akademik
-- 3. mahasiswa -> master entitas mahasiswa
-- 4. dosen -> master entitas dosen
-- 5. mata_kuliah -> master mata kuliah
--
-- Belum terdapat tabel transaksi/fact karena lima file tersebut
-- tidak merepresentasikan kejadian transaksi seperti KRS,
-- pengambilan mata kuliah, nilai, presensi, atau pembayaran.


-- ============================================================
-- 11.9 CONTOH PERTANYAAN ANALITIK YANG BELUM BISA DIJAWAB
-- ============================================================
-- 1. Berapa jumlah mahasiswa yang mengambil mata kuliah tertentu
--    setiap semester?
--    Dataset tambahan: KRS/pengambilan mata kuliah.
--
-- 2. Berapa rata-rata nilai mahasiswa per mata kuliah dan semester?
--    Dataset tambahan: nilai akademik.
--
-- 3. Berapa tingkat kelulusan mahasiswa per angkatan dan prodi?
--    Dataset tambahan: riwayat kelulusan/wisuda.
--
-- 4. Mata kuliah apa yang paling banyak diambil atau memiliki
--    tingkat ketidaklulusan tinggi?
--    Dataset tambahan: KRS + nilai.
--
-- 5. Bagaimana tingkat kehadiran mahasiswa dan hubungannya dengan
--    nilai akademik?
--    Dataset tambahan: presensi perkuliahan + nilai.
