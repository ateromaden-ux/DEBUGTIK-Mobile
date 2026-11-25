import 'package:flutter/material.dart';

import '../models/code_line.dart';
import '../models/quiz.dart';
import '../theme/app_colors.dart';

/// Data dummy kuis. Sama seperti data lain di project ini — widget/halaman
/// hanya bergantung pada model QuizModule/QuizQuestion, jadi file ini
/// gampang diganti hasil fetch API nanti.
final List<QuizModule> kQuizModules = [
  // ---------------- Kuis 01: HTML Dasar (selesai, nilai bagus) ----------------
  QuizModule(
    materiId: '1',
    idKuis: 'KS-001',
    title: 'Kuis Modul 01: HTML Dasar',
    category: 'html',
    accentColor: AppColors.orange500,
    status: QuizStatus.completed,
    score: 95,
    correctCount: 4,
    totalQuestions: 4,
    estimatedMinutes: 5,
    kkmPercent: 75,
    topicLabel: 'Cakupan Tag Sintaks:',
    topicChips: const ['<h1>', '<p>', '<button>', '<a>'],
    topicNote: '& Tag Penutup Berpasangan',
    questions: [
      QuizQuestion(
        id: 1,
        prompt: 'Tag HTML manakah yang digunakan untuk membuat heading paling besar?',
        options: const ['<h6>', '<h1>', '<head>', '<title>'],
        correctIndex: 1,
        explanation: '<h1> adalah tag heading dengan ukuran terbesar (h1 s/d h6, makin besar angka makin kecil ukurannya).',
        poin: 25,
      ),
      QuizQuestion(
        id: 2,
        prompt: 'Manakah penulisan tag paragraf yang benar dan sudah tertutup?',
        codeFilename: 'index.html',
        codeSnippet: const [CodeLine(number: '1', text: '<p>Halo Dunia')],
        options: const [
          '<p>Halo Dunia',
          '<p>Halo Dunia</p>',
          '<p>Halo Dunia<p/>',
          '<paragraph>Halo Dunia</paragraph>',
        ],
        correctIndex: 1,
        explanation: 'Tag pembuka <p> harus punya pasangan tag penutup </p> agar struktur HTML valid.',
        poin: 25,
      ),
      QuizQuestion(
        id: 3,
        prompt: 'Atribut apa yang dipakai pada tag <a> untuk menentukan tujuan tautan?',
        options: const ['src', 'href', 'link', 'to'],
        correctIndex: 1,
        explanation:
            'Atribut href menentukan URL tujuan dari sebuah tautan <a>.',
        poin: 25,
      ),
      QuizQuestion(
        id: 4,
        prompt: 'Tag apa yang dipakai untuk menampilkan gambar di halaman web?',
        options: const ['<image>', '<picture>', '<img>', '<src>'],
        correctIndex: 2,
        explanation: 'Tag <img> dipakai untuk menampilkan gambar, dengan atribut src sebagai sumber gambarnya.',
        poin: 25,
      ),
    ],
  ),

  // ---------------- Kuis 02: CSS Dasar (belum dikerjakan, wajib) ----------------
  QuizModule(
    materiId: '2',
    idKuis: 'KS-002',
    title: 'Kuis Modul 02: CSS Dasar',
    category: 'css',
    accentColor: AppColors.sky500,
    status: QuizStatus.newChallenge,
    totalQuestions: 4,
    estimatedMinutes: 6,
    kkmPercent: 75,
    topicLabel: 'Target Analisis Debugging:',
    topicNote: "Selector class/id, warna heksadesimal, background-color, font-size, dan antisipasi typo sintaks CSS (misal 'collor').",
    questions: [
      QuizQuestion(
        id: 5,
        prompt: 'Properti CSS mana yang benar untuk mengubah warna teks?',
        codeFilename: 'style.css',
        codeSnippet: const [
          CodeLine(number: '1', text: 'h1 {'),
          CodeLine(
            number: '2',
            text: '    collor: red;',
            type: CodeLineType.error,
            spans: [
              CodeSpan(
                'collor',
                color: Color(0xFFFB7185),
                bold: true,
                underline: true,
              ),
              CodeSpan(': ', color: Colors.white),
              CodeSpan('red', color: Color(0xFFFDA4AF)),
              CodeSpan(';', color: Colors.white),
            ],
          ),
          CodeLine(number: '3', text: '}'),
        ],
        options: const ['collor', 'colour', 'color', 'text-colour'],
        correctIndex: 2,
        explanation: "Ejaan yang benar adalah 'color' (satu huruf 'l'), bukan 'collor' atau 'colour'.",
        poin: 25,
      ),
      QuizQuestion(
        id: 6,
        prompt:
            'Cara menulis warna heksadesimal biru murni yang benar adalah...',
        options: const ['#0000FF', '0000FF', 'blue-hex', '#BLUE'],
        correctIndex: 0,
        explanation: 'Warna heksadesimal di CSS selalu diawali tanda pagar (#), contoh #0000FF untuk biru murni.',
        poin: 25,
      ),
      QuizQuestion(
        id: 7,
        prompt: 'Properti untuk mengatur warna latar belakang suatu elemen adalah...',
        options: const ['color', 'background-color', 'bg-color', 'fill-color'],
        correctIndex: 1,
        explanation: 'background-color dipakai untuk mengatur warna latar belakang elemen HTML.',
        poin: 25,
      ),
      QuizQuestion(
        id: 8,
        prompt:
            'Selector CSS manakah yang menargetkan elemen dengan id="judul"?',
        options: const ['.judul', '#judul', '*judul', '@judul'],
        correctIndex: 1,
        explanation: 'Selector id di CSS diawali tanda pagar (#), sedangkan class diawali titik (.).',
        poin: 25,
      ),
    ],
  ),

  // ---------------- Kuis 03: JS Dasar (perlu peningkatan) ----------------
  QuizModule(
    materiId: '3',
    idKuis: 'KS-003',
    title: 'Kuis Modul 03: JavaScript Dasar',
    category: 'js',
    accentColor: AppColors.amber500,
    status: QuizStatus.needsImprovement,
    score: 82,
    correctCount: 3,
    totalQuestions: 4,
    estimatedMinutes: 8,
    kkmPercent: 75,
    topicLabel: 'Materi Eksekusi Runtime:',
    topicChips: const ['alert()', 'onclick event'],
    topicNote: 'fungsi sederhana, sanitasi string & penutup kurung',
    questions: [
      QuizQuestion(
        id: 9,
        prompt: 'Manakah kode JavaScript yang valid untuk menampilkan pesan pop-up?',
        codeFilename: 'script.js',
        codeSnippet: const [
          CodeLine(number: '1', text: 'alert("Halo;', type: CodeLineType.error),
        ],
        options: const [
          'alert("Halo);',
          'alert("Halo";',
          'alert("Halo");',
          'alert(Halo);',
        ],
        correctIndex: 2,
        explanation: 'String harus diapit tanda petik yang lengkap dan pemanggilan fungsi ditutup dengan kurung serta titik koma.',
        poin: 25,
      ),
      QuizQuestion(
        id: 10,
        prompt: 'Event apa yang dipicu saat tombol diklik?',
        options: const ['onchange', 'onclick', 'onhover', 'onsubmit'],
        correctIndex: 1,
        explanation: 'onclick adalah event handler yang dijalankan ketika elemen (mis. tombol) diklik pengguna.',
        poin: 25,
      ),
      QuizQuestion(
        id: 11,
        prompt: 'Bagaimana cara mendeklarasikan variabel di JavaScript modern?',
        options: const ['var x = 5', 'let x = 5', 'int x = 5', 'x := 5'],
        correctIndex: 1,
        explanation: "let (atau const) adalah cara deklarasi variabel yang disarankan di JavaScript modern.",
        poin: 25,
      ),
      QuizQuestion(
        id: 12,
        prompt: 'Apa hasil dari kode berikut: console.log(2 + "2")?',
        options: const ['4', '"22"', 'Error', 'undefined'],
        correctIndex: 1,
        explanation: 'JavaScript akan menggabungkan (concat) angka dan string menjadi string "22" karena salah satu operand berupa string.',
        poin: 25,
      ),
    ],
  ),

  // ── Kuis 04: REST API — Week 12 S-1 ──────────────────────────────────────
  QuizModule(
    materiId: '4',
    idKuis: 'KS-004',
    title: 'Kuis Week 12: HTTP GET, POST, PUT, DELETE',
    category: 'api',
    accentColor: AppColors.emerald500,
    status: QuizStatus.newChallenge,
    totalQuestions: 5,
    estimatedMinutes: 10,
    kkmPercent: 75,
    topicLabel: 'Dari kode ApiService project ini:',
    topicChips: const ['GET /materi', 'POST /auth/login', 'PUT profile', 'DELETE'],
    topicNote: 'HTTP Status Code & Bearer Token Header',
    questions: [
      // Soal 1 — GET
      QuizQuestion(
        id: 13,
        prompt: 'Di project DebugTIK, kode berikut dipakai untuk mengambil '
            'daftar modul di home_page.dart. Method HTTP apa yang dikirim ke server?',
        codeFilename: 'home_page.dart',
        codeSnippet: const [
          CodeLine(number: '1', text: 'final response = await ApiService.get('),
          CodeLine(number: '2', text: "  '/materi',"),
          CodeLine(number: '3', text: '  token: token,'),
          CodeLine(number: '4', text: ');'),
        ],
        options: const ['POST', 'PUT', 'GET', 'DELETE'],
        correctIndex: 2,
        explanation:
            'ApiService.get() mengirim HTTP GET ke endpoint /materi. '
            'GET dipakai untuk MENGAMBIL data dari server tanpa mengubah apapun. '
            'Di project ini dipakai di home_page.dart dan test_page.dart '
            'untuk load daftar materi.',
        poin: 20,
      ),

      // Soal 2 — POST login
      QuizQuestion(
        id: 14,
        prompt: 'Saat kamu tekan tombol "Masuk" di login_page.dart, '
            'auth_service.dart mengirim email & password ke server. '
            'Method HTTP apa yang digunakan?',
        codeFilename: 'auth_service.dart',
        codeSnippet: const [
          CodeLine(number: '1', text: 'final response = await ApiService.post('),
          CodeLine(number: '2', text: "  '/auth/login',"),
          CodeLine(number: '3', text: '  body: {'),
          CodeLine(number: '4', text: "    'email': email,"),
          CodeLine(number: '5', text: "    'password': password,"),
          CodeLine(number: '6', text: '  },'),
          CodeLine(number: '7', text: ');'),
        ],
        options: const ['GET', 'DELETE', 'PUT', 'POST'],
        correctIndex: 3,
        explanation:
            'POST dipakai untuk MENGIRIM/MEMBUAT data baru di server. '
            'Login dan register sama-sama POST karena keduanya mengirim data '
            'ke server untuk diproses. Body dikirim sebagai JSON '
            'lewat jsonEncode() di dalam ApiService.post().',
        poin: 20,
      ),

      // Soal 3 — PUT update profil
      QuizQuestion(
        id: 15,
        prompt: 'Siswa sudah login dan ingin mengubah nama & kelas di profilnya. '
            'ApiService di project ini sudah punya method put(). '
            'Method HTTP mana yang tepat untuk operasi ini?',
        options: const [
          'GET — karena cuma baca data profil',
          'POST — karena mengirim data ke server',
          'PUT — karena memperbarui data yang sudah ada',
          'DELETE — karena data lama dihapus dulu',
        ],
        correctIndex: 2,
        explanation:
            'PUT dipakai untuk UPDATE resource yang sudah ada di server. '
            'Di project ini ApiService.put() sudah siap dipakai '
            'untuk endpoint seperti /auth/profile. '
            'Bedanya dengan POST: POST membuat data baru, PUT memperbarui yang sudah ada.',
        poin: 20,
      ),

      // Soal 4 — Bearer Token di header
      QuizQuestion(
        id: 16,
        prompt: 'Saat logout, project mengirim request ke /auth/logout '
            'dengan parameter token. Di mana token ini dikirim ke server?',
        codeFilename: 'api_service.dart',
        codeSnippet: const [
          CodeLine(number: '1', text: "static Map<String, String> _headers("),
          CodeLine(number: '2', text: "    {String? token}) {"),
          CodeLine(number: '3', text: "  if (token != null) {"),
          CodeLine(
            number: '4',
            text: "    headers['Authorization'] = 'Bearer \$token';",
            spans: [
              CodeSpan(
                "    headers['Authorization'] = ",
                color: Color(0xFFE2E8F0),
              ),
              CodeSpan("'Bearer \$token'", color: Color(0xFF86EFAC), bold: true),
              CodeSpan(';', color: Color(0xFFE2E8F0)),
            ],
          ),
          CodeLine(number: '5', text: "  }"),
          CodeLine(number: '6', text: "}"),
        ],
        options: const [
          'Di URL sebagai query parameter: /logout?token=abc',
          'Di body request bersamaan dengan data lain',
          'Di header Authorization sebagai Bearer token',
          'Di cookie browser secara otomatis',
        ],
        correctIndex: 2,
        explanation:
            'Token dikirim di HTTP header "Authorization: Bearer <token>". '
            'Ini standar REST API untuk autentikasi. '
            'ApiService._headers() otomatis menambahkan header ini '
            'setiap kali parameter token tidak null.',
        poin: 20,
      ),

      // Soal 5 — HTTP Status Code
      QuizQuestion(
        id: 17,
        prompt: 'ApiService._parseResponse() menangani berbagai status code. '
            'Jika server mengembalikan 401, apa yang terjadi di auth_service.dart?',
        codeFilename: 'api_service.dart',
        codeSnippet: const [
          CodeLine(number: '1', text: 'if (statusCode == 401) {'),
          CodeLine(
            number: '2',
            text: "  message = body?['message']",
            spans: [
              CodeSpan('  message = ', color: Color(0xFFE2E8F0)),
              CodeSpan("body?['message']", color: Color(0xFFFDA4AF), bold: true),
            ],
          ),
          CodeLine(number: '3', text: "    ?? 'Unauthorized. Token tidak valid';"),
          CodeLine(number: '4', text: '}'),
        ],
        options: const [
          '200 — request berhasil, data dikembalikan',
          '401 — token tidak valid, user diminta login ulang',
          '404 — endpoint /auth/me tidak ditemukan di server',
          '500 — server Laravel sedang down',
        ],
        correctIndex: 1,
        explanation:
            '401 Unauthorized = token tidak valid atau sudah kedaluwarsa. '
            'Di auth_service.validateSession(), saat dapat 401, '
            'token lokal otomatis dihapus dan user diarahkan ke halaman login. '
            '200 = OK, 404 = Not Found, 500 = Server Error.',
        poin: 20,
      ),
    ],
  ),
];
