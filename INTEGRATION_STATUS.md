# Status Integrasi Backend Laravel & Mobile Flutter (DebugTIK)

Dokumentasi status keterhubungan antara aplikasi mobile Flutter (`mobile-project-school`) dan backend Laravel (`SM3_DEBUGTIK_WEB`).

## 1. Daftar Endpoint API Aktif

### A. Autentikasi Siswa (Tabel `students`)
| Fitur | Method | Endpoint | Status Integrasi | Keterangan |
|---|---|---|---|---|
| Register Siswa | `POST` | `/api/student/auth/register` | ✅ Selesai | Mengembalikan `{ success, message, data: { user } }` (tidak mengembalikan token) |
| Login Siswa | `POST` | `/api/student/auth/login` | ✅ Selesai | Token Bearer dan data Student di dalam `data` & top-level |
| Profil Siswa | `GET` | `/api/student/auth/me` | ✅ Selesai | Mengembalikan `{ success, role, data: { ... } }` |
| Logout Siswa | `POST` | `/api/student/auth/logout` | ✅ Selesai | Revoke token aktif |
| Update Profil | `PUT` | `/api/student/auth/profile` | ✅ Selesai | Update nama, kelas, no_hp siswa |
| Foto Profil | `POST` | `/api/student/auth/profile/photo` | ✅ Selesai | Upload foto profil siswa (multipart/form-data) |
| Ganti Password | `PUT` | `/api/student/auth/password` | ✅ Selesai | Ganti password siswa dengan verifikasi password lama |

### B. Materi & Pembaca Modul
| Fitur | Method | Endpoint | Status Integrasi | Keterangan |
|---|---|---|---|---|
| Daftar Materi | `GET` | `/api/materi` | ✅ Selesai | Dilengkapi `pdf_url`, `lab` (ada & total), `progres` terisolasi per `user_id` + `user_type` |
| Detail Materi | `GET` | `/api/materi/{id}` | ✅ Selesai | WhereNumber constraint terpasang |
| View PDF | `GET` | `/api/materi/{materi}/pdf/{attachment}` | ✅ Selesai | Streaming inline PDF |
| Download PDF | `GET` | `/api/materi/{materi}/pdf/{attachment}/download` | ✅ Selesai | Streaming download PDF berizin `boleh_unduh` |
| Progres Baca | `GET` | `/api/materi/{materi}/progres-baca` | ✅ Selesai | Daftar progres baca tiap lampiran PDF |
| Update Progres | `PUT` | `/api/materi/{materi}/pdf/{attachment}/progres` | ✅ Selesai | Simpan halaman baca terakhir |

### C. Kuis & Lab Praktik
| Fitur | Method | Endpoint | Status Integrasi | Keterangan |
|---|---|---|---|---|
| Detail Kuis | `GET` | `/api/kuis/{materi}` | ✅ Selesai | Hanya kuis yang dipublish |
| Submit Kuis | `POST` | `/api/kuis/{materi}/submit` | ✅ Selesai | Evaluasi & simpan nilai ke `riwayat_nilai` & `progress_belajar` dengan `user_type` |
| Sesi Lab | `GET` | `/api/lab/{materi}` | ✅ Selesai | Model LabPraktik terhubung |
| Submit Lab | `POST` | `/api/lab/{materi}/submit` | ✅ Selesai | Evaluasi kode normalisasi whitespace & simpan progress dengan `user_type` |

---

## 2. Struktur Progres Belajar & Riwayat Nilai (`user_type`)

Tabel `progress_belajar` dan `riwayat_nilai` kini menggunakan arsitektur **Polymorphic**:
- Kolom `user_type` menyimpan model class (`App\Models\Student` untuk siswa mobile atau `App\Models\User` untuk user web).
- Kolom `user_id` menyimpan ID dari model tersebut.
- Unique index pada `progress_belajar` adalah gabungan `['user_id', 'user_type', 'materi_id']`. Hal ini menjamin progres antara siswa mobile (Student ID: 1) dan akun user web (User ID: 1) tidak akan pernah tertukar atau saling menimpa.

---

## 3. Checklist Integrasi Mobile Flutter

- [x] **Base URL Dinamis:** Default mengarah ke API hosting `https://debugtik.my.id/api`; untuk development lokal gunakan `--dart-define=API_BASE_URL=...`.
- [x] **Timeout & Error Handling:** `ApiService` dilengkapi timeout 15 detik, menangkap `SocketException` & `TimeoutException` menjadi `ApiException` berbahasa Indonesia.
- [x] **Global 401 Handler:** Redirect otomatis ke `LoginPage` via `navigatorKey` global dengan membersihkan token lokal via `AuthService.clearLocalSession()` dan flag pencegah recursive redirect loop.
- [x] **No Fake Offline Mode:** Login offline palsu dinonaktifkan (`allowAnyOfflineLogin = false`), fallback submit offline dihilangkan agar data tidak palsu.
- [x] **Lab Integration:** Model `LabSession` & `LabSubmitResult` diimplementasikan dengan null-safety di `lib/models/lab.dart` & `lib/pages/lab_test_page.dart`.
- [x] **LearningModule Parsing:** Menerima `pdf_url`, `labCount`, `progressPercent`, dan `isCompleted` langsung dari API.
- [x] **Profile & Progress:** `ProfileService.getProfile()` membaca `GET /student/auth/me` dan `getProgress()` membaca `GET /materi`.
- [x] **Ganti Password Siswa:** `AuthService.changePassword()` memanggil `PUT /student/auth/password`.
- [x] **Permissions:** `AndroidManifest.xml` menyertakan `android.permission.INTERNET` dan `usesCleartextTraffic="true"` untuk testing local.
