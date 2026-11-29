-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Nov 03, 2026 at 04:11 PM
-- Server version: 8.4.3
-- PHP Version: 8.3.26

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `db_debugtik`
--

-- --------------------------------------------------------

--
-- Table structure for table `api_tokens`
--

CREATE TABLE `api_tokens` (
  `id` bigint UNSIGNED NOT NULL,
  `tokenable_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint UNSIGNED NOT NULL,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` char(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '*',
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `attachments`
--

CREATE TABLE `attachments` (
  `id` bigint UNSIGNED NOT NULL,
  `attachable_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `attachable_id` bigint UNSIGNED NOT NULL,
  `nama_file` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `path` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `mime_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `ukuran` int UNSIGNED NOT NULL,
  `disk` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'public',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `attachments`
--

INSERT INTO `attachments` (`id`, `attachable_type`, `attachable_id`, `nama_file`, `path`, `mime_type`, `ukuran`, `disk`, `created_at`, `updated_at`) VALUES
(1, 'App\\Models\\MateriBelajar', 5, '20260930_083948_e89b5b8b_MINGGU_6_-_BKPM-TIF40706_-_Workshop_Sistem_Informasi_Web_Framework.pdf', 'attachments/materi/5/906KMWRZhFmzYK0xaZLxp6JP0sGQTWqgA12hxP4T.pdf', 'application/pdf', 396278, 'public', '2026-09-30 11:21:26', '2026-09-30 11:21:26'),
(2, 'App\\Models\\MateriBelajar', 8, 'ACARA7_A_E41250069_MADENTRA GILARDINO FIRMANSYAH - Copy.docx', 'attachments/materi/8/FyubWwBH611pE1OTn1cKYFIemjDXlypCRxTs7r7K.docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 2809027, 'public', '2026-10-31 05:47:25', '2026-10-31 05:47:25'),
(3, 'App\\Models\\MateriBelajar', 8, 'ACARA7_A_E41250069_MADENTRA GILARDINO FIRMANSYAH - Copy (2).docx', 'attachments/materi/8/cTO5GVvYDDgQAD53f4jA6r0DgJ03bOLWApFkI6dj.docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 10173579, 'public', '2026-10-31 05:47:25', '2026-10-31 05:47:25'),
(4, 'App\\Models\\MateriBelajar', 8, '20261026_213122_6857c0d1_BKPM_Minggu_10_Workshop_Pengembangan_Website.pdf', 'attachments/materi/8/dW7sjlE96vxmn69cZjOXou1QcU8T08l5qHduKz8S.pdf', 'application/pdf', 397007, 'public', '2026-10-31 05:47:25', '2026-10-31 05:47:25');

-- --------------------------------------------------------

--
-- Table structure for table `gurus`
--

CREATE TABLE `gurus` (
  `id` bigint UNSIGNED NOT NULL,
  `nip` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `password` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` enum('teacher','lab_admin') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `sekolah` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `foto_profil` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `tahun_ajaran` char(9) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '2024/2025',
  `semester` enum('Ganjil','Genap') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Ganjil',
  `mata_pelajaran` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Teknologi Informasi & Komunikasi',
  `no_hp` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `last_login` timestamp NULL DEFAULT NULL,
  `remember_token` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `gurus`
--

INSERT INTO `gurus` (`id`, `nip`, `name`, `email`, `password`, `role`, `sekolah`, `foto_profil`, `tahun_ajaran`, `semester`, `mata_pelajaran`, `no_hp`, `active`, `last_login`, `remember_token`, `created_at`, `updated_at`) VALUES
(1, '198512051234567890', 'Siti Nurhaliza', 'siti.nurhaliza@sekolah.sch.id', '$2y$12$qG5iSIzz9bNwW.vmJnm4ROV/HmbYkJ2O1EmXEywJPR9PxmpvGbhv2', 'teacher', 'SMAN 1 Kencong', 'profil/guru/2fWjmiWXMk7uo4WIIH4I3SxLkY10LwHRjhMyuMZr.jpg', '2024/2025', 'Ganjil', 'Informatika', NULL, 1, NULL, '4rMx7B4BpYtgZmlBRxrz7AmgM3aByznE3E4EfJQubA1N03KKIllbvSFGWdHI', '2026-09-23 05:26:02', '2026-10-31 21:04:42'),
(2, '198703151098765432', 'Ahmad Hidayat', 'ahmad.hidayat@sekolah.sch.id', '$2y$12$M6w4giAMoun0MvNMvhzNGOoJbJKCG/TzC7ntq9WWlaK7xZLPPCNVa', 'lab_admin', 'SMAN 1 Jakarta Pusat', NULL, '2024/2025', 'Ganjil', 'Teknologi Informasi & Komunikasi', NULL, 1, NULL, NULL, '2026-09-23 05:26:03', '2026-09-23 05:26:03');

-- --------------------------------------------------------

--
-- Table structure for table `kuis_settings`
--

CREATE TABLE `kuis_settings` (
  `id` bigint UNSIGNED NOT NULL,
  `guru_id` bigint UNSIGNED DEFAULT NULL,
  `nama_kuis` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `deskripsi` text COLLATE utf8mb4_unicode_ci,
  `materi_id` bigint UNSIGNED DEFAULT NULL,
  `id_kuis` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Kode unik kuis, contoh: KUIS-HTML-2024',
  `waktu_per_soal` smallint UNSIGNED NOT NULL DEFAULT '30' COMMENT 'Nilai numerik waktu per soal',
  `satuan_waktu` enum('detik','menit','jam') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'detik',
  `kkm` tinyint UNSIGNED NOT NULL DEFAULT '70' COMMENT 'Persentase minimum jawaban benar untuk lulus, 0-100',
  `status` enum('draft','published') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'draft',
  `published_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `kuis_settings`
--

INSERT INTO `kuis_settings` (`id`, `guru_id`, `nama_kuis`, `deskripsi`, `materi_id`, `id_kuis`, `waktu_per_soal`, `satuan_waktu`, `kkm`, `status`, `published_at`, `created_at`, `updated_at`) VALUES
(3, 1, 'HTML', NULL, NULL, 'KUIS-HTML-001', 30, 'detik', 85, 'published', '2026-11-02 23:23:31', '2026-10-31 02:31:20', '2026-11-02 23:23:31'),
(4, 1, 'Ulangan hariannnn', NULL, NULL, 'KUIS-HTML-2026', 30, 'detik', 75, 'published', '2026-11-03 09:07:24', '2026-11-02 23:58:37', '2026-11-03 09:07:24');

-- --------------------------------------------------------

--
-- Table structure for table `kuis_tik`
--

CREATE TABLE `kuis_tik` (
  `id` bigint UNSIGNED NOT NULL,
  `materi_id` bigint UNSIGNED DEFAULT NULL,
  `kuis_settings_id` bigint UNSIGNED DEFAULT NULL,
  `id_soal` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `pertanyaan` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `tipe` enum('pilihan_ganda','multiple_answer','essay') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pilihan_ganda',
  `opsi_jawaban` json DEFAULT NULL,
  `kunci_jawaban` json NOT NULL,
  `penjelasan_opsi` json DEFAULT NULL,
  `poin` smallint UNSIGNED NOT NULL DEFAULT '25',
  `waktu` smallint UNSIGNED DEFAULT NULL,
  `urutan` smallint UNSIGNED NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `kuis_tik`
--

INSERT INTO `kuis_tik` (`id`, `materi_id`, `kuis_settings_id`, `id_soal`, `pertanyaan`, `tipe`, `opsi_jawaban`, `kunci_jawaban`, `penjelasan_opsi`, `poin`, `waktu`, `urutan`, `created_at`, `updated_at`) VALUES
(8, NULL, 3, 'KUIS-HTML-001-01', 'alo', 'pilihan_ganda', '[\"cob\", \"cob\", \"C\", \"d\"]', '[\"d\"]', '[null, null, null, null]', 17, NULL, 1, '2026-10-31 19:47:24', '2026-10-31 23:13:55'),
(9, NULL, 3, 'KUIS-HTML-001-02', 'aloa', 'pilihan_ganda', '[\"A\", \"A\", \"CD\", \"CA\"]', '[\"A\"]', '[null, null, null, null]', 5, 15, 2, '2026-10-31 21:36:24', '2026-10-31 23:12:44'),
(10, NULL, 3, 'KUIS-HTML-001-03', 'haloo', 'multiple_answer', '[\"A\", \"A\", \"b\", \"F\"]', '[\"A\", \"F\"]', '[null, null, null, null]', 10, 30, 3, '2026-10-31 22:00:39', '2026-10-31 23:26:18'),
(11, NULL, 3, 'KUIS-HTML-001-04', 'maden', 'pilihan_ganda', '[\"baik\", \"baik\", \"manis\", \"lucu\"]', '[\"lucu\"]', '[null, null, null, null]', 10, 11, 4, '2026-10-31 22:58:09', '2026-10-31 23:02:17'),
(12, NULL, 3, 'KUIS-HTML-001-05', 'mad', 'pilihan_ganda', '[\"A\", \"cob\", \"C\", \"A\"]', '[\"A\"]', '[null, null, null, null]', 10, 30, 5, '2026-10-31 23:01:29', '2026-10-31 23:02:24'),
(13, NULL, 4, 'KUIS-HTML-2026-01', 'coba', 'pilihan_ganda', '[\"SUATU ATURAN UNTUK MENYIMPAN\", \"sasa\", \"va\", \"asas\", \"asda\"]', '[\"SUATU ATURAN UNTUK MENYIMPAN\"]', '[null, null, null, null, null]', 25, 30, 1, '2026-11-03 09:07:20', '2026-11-03 09:07:20');

-- --------------------------------------------------------

--
-- Table structure for table `lab_praktik`
--

CREATE TABLE `lab_praktik` (
  `id` bigint UNSIGNED NOT NULL,
  `materi_id` bigint UNSIGNED NOT NULL,
  `id_lab` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `deskripsi_kasus` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `kode_soal_awal` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `bug_target` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `solusi_fix` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `tingkat_kesulitan` enum('mudah','sedang','sulit') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'mudah',
  `poin_max` smallint UNSIGNED NOT NULL DEFAULT '100',
  `test_cases` json DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `materi_belajar`
--

CREATE TABLE `materi_belajar` (
  `id` bigint UNSIGNED NOT NULL,
  `id_materi` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `guru_id` bigint UNSIGNED NOT NULL,
  `judul` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `deskripsi` text COLLATE utf8mb4_unicode_ci,
  `kategori` enum('HTML Dasar','CSS Dasar','JS Dasar','Web Responsif') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `level` enum('Pemula','Menengah','Lanjutan') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Pemula',
  `konten` text COLLATE utf8mb4_unicode_ci,
  `estimasi_waktu` smallint UNSIGNED NOT NULL DEFAULT '45',
  `tingkat_kesulitan` tinyint UNSIGNED NOT NULL DEFAULT '1',
  `published` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `materi_belajar`
--

INSERT INTO `materi_belajar` (`id`, `id_materi`, `guru_id`, `judul`, `deskripsi`, `kategori`, `level`, `konten`, `estimasi_waktu`, `tingkat_kesulitan`, `published`, `created_at`, `updated_at`) VALUES
(8, 'BKMP-10', 1, 'PHP Backend', NULL, 'HTML Dasar', 'Pemula', NULL, 45, 1, 1, '2026-10-31 05:47:15', '2026-10-31 05:47:15');

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

CREATE TABLE `migrations` (
  `id` int UNSIGNED NOT NULL,
  `migration` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` smallint UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_09_23_095618_create_gurus_table', 1),
(5, '2026_09_23_095647_create_materi_belajar_table', 1),
(6, '2026_09_23_095649_create_progress_belajar_table', 1),
(7, '2026_09_23_102728_add_extra_columns_to_progress_belajar', 1),
(8, '2026_09_23_121332_create_kuis_tik_table', 1),
(9, '2026_09_23_121332_create_lab_praktik_table', 1),
(10, '0000_00_00_000000_create_sessions_table', 2),
(11, '2026_09_29_032531_add_penjelasan_opsi_to_kuis_tik_table', 3),
(12, '2026_09_29_033818_change_kunci_jawaban_to_json_in_kuis_tik', 4),
(13, '2026_09_29_153917_create_kuis_settings_table', 5),
(14, '2026_09_30_023334_create_attachments_table', 6),
(15, '2026_09_30_032109_add_status_to_kuis_settings_table', 7),
(16, '2026_09_30_065120_create_api_tokens_table', 8),
(17, '2026_09_30_065441_add_profile_fields_to_users_table', 8),
(18, '2026_09_30_095025_add_profile_fields_to_gurus_table', 9),
(19, '2026_09_30_152912_make_deskripsi_nullable_in_materi_belajar', 10),
(20, '2026_09_30_181623_drop_unused_laravel_tables', 10),
(21, '2026_10_31_084421_refactor_kuis_standalone', 11),
(22, '2026_10_31_084700_add_kuis_settings_id_to_kuis_tik', 12),
(23, '2026_10_31_092530_add_waktu_to_kuis_tik_table', 13),
(24, '2026_11_01_060050_make_waktu_nullable_in_kuis_tik', 14),
(25, '2026_11_01_065410_create_password_reset_tokens_table', 15),
(26, '2026_11_01_065540_cleanup_progress_belajar_table', 16);

-- --------------------------------------------------------

--
-- Table structure for table `password_reset_tokens`
--

CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `progress_belajar`
--

CREATE TABLE `progress_belajar` (
  `id` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `materi_id` bigint UNSIGNED NOT NULL,
  `status` enum('belum_mulai','sedang_belajar','selesai') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'belum_mulai',
  `status_selesai` tinyint(1) NOT NULL DEFAULT '0',
  `persentase_selesai` tinyint UNSIGNED NOT NULL DEFAULT '0',
  `nilai_kuis` tinyint UNSIGNED DEFAULT NULL,
  `nilai_lab` tinyint UNSIGNED DEFAULT NULL,
  `nilai_akhir` tinyint UNSIGNED DEFAULT NULL,
  `mulai_belajar` timestamp NULL DEFAULT NULL,
  `selesai_belajar` timestamp NULL DEFAULT NULL,
  `catatan` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `id` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `payload` mediumtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`id`, `user_id`, `ip_address`, `user_agent`, `payload`, `last_activity`) VALUES
('vJZZklvbJpTzIVAkOSI4P9OjAHcxKIsGhf0j5Vbo', 1, '127.0.0.1', 'Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.9444', 'eyJfdG9rZW4iOiI3VHd1c3ltcW9uSDkyZHhpcHBJbVV6WkMzcU51Yk9adUlzVE1ZVXdCIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEyNy4wLjAuMTo4MDAxXC9rZWxvbGEtbWF0ZXJpIiwicm91dGUiOiJrZWxvbGEubWF0ZXJpLmluZGV4In0sIl9mbGFzaCI6eyJvbGQiOlsiX29sZF9pbnB1dCIsImVycm9ycyJdLCJuZXciOltdfSwibG9naW5fZ3VydV81OWJhMzZhZGRjMmIyZjk0MDE1ODBmMDE0YzdmNThlYTRlMzA5ODlkIjoxLCJfb2xkX2lucHV0Ijp7ImRlc2tyaXBzaSI6IlRlc3RpbmcgUE9TVCIsImVzdGltYXNpX3dha3R1IjoiMjQwIiwibGV2ZWwiOiI0IiwianVkdWwiOiJQSFAgQmFja2VuZCBUZXN0IiwiX3Rva2VuIjoiN1R3dXN5bXFvbkg5MmR4aXBwSW1VelpDM3FOdWJPWnVJc1RNWVV3QiJ9LCJlcnJvcnMiOnsiZGVmYXVsdCI6eyJmb3JtYXQiOiI6bWVzc2FnZSIsIm1lc3NhZ2VzIjp7ImlkX21hdGVyaSI6WyJUaGUgaWQgbWF0ZXJpIGZpZWxkIGlzIHJlcXVpcmVkLiJdLCJrYXRlZ29yaSI6WyJUaGUga2F0ZWdvcmkgZmllbGQgaXMgcmVxdWlyZWQuIl0sImxldmVsIjpbIlRoZSBzZWxlY3RlZCBsZXZlbCBpcyBpbnZhbGlkLiJdLCJrb250ZW4iOlsiVGhlIGtvbnRlbiBmaWVsZCBpcyByZXF1aXJlZC4iXX19fX0=', 1790167978),
('YEtOtsmEt6IFmgyojBi4QyoC8gUUGBwBglBxp50E', NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36', 'eyJfdG9rZW4iOiJLUzRMTFNaekJpSUJ3Rk15TXpBRlhJNVlVWkhnbXBMOHJabEFYcFZDIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cL3ZhbGlkaXR5LWNvbnRhY3RpbmctdGFsZW50ZWQtc3RhcnNtZXJjaGFudC50cnljbG91ZGZsYXJlLmNvbVwvbG9naW4iLCJyb3V0ZSI6ImxvZ2luIn0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1793154116);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` bigint UNSIGNED NOT NULL,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `kelas` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `no_hp` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `foto_profil` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `last_login` timestamp NULL DEFAULT NULL,
  `email` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `remember_token` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `api_tokens`
--
ALTER TABLE `api_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `api_tokens_token_unique` (`token`),
  ADD KEY `api_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`);

--
-- Indexes for table `attachments`
--
ALTER TABLE `attachments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `attachments_attachable_type_attachable_id_index` (`attachable_type`,`attachable_id`);

--
-- Indexes for table `gurus`
--
ALTER TABLE `gurus`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `gurus_nip_unique` (`nip`),
  ADD UNIQUE KEY `gurus_email_unique` (`email`);

--
-- Indexes for table `kuis_settings`
--
ALTER TABLE `kuis_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `kuis_settings_id_kuis_unique` (`id_kuis`),
  ADD KEY `kuis_settings_materi_id_foreign` (`materi_id`),
  ADD KEY `kuis_settings_guru_id_foreign` (`guru_id`);

--
-- Indexes for table `kuis_tik`
--
ALTER TABLE `kuis_tik`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `kuis_tik_id_soal_unique` (`id_soal`),
  ADD KEY `kuis_tik_materi_id_foreign` (`materi_id`),
  ADD KEY `kuis_tik_kuis_settings_id_foreign` (`kuis_settings_id`);

--
-- Indexes for table `lab_praktik`
--
ALTER TABLE `lab_praktik`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `lab_praktik_id_lab_unique` (`id_lab`),
  ADD KEY `lab_praktik_materi_id_foreign` (`materi_id`);

--
-- Indexes for table `materi_belajar`
--
ALTER TABLE `materi_belajar`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `materi_belajar_id_materi_unique` (`id_materi`),
  ADD KEY `materi_belajar_guru_id_foreign` (`guru_id`);

--
-- Indexes for table `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `password_reset_tokens`
--
ALTER TABLE `password_reset_tokens`
  ADD PRIMARY KEY (`email`);

--
-- Indexes for table `progress_belajar`
--
ALTER TABLE `progress_belajar`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `progress_belajar_user_id_materi_id_unique` (`user_id`,`materi_id`),
  ADD KEY `progress_belajar_materi_id_foreign` (`materi_id`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sessions_user_id_index` (`user_id`),
  ADD KEY `sessions_last_activity_index` (`last_activity`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `users_email_unique` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `api_tokens`
--
ALTER TABLE `api_tokens`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `attachments`
--
ALTER TABLE `attachments`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `gurus`
--
ALTER TABLE `gurus`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `kuis_settings`
--
ALTER TABLE `kuis_settings`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `kuis_tik`
--
ALTER TABLE `kuis_tik`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `lab_praktik`
--
ALTER TABLE `lab_praktik`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `materi_belajar`
--
ALTER TABLE `materi_belajar`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `progress_belajar`
--
ALTER TABLE `progress_belajar`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `kuis_settings`
--
ALTER TABLE `kuis_settings`
  ADD CONSTRAINT `kuis_settings_guru_id_foreign` FOREIGN KEY (`guru_id`) REFERENCES `gurus` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kuis_settings_materi_id_foreign` FOREIGN KEY (`materi_id`) REFERENCES `materi_belajar` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `kuis_tik`
--
ALTER TABLE `kuis_tik`
  ADD CONSTRAINT `kuis_tik_kuis_settings_id_foreign` FOREIGN KEY (`kuis_settings_id`) REFERENCES `kuis_settings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kuis_tik_materi_id_foreign` FOREIGN KEY (`materi_id`) REFERENCES `materi_belajar` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lab_praktik`
--
ALTER TABLE `lab_praktik`
  ADD CONSTRAINT `lab_praktik_materi_id_foreign` FOREIGN KEY (`materi_id`) REFERENCES `materi_belajar` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `materi_belajar`
--
ALTER TABLE `materi_belajar`
  ADD CONSTRAINT `materi_belajar_guru_id_foreign` FOREIGN KEY (`guru_id`) REFERENCES `gurus` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `progress_belajar`
--
ALTER TABLE `progress_belajar`
  ADD CONSTRAINT `progress_belajar_materi_id_foreign` FOREIGN KEY (`materi_id`) REFERENCES `materi_belajar` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `progress_belajar_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
