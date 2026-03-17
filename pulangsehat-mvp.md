📄 Product Requirements Document (PRD) - PulangSehat MVP
========================================================

**Project Name:** PulangSehat (MVP)**Platform:** Mobile App (Android & iOS)**Target Release:** Proof of Concept (PoC) Phase (Klinik TelkoMedika)**Status:** Ready for Development

1\. Product Vision & Objective
------------------------------

**Visi:** Menjadi ekosistem _Home Care Management_ terdepan yang menjembatani fase kritis perawatan pasca-rawat inap antara pasien, keluarga, dan tenaga medis.**Objektif MVP:** Memvalidasi hipotesis utama bahwa digitalisasi resep obat secara otomatis (OCR) dan pemantauan jarak jauh oleh keluarga dapat meningkatkan tingkat kepatuhan minum obat (_medication adherence_) pada pasien pasca-rawat inap (Polifarmasi).

2\. Target Audience (User Roles)
--------------------------------

Sistem menggunakan _Dual-Mode Architecture_ dengan dua peran utama:

1.  **Patient (Pasien):** Fokus pada lansia atau pasien polifarmasi. Membutuhkan antarmuka yang sangat sederhana (_elderly-friendly_ / _Zero Cognitive Load_), tombol besar, kontras tinggi, dan minim input manual. Bertugas murni sebagai _Executor_.
    
2.  **Caregiver (Pengasuh/Keluarga):** Fokus pada _Sandwich Generation_ (Milenial/Gen Z) yang sibuk bekerja. Membutuhkan ketenangan pikiran (_peace of mind_) melalui pantauan _real-time_ dan notifikasi. Bertugas sebagai _Admin_ dan _Monitor_.
    

3\. Core Features (Scope of MVP)
--------------------------------

### Feature 1: AI-Powered Medical Digitization (Scan-to-Plan)

Mengotomatisasi pembuatan jadwal minum obat dengan mengekstrak data dari foto resep/etiket obat menggunakan AI _Vision_.

*   **User Story:** Sebagai Caregiver/Patient, saya ingin memfoto label obat sehingga jadwal pengingat digital dibuat secara otomatis tanpa harus mengetik manual.
    
*   **Requirements:**
    
    *   Akses kamera ponsel untuk memfoto dokumen resep.
        
    *   Integrasi AI Provider (OpenRouter/Gemini SDK) khusus terbatas pada proses OCR (_Optical Character Recognition_).
        
    *   Sistem harus mengekstrak parameter dasar: Nama Obat, Dosis, Frekuensi, dan Waktu/Instruksi Khusus.
        
    *   **Mandatory (Human-in-the-Loop):** Sistem WAJIB menampilkan layar validasi (UI _side-by-side_ antara foto asli dan ekstraksi data teks) sebelum jadwal disimpan secara final ke _database_ untuk menghindari risiko salah dosis.
        

### Feature 2: Family Sync & Real-Time Monitoring

Memungkinkan sinkronisasi akun pasien dan _caregiver_ untuk pemantauan kepatuhan minum obat secara langsung.

*   **User Story:** Sebagai Caregiver, saya ingin melihat status minum obat orang tua saya secara _real-time_ dan mendapat peringatan jika mereka lupa, agar saya bisa segera mengingatkan dari jarak jauh.
    
*   **Requirements:**
    
    *   Sistem _pairing_ akun menggunakan _6-digit Pairing Code_ (dengan masa kedaluwarsa).
        
    *   Dashboard _Caregiver_ menampilkan indikator warna status _Patient_ (pending/completed/skipped/missed).
        
    *   Implementasi WebSockets untuk pembaruan UI secara instan (hijau/merah) saat _Patient_ menekan tombol konfirmasi minum obat.
        
    *   **Alert System:** _Cron jobs_ di _backend_ mengecek jadwal. Jika obat terlewat >30 menit, sistem mengirimkan _Push Notification_ ke _Caregiver_.
        
    *   **Offline-First Local Alarm (CRUCIAL):** Sistem alarm pengingat di HP _Patient_ harus berjalan secara lokal. Alarm tetap wajib berbunyi tepat waktu meskipun HP lansia tidak memiliki koneksi internet/Wi-Fi. Sinkronisasi status ke _Caregiver_ dilakukan menyusul saat koneksi kembali _online_.
        

