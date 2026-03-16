# 📚 PulangSehat API — Dokumen Integrasi Backend untuk Flutter

> **Versi:** Post-Cleanup MVP | **Base URL:** `http://<IP_SERVER>:8001` | **Build:** ✅ TypeScript 0 errors
>
> Dokumen ini mencakup **semua endpoint aktif** setelah pembersihan modul out-of-scope (consultation, articles, activity-tasks, dashboard).

---

## 📋 Daftar Isi

1. [Format Standar Request & Response](#1-format-standar)
2. [Autentikasi & Token Management](#2-autentikasi)
3. [Manajemen Obat & Jadwal](#3-obat--jadwal)
4. [Dashboard Pasien & Caregiver](#4-dashboard)
5. [Pairing Caregiver–Pasien](#5-pairing)
6. [Laporan Kepatuhan & Stok Obat](#6-laporan)
7. [Notifikasi](#7-notifikasi)
8. [Profil Pengguna](#8-profil)
9. [WebSocket (Real-time)](#9-websocket)
10. [Error Codes](#10-error-codes)
11. [Contoh Kode Dart Lengkap](#11-contoh-kode-dart)

---

## 1. Format Standar

### Request Headers (semua endpoint yang butuh auth)
```
Content-Type: application/json
Authorization: Bearer <accessToken>
```

### Response Sukses
```json
{
  "status": true,
  "statusCode": 200,
  "message": ["Success"],
  "data": { ... }
}
```

### Response Error
```json
{
  "status": false,
  "statusCode": 401,
  "message": ["Invalid email or password"],
  "data": null
}
```

### Rate Limiting
| Endpoint Group | Limit |
|----------------|-------|
| `/auth/*` (login, register, refresh) | **10 req/menit** |
| Semua endpoint lain | **200 req/menit** |

Jika terkena rate limit → HTTP `429 Too Many Requests`, tunggu 1 menit.

---

## 2. Autentikasi

### POST `/auth/register` — Daftar Akun Baru
**Public** | Rate limit: 10/menit

**Request Body:**
```json
{
  "name": "Budi Santoso",
  "email": "budi@email.com",
  "password": "Password123!",
  "phoneNumber": "+6281234567890",
  "dateOfBirth": "1960-05-15",
  "role": "patient"
}
```
> `role` wajib: `"patient"` atau `"caregiver"`
> `phoneNumber` dan `dateOfBirth` opsional

**Response 201:**
```json
{
  "status": true,
  "statusCode": 201,
  "message": ["Registration successful"],
  "data": {
    "user": {
      "id": "cuid_user",
      "name": "Budi Santoso",
      "email": "budi@email.com",
      "phoneNumber": "+6281234567890",
      "dateOfBirth": "1960-05-15T00:00:00.000Z",
      "role": "patient",
      "patientProfileId": "cuid_profile"
    },
    "accessToken": "eyJhbGci...",
    "refreshToken": "uuid-v4-refresh-token"
  }
}
```
> ⚠️ `patientProfileId` hanya ada jika `role = "patient"`. Simpan ini — dipakai di hampir semua endpoint!
> ⚠️ Caregiver tidak punya `patientProfileId` (null).

---

### POST `/auth/login` — Login
**Public** | Rate limit: 10/menit

**Request Body:**
```json
{
  "email": "budi@email.com",
  "password": "Password123!"
}
```

**Response 200:** *(format sama dengan register)*

---

### POST `/auth/refresh` — Refresh Access Token
**Public** | Rate limit: 10/menit

> ⛔ WAJIB kirim `userId` — tanpa ini token refresh akan gagal!

**Request Body:**
```json
{
  "refreshToken": "uuid-v4-dari-login",
  "userId": "cuid_user_dari_login"
}
```

**Response 200:**
```json
{
  "data": {
    "accessToken": "eyJhbGci... (baru)",
    "refreshToken": "uuid-v4-baru"
  }
}
```
> ✅ Token rotation: `refreshToken` lama langsung invalid setelah refresh. Simpan token baru.

**Kapan memanggil refresh?**
- Access token expired (15 menit)
- Terima HTTP `401` dari endpoint manapun

---

## 3. Obat & Jadwal

### POST `/medications/scan` — Scan Label Obat (OCR)
**Auth required** | `multipart/form-data`

**Request:**
```
Field: image  → File foto label obat (JPEG/PNG)
Field: patientProfileId → "cuid_profile"
```

**Response 200:**
```json
{
  "data": {
    "medications": [
      {
        "name": "Amlodipine",
        "dosage": "5mg",
        "instructions": "1 tablet sehari setelah makan",
        "schedules": [
          {
            "timeOfDay": "08:00",
            "frequency": "once_daily",
            "timingRelation": "after_meal"
          }
        ]
      }
    ],
    "imageUrl": "/uploads/medications/abc123.jpg",
    "patientProfileId": "cuid_profile"
  }
}
```
> ➡️ Tampilkan hasil ini di **layar validasi** agar user bisa koreksi sebelum disimpan!

---

### POST `/medications/scan/confirm` — Simpan Setelah Validasi OCR
**Auth required**

**Request Body:**
```json
{
  "patientProfileId": "cuid_profile",
  "imageUrl": "/uploads/medications/abc123.jpg",
  "ocrRawData": {},
  "medications": [
    {
      "name": "Amlodipine",
      "dosage": "5mg",
      "instructions": "1 tablet setelah makan",
      "startDate": "2026-03-13",
      "endDate": "2026-04-13",
      "schedules": [
        {
          "timeOfDay": "08:00",
          "timeWindowStart": "07:45",
          "timeWindowEnd": "08:15",
          "frequency": "once_daily",
          "timingRelation": "after_meal",
          "reminderInterval": 30
        }
      ]
    }
  ]
}
```

**Nilai valid untuk `frequency`:**
| Nilai | Arti |
|-------|------|
| `once_daily` | 1× sehari |
| `twice_daily` | 2× sehari |
| `three_times_daily` | 3× sehari |
| `custom` | Custom |

**Nilai valid untuk `timingRelation`:**
| Nilai | Arti |
|-------|------|
| `before_meal` | Sebelum makan |
| `after_meal` | Setelah makan |
| `with_meal` | Bersama makan |
| `any_time` | Kapan saja |

> `reminderInterval`: interval snooze dalam menit (contoh: `30` = ingatkan tiap 30 menit)

---

### POST `/medications` — Buat Obat Manual (tanpa OCR)
**Auth required**

**Request Body:**
```json
{
  "patientProfileId": "cuid_profile",
  "name": "Metformin",
  "dosage": "500mg",
  "instructions": "2x sehari pagi dan malam",
  "startDate": "2026-03-13",
  "endDate": "2026-06-13",
  "schedules": [
    {
      "timeOfDay": "08:00",
      "timeWindowStart": "07:45",
      "timeWindowEnd": "08:15",
      "frequency": "twice_daily",
      "timingRelation": "after_meal",
      "reminderInterval": 30
    },
    {
      "timeOfDay": "20:00",
      "timeWindowStart": "19:45",
      "timeWindowEnd": "20:15",
      "frequency": "twice_daily",
      "timingRelation": "after_meal",
      "reminderInterval": 30
    }
  ]
}
```

---

### GET `/medications/patient/:patientProfileId` — List Semua Obat Pasien
**Auth required**

**Response 200:**
```json
{
  "data": [
    {
      "id": "cuid_med",
      "name": "Amlodipine",
      "dosage": "5mg",
      "instructions": "setelah makan",
      "imageUrl": "/uploads/...",
      "status": "active",
      "startDate": "2026-03-13T00:00:00.000Z",
      "endDate": "2026-04-13T00:00:00.000Z",
      "schedules": [
        {
          "id": "cuid_schedule",
          "timeOfDay": "08:00",
          "timeWindowStart": "07:45",
          "timeWindowEnd": "08:15",
          "frequency": "once_daily",
          "timingRelation": "after_meal",
          "reminderInterval": 30,
          "isActive": true
        }
      ]
    }
  ]
}
```

---

### PUT `/medications/:id` — Update Obat
**Auth required**

```json
{
  "name": "Amlodipine 10mg",
  "dosage": "10mg",
  "instructions": "1 tablet pagi hari"
}
```

---

### DELETE `/medications/:id` — Hapus Obat (soft delete)
**Auth required** — Menandai obat sebagai `inactive`.

---

### POST `/medications/schedules/:scheduleId/log` — Konfirmasi Minum Obat
**Auth required** — Dipakai oleh Pasien saat menekan tombol konfirmasi.

**Request Body:**
```json
{
  "status": "completed",
  "notes": "sudah diminum tadi pagi",
  "scheduledDate": "2026-03-13"
}
```
> `status`: `"completed"` | `"skipped"` | `"missed"`
> `scheduledDate` opsional, default hari ini (WIB)
> Setelah berhasil, server secara otomatis broadcast ke WebSocket caregiver!

**Response 200:**
```json
{
  "data": {
    "id": "cuid_log",
    "scheduleId": "cuid_schedule",
    "scheduledDate": "2026-03-13T00:00:00.000Z",
    "status": "completed",
    "completedAt": "2026-03-13T01:05:00.000Z",
    "notes": "sudah diminum"
  }
}
```

---

### PUT `/medications/schedules/:id/complete` — Shortcut: Tandai Selesai
**Auth required** — Sama dengan log status=completed, tanpa body.

---

### GET `/medications/schedules/:id/history` — Riwayat Schedule (30 hari)
**Auth required**

---

### PUT `/medications/schedules/:id/reminder` — Set Waktu Pengingat
**Auth required**

```json
{ "reminderTime": "07:50" }
```

---

### PUT `/medications/schedules/:id` — Update Jadwal
**Auth required**

```json
{
  "timeWindowStart": "07:30",
  "timeWindowEnd": "08:30",
  "frequency": "once_daily",
  "timingRelation": "after_meal",
  "isActive": true
}
```

---

## 4. Dashboard

### GET `/medications/dashboard/patient/:patientProfileId` — Dashboard Pasien
**Auth required** — Otomatis menandai jadwal terlewat sebelum return data.

**Response 200:**
```json
{
  "data": {
    "nextDose": {
      "id": "cuid_schedule",
      "medicationName": "Amlodipine",
      "dosage": "5mg",
      "instructions": "setelah makan",
      "imageUrl": "/uploads/...",
      "timeOfDay": "08:00",
      "timeWindowStart": "07:45",
      "timeWindowEnd": "08:15",
      "timingRelation": "after_meal",
      "frequency": "once_daily",
      "todayStatus": "pending"
    },
    "schedule": [
      {
        "id": "cuid_schedule",
        "medicationName": "Amlodipine",
        "dosage": "5mg",
        "timeOfDay": "08:00",
        "todayStatus": "completed"
      },
      {
        "id": "cuid_schedule_2",
        "medicationName": "Metformin",
        "dosage": "500mg",
        "timeOfDay": "20:00",
        "todayStatus": "pending"
      }
    ]
  }
}
```

**`todayStatus` values:**
| Nilai | Warna UI | Arti |
|-------|----------|------|
| `pending` | 🟡 Kuning | Belum diminum, masih dalam window |
| `completed` | 🟢 Hijau | Sudah diminum |
| `skipped` | 🔵 Biru | Dilewati oleh pasien |
| `missed` | 🔴 Merah | Terlewat (window sudah lewat, tidak dikonfirmasi) |

---

### GET `/medications/dashboard/caregiver` — Dashboard Caregiver
**Auth required** | Role: `caregiver`

**Response 200:**
```json
{
  "data": {
    "upcomingSchedules": [
      {
        "id": "cuid_schedule",
        "patientName": "Budi Santoso",
        "patientId": "cuid_profile",
        "medicationName": "Amlodipine",
        "dosage": "5mg",
        "timeOfDay": "08:00",
        "todayStatus": "completed"
      }
    ],
    "patients": [
      {
        "patient": {
          "id": "cuid_profile",
          "name": "Budi Santoso",
          "userId": "cuid_user"
        },
        "medications": [ ... ],
        "schedules": [
          {
            "id": "cuid_schedule",
            "patientName": "Budi Santoso",
            "medicationName": "Amlodipine",
            "timeOfDay": "08:00",
            "todayStatus": "missed"
          }
        ]
      }
    ]
  }
}
```

---

## 5. Pairing

### Alur Lengkap Pairing Caregiver–Pasien

```
CAREGIVER APP                        PATIENT APP
      │                                   │
      │  1. Buka halaman "Hubungkan       │
      │     Pasien"                       │
      │  2. POST /users/generate-         │
      │     caregiver-code                │
      │  ← { pairingCode: "A1B2C3" }     │
      │     (expire: 15 menit)            │
      │                                   │
      │  3. Tampilkan kode "A1B2C3"      │
      │     di layar caregiver            │
      │                                   │
      │  (User komunikasi kode ke pasien) │
      │                                   │
      │                   4. Pasien input │
      │                      kode "A1B2C3"│
      │                   5. POST /users/ │
      │                      connect-patient│
      │                   ← { success }  │
      │                                   │
      │  6. WS event: patient:connected  │
      │  ← { patientName, patientId }    │
      └───────────────────────────────────┘
```

---

### POST `/users/generate-caregiver-code` — Generate Kode Pairing
**Auth required** | Role: `caregiver`

**Response 200:**
```json
{
  "data": {
    "pairingCode": "A1B2C3",
    "expiresAt": "2026-03-13T03:37:00.000Z",
    "caregiverName": "Siti Nurhaliza"
  }
}
```
> ⏰ Kode expire **15 menit** setelah dibuat.

---

### POST `/users/connect-patient` — Hubungkan Pasien ke Caregiver
**Auth required** | Role: `patient`

**Request Body:**
```json
{ "pairingCode": "A1B2C3" }
```

**Response 200:**
```json
{
  "data": {
    "message": "Successfully connected to caregiver",
    "caregiver": {
      "id": "cuid_user",
      "name": "Siti Nurhaliza",
      "email": "siti@email.com"
    }
  }
}
```
> Setelah sukses, caregiver yang online akan menerima WebSocket event `patient:connected`

---

## 6. Laporan

### POST `/medications/report/generate` — Download Laporan Excel
**Auth required**

**Request Body:**
```json
{
  "patientProfileId": "cuid_profile",
  "startDate": "2026-02-13",
  "endDate": "2026-03-13"
}
```

**Response:** Binary file `.xlsx`
> Content-Type: `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`

**Implementasi Flutter:**
```dart
final response = await http.post(
  Uri.parse('$baseUrl/medications/report/generate'),
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $accessToken',
  },
  body: jsonEncode({
    'patientProfileId': patientProfileId,
    'startDate': '2026-02-13',
    'endDate': '2026-03-13',
  }),
);

// Simpan file
final bytes = response.bodyBytes;
final dir = await getTemporaryDirectory();
final file = File('${dir.path}/laporan_kepatuhan.xlsx');
await file.writeAsBytes(bytes);

// Share via share_plus
await Share.shareXFiles([XFile(file.path)], text: 'Laporan Kepatuhan Obat');
```

---

### GET `/medications/stock-alerts/:patientProfileId` — Cek Stok Obat
**Auth required**

**Response 200:**
```json
{
  "data": [
    {
      "medicationId": "cuid_med",
      "medicationName": "Amlodipine",
      "dosage": "5mg",
      "daysRemaining": 4,
      "endDate": "2026-03-17T00:00:00.000Z",
      "message": "Persediaan obat Amlodipine akan habis dalam 4 hari."
    }
  ]
}
```
> Tampilkan alert jika `data` array tidak kosong (artinya ada obat yang akan habis 3–5 hari lagi)

---

## 7. Notifikasi

### GET `/notifications` — Semua Notifikasi
**Auth required**

**Response 200:**
```json
{
  "data": [
    {
      "id": "cuid_notif",
      "type": "patient_connected",
      "title": "Pasien Baru Terhubung",
      "body": "Budi Santoso berhasil terhubung dengan Anda",
      "isRead": false,
      "createdAt": "2026-03-13T02:00:00.000Z",
      "data": {
        "patientId": "cuid_user",
        "patientName": "Budi Santoso"
      }
    }
  ]
}
```

**Tipe notifikasi (`type`):**
| Tipe | Siapa | Keterangan |
|------|-------|-----------|
| `patient_connected` | Caregiver | Pasien baru terhubung |
| `medication_status_update` | Caregiver | Pasien update status obat |
| `medication_missed` | Caregiver | Obat pasien terlewat |
| `reminder` | Pasien | Waktunya minum obat |

---

### GET `/notifications/unread-count` — Jumlah Notifikasi Belum Dibaca
```json
{ "data": { "count": 3 } }
```

### PUT `/notifications/read-all` — Tandai Semua Dibaca
### PUT `/notifications/:id/read` — Tandai 1 Notifikasi Dibaca

### POST `/notifications/send-reminder` — Kirim Reminder Manual ke Pasien
**Auth required** | Role: `caregiver`

**Request Body:**
```json
{
  "patientId": "cuid_user_pasien",
  "scheduleId": "cuid_schedule",
  "message": "Jangan lupa minum obatmu ya!"
}
```

---

## 8. Profil

### GET `/users/profile` — Get Profil Sendiri
**Auth required**

**Response 200:**
```json
{
  "data": {
    "id": "cuid_user",
    "name": "Budi Santoso",
    "email": "budi@email.com",
    "phoneNumber": "+6281234567890",
    "dateOfBirth": "1960-05-15T00:00:00.000Z",
    "role": "patient",
    "profileImage": "/uploads/profile-images/abc.jpg",
    "patientProfile": {
      "id": "cuid_profile",
      "caregiverId": "cuid_caregiver"
    }
  }
}
```

### PUT `/users/profile` — Update Profil
```json
{
  "name": "Budi Santoso Jr.",
  "phoneNumber": "+6289876543210",
  "dateOfBirth": "1960-05-15"
}
```

### POST `/users/profile/image` — Upload Foto Profil
`multipart/form-data` | Field: `image` | Max 5MB | JPEG/PNG/WebP

### GET `/users/me` — Info Auth User (untuk debug)
### GET `/users/patients` — Daftar Pasien (Caregiver only)
### GET `/users/patients/:patientUserId/health-status` — Status Kesehatan Pasien
### GET `/users/patients/:patientUserId/medical-report` — Laporan Medis Pasien

---

## 9. WebSocket

### Koneksi

```dart
import 'package:socket_io_client/socket_io_client.dart' as io;

final socket = io.io(
  'http://<IP_SERVER>:8001',
  io.OptionBuilder()
    .setTransports(['websocket'])
    .setAuth({'token': accessToken})     // ← JWT via auth field
    .enableReconnection()
    .setReconnectionAttempts(5)
    .setReconnectionDelay(2000)
    .build(),
);

socket.onConnect((_) => print('✅ WebSocket terhubung'));
socket.onDisconnect((_) => print('❌ WebSocket terputus'));
socket.onConnectError((err) => print('🔴 Error: $err'));
```

---

### Events yang Dikirim Server → Client (LISTEN)

#### Untuk Pasien:

| Event | Kapan | Data |
|-------|-------|------|
| `reminder` | Waktunya minum obat | `{ id, scheduleId, medicationName, medicationId, title, body }` |
| `schedule_updated` | Status jadwal berubah | `{ scheduleId, status }` |
| `manual_reminder` | Caregiver kirim reminder manual | `{ id, type, title, body, data }` |
| `medication:completed:ack` | Konfirmasi dari server setelah emit | `{ scheduleId, status, timestamp }` |
| `medication:error` | Error saat proses medication | `{ message, timestamp }` |

#### Untuk Caregiver:

| Event | Kapan | Data |
|-------|-------|------|
| `patient:connected` | Pasien baru terhubung | `{ patientId, patientName, patientEmail, connectedAt, message }` |
| `medication:status-update` | Pasien update status obat | `{ patientId, patientName, scheduleId, medicationId, medicationName, dosage, status, timestamp }` |
| `medication:missed-alert` | Obat pasien terlewat | `{ patientId, patientName, scheduleId, medicationId, medicationName, dosage, scheduledTime, timestamp }` |
| `manual_reminder` | Konfirmasi reminder terkirim | `{ id, type, title, body }` |

---

### Events yang Dikirim Client → Server (EMIT)

| Event | Siapa | Data |
|-------|-------|------|
| `medication:completed` | Pasien | `{ scheduleId, status, notes? }` |
| `checkReminders` | Pasien | *(tidak perlu body)* |

---

### Contoh Implementasi Dart

```dart
// ===== PASIEN: Dengarkan reminder =====
socket.on('reminder', (data) {
  final medicationName = data['medicationName'];
  final body = data['body'];
  
  // Tampilkan local notification
  localNotif.show(
    title: '⏰ Waktunya Minum Obat',
    body: body,
    payload: data['scheduleId'],
  );
});

// ===== PASIEN: Konfirmasi minum obat via WebSocket =====
void confirmMedication(String scheduleId, String status) {
  socket.emit('medication:completed', {
    'scheduleId': scheduleId,
    'status': status,   // 'completed' atau 'skipped'
    'notes': null,
  });
}

// ===== PASIEN: Dengarkan ack dari server =====
socket.on('medication:completed:ack', (data) {
  print('✅ Status tersimpan: ${data['status']}');
  // Refresh UI dashboard
});

// ===== CAREGIVER: Dengarkan update status pasien =====
socket.on('medication:status-update', (data) {
  final patientName = data['patientName'];
  final medName = data['medicationName'];
  final status = data['status'];
  
  // Update UI caregiver dashboard
  setState(() {
    updatePatientStatus(data['patientId'], data['scheduleId'], status);
  });
  
  // Tampilkan snackbar
  showSnackbar('$patientName: $medName → $status');
});

// ===== CAREGIVER: Dengarkan pasien baru terhubung =====
socket.on('patient:connected', (data) {
  showDialog(
    title: 'Pasien Baru Terhubung!',
    content: '${data['patientName']} berhasil terhubung.',
  );
  // Refresh daftar pasien
  fetchCaregiverDashboard();
});

// ===== CAREGIVER: Dengarkan alert obat terlewat =====
socket.on('medication:missed-alert', (data) {
  localNotif.show(
    title: '⚠️ Obat Terlewat!',
    body: '${data['patientName']}: ${data['medicationName']}',
  );
});
```

---

## 10. Error Codes

| HTTP Code | Arti | Tindakan di Flutter |
|-----------|------|---------------------|
| `200` / `201` | Sukses | Proses data |
| `400` | Request tidak valid / field kurang | Tampilkan pesan dari `message[]` |
| `401` | Token expired / invalid | Auto-refresh token lalu retry |
| `403` | Akses ditolak (role salah) | Tampilkan "Akses ditolak" |
| `404` | Data tidak ditemukan | Tampilkan pesan "Tidak ditemukan" |
| `429` | Rate limit | Tunggu 1 menit, jangan retry otomatis |
| `500` | Error server | Tampilkan "Coba lagi" |

---

## 11. Contoh Kode Dart Lengkap

### `services/api_client.dart` — HTTP Client dengan Auto-Refresh

```dart
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  static const baseUrl = 'http://<IP_SERVER>:8001';
  final _storage = const FlutterSecureStorage();

  Future<String?> _getToken() => _storage.read(key: 'accessToken');
  Future<String?> _getRefreshToken() => _storage.read(key: 'refreshToken');
  Future<String?> _getUserId() => _storage.read(key: 'userId');

  Map<String, String> get _baseHeaders => {
    'Content-Type': 'application/json',
  };

  Future<Map<String, String>> _authHeaders() async {
    final token = await _getToken();
    return {..._baseHeaders, 'Authorization': 'Bearer $token'};
  }

  /// GET dengan auto-refresh token
  Future<http.Response> get(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
    );
    if (response.statusCode == 401) {
      final refreshed = await _refreshToken();
      if (refreshed) return get(path); // Retry sekali
    }
    return response;
  }

  /// POST dengan auto-refresh token
  Future<http.Response> post(String path, {Map<String, dynamic>? body}) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    if (response.statusCode == 401) {
      final refreshed = await _refreshToken();
      if (refreshed) return post(path, body: body);
    }
    return response;
  }

  /// Refresh token
  Future<bool> _refreshToken() async {
    final refreshToken = await _getRefreshToken();
    final userId = await _getUserId();
    if (refreshToken == null || userId == null) return false;

    final response = await http.post(
      Uri.parse('$baseUrl/auth/refresh'),
      headers: _baseHeaders,
      body: jsonEncode({'refreshToken': refreshToken, 'userId': userId}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)['data'];
      await _storage.write(key: 'accessToken', value: data['accessToken']);
      await _storage.write(key: 'refreshToken', value: data['refreshToken']);
      return true;
    }
    
    // Refresh gagal → paksa logout
    await _storage.deleteAll();
    return false;
  }
}
```

### `services/auth_service.dart` — Login & Simpan Data

```dart
Future<Map<String, dynamic>> login(String email, String password) async {
  final response = await http.post(
    Uri.parse('$baseUrl/auth/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'email': email, 'password': password}),
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body)['data'];
    
    // Simpan semua yang perlu
    await storage.write(key: 'accessToken',     value: data['accessToken']);
    await storage.write(key: 'refreshToken',    value: data['refreshToken']);
    await storage.write(key: 'userId',          value: data['user']['id']);
    await storage.write(key: 'userRole',        value: data['user']['role']);
    await storage.write(key: 'userName',        value: data['user']['name']);
    
    // Hanya ada jika role = patient
    if (data['user']['patientProfileId'] != null) {
      await storage.write(
        key: 'patientProfileId', 
        value: data['user']['patientProfileId'],
      );
    }
    
    return data;
  }
  
  final error = jsonDecode(response.body);
  throw Exception(error['message'][0]);
}
```

### `services/medication_service.dart` — Scan & Konfirmasi

```dart
// Upload foto OCR
Future<Map<String, dynamic>> scanMedication(
  File imageFile, 
  String patientProfileId,
) async {
  final token = await storage.read(key: 'accessToken');
  
  var request = http.MultipartRequest(
    'POST', Uri.parse('$baseUrl/medications/scan'),
  );
  request.headers['Authorization'] = 'Bearer $token';
  request.fields['patientProfileId'] = patientProfileId;
  request.files.add(
    await http.MultipartFile.fromPath('image', imageFile.path),
  );

  final streamedResponse = await request.send();
  final response = await http.Response.fromStream(streamedResponse);
  return jsonDecode(response.body)['data'];
}

// Simpan setelah validasi
Future<void> confirmOcr(Map<String, dynamic> payload) async {
  final response = await apiClient.post('/medications/scan/confirm', body: payload);
  if (response.statusCode != 200 && response.statusCode != 201) {
    throw Exception('Gagal menyimpan data obat');
  }
}

// Log minum obat
Future<void> logMedication(String scheduleId, String status) async {
  final response = await apiClient.post(
    '/medications/schedules/$scheduleId/log',
    body: {'status': status},
  );
  if (response.statusCode != 200 && response.statusCode != 201) {
    throw Exception('Gagal menyimpan status');
  }
}
```

---

## Checklist Integrasi

### Fase 1 — Auth (WAJIB dulu)
- [ ] `POST /auth/register` + simpan tokens ke secure storage
- [ ] `POST /auth/login` + simpan tokens
- [ ] `POST /auth/refresh` — **sertakan `userId`!**
- [ ] Auto-refresh saat dapat 401
- [ ] Simpan `patientProfileId` (hanya ada di role patient)

### Fase 2 — Core Medication
- [ ] `POST /medications/scan` (upload foto)
- [ ] Screen validasi OCR (tampilkan & biarkan user edit)
- [ ] `POST /medications/scan/confirm` (simpan setelah validasi)
- [ ] `GET /medications/dashboard/patient/:id` (dashboard pasien)
- [ ] `POST /medications/schedules/:id/log` (konfirmasi minum)

### Fase 3 — Pairing
- [ ] `POST /users/generate-caregiver-code` (caregiver)
- [ ] `POST /users/connect-patient` (pasien input kode)
- [ ] `GET /medications/dashboard/caregiver` (dashboard caregiver)

### Fase 4 — WebSocket
- [ ] Connect dengan JWT `auth.token`
- [ ] Pasien: listen `reminder` → local notification
- [ ] Pasien: emit `medication:completed` saat konfirmasi
- [ ] Caregiver: listen `medication:status-update` → update UI
- [ ] Caregiver: listen `patient:connected` → alert / refresh list
- [ ] Caregiver: listen `medication:missed-alert` → notifikasi

### Fase 5 — Laporan & Notifikasi
- [ ] `POST /medications/report/generate` + download + share
- [ ] `GET /medications/stock-alerts/:id` → tampilkan alert
- [ ] `GET /notifications` → list notifikasi
- [ ] `PUT /notifications/:id/read` → mark as read

### Fase 6 — Profil
- [ ] `GET /users/profile`
- [ ] `PUT /users/profile`
- [ ] `POST /users/profile/image`