### Feature 3: Smart Medical Report (Objective Clinical Record)

Merekapitulasi riwayat kepatuhan pasien menjadi laporan objektif untuk dievaluasi oleh tenaga medis.

*   **User Story:** Sebagai Patient/Caregiver, saya ingin mengunduh laporan kepatuhan minum obat selama sebulan terakhir agar bisa saya tunjukkan ke dokter saat jadwal kontrol ulang tiba.
    
*   **Requirements:**
    
    *   Sistem mengagregasi data _ScheduleLog_ harian dan menampilkannya dalam bentuk persentase/grafik kepatuhan.
        
    *   Tombol "Export to PDF" untuk menghasilkan dokumen rapi berisi nama pasien, rentang waktu, persentase kepatuhan, dan daftar obat yang sering terlewat.
        
    *   Fitur untuk membagikan (_share_) file PDF tersebut via aplikasi pihak ketiga (WhatsApp, Email).
        
    *   **Check-Up Reminder:** Logika sistem otomatis yang memberikan notifikasi kepada _Caregiver_ apabila persediaan pil obat pasien tersisa untuk 3-5 hari ke depan, sebagai pengingat jadwal kontrol ulang ke Faskes/Klinik.
        

4\. Technical Architecture & Tech Stack
---------------------------------------

Sistem menggunakan arsitektur _Client-Server_ _Frugal_ dengan komunikasi REST API dan WebSocket.

**📱 Frontend (Mobile App)**

*   **Framework:** Flutter (Dart 3.9+)
    
*   **State Management:** Provider / Riverpod (Pilih yang paling efisien untuk _real-time state_)
    
*   **Real-time:** socket\_io\_client
    
*   **PDF Generation:** pdf + printing packages
    
*   **UI/UX:** Plus Jakarta Sans, Material Design 3, _Corner Radius_ 12-16px, Palet warna utama: #7E0B48 (Deep Magenta).
    

**⚙️ Backend (API Server)**

*   **Framework:** NestJS 11 (Node.js ≥22, TypeScript)
    
*   **Database:** PostgreSQL dengan Prisma ORM
    
*   **Caching:** Redis (untuk optimalisasi performa & _rate limiting_ ringan)
    
*   **Real-time Gateway:** Socket.IO
    
*   **Authentication:** JWT (_Cookie-based_ / _Bearer_) dengan _bcrypt encryption_
    
*   **Background Tasks:** @nestjs/schedule untuk pengecekan telat minum obat.
    
*   **AI Engine (Khusus MVP):** Ekstraksi teks melalui OpenRouter API atau Google Gemini API (Pilih model teringan/termurah untuk OCR teks).
    

5\. Security & Privacy Constraints
----------------------------------

*   **Enkripsi:** Kata sandi dan data sensitif dienkripsi (_bcrypt_). Transportasi data menggunakan _HTTPS/WSS_.
    
*   **Data Segregation:** Menerapkan prinsip _Privacy by Design_ untuk mematuhi regulasi rekam medis (mirip standar SATUSEHAT).
    
*   **Rate Limiting:** Dibatasi 200 _requests/minute_ di sisi _backend_ untuk mencegah penyalahgunaan API.
    
*   **Data Anonymization Readiness:** Skema _Database_ untuk log kepatuhan (Adherence Log) harus dirancang sejak awal agar mudah diagregasi dan dibersihkan dari Identitas Personal Pasien (PII). Hal ini disiapkan untuk kebutuhan _export_ monetisasi data B2B di masa depan.
    

6\. Out of Scope (Dilarang Dikerjakan di MVP)
---------------------------------------------

Sesuai kesepakatan strategi untuk menjaga fokus rilis PoC TelkoMedika, fitur-fitur kompleks berikut **TIDAK** akan dibangun pada fase MVP ini:

*   **TIDAK ADA** Context-Aware AI Chatbot / Konsultan Medis AI generatif.
    
*   **TIDAK ADA** Artikel Kesehatan / Lifestyle Insight (_Hyper-Personalized Content_).
    
*   **TIDAK ADA** Sistem Gamifikasi rumit (_Reading Streak_, _Leveling_).
    
*   **TIDAK ADA** Program Afiliasi atau Gateway Pembayaran (Midtrans/Xendit) karena MVP berjalan dengan skema B2C 100% Freemium.