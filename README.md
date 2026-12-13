# 244107020158 - Pemrograman Mobile Course Portfolio

Repositori portofolio tugas dan praktikum mata kuliah **Pemrograman Mobile**.

- **Nama**: Arjuna Satria Hutama
- **NIM**: 244107020158
- **Kelas**: TI-3D
- **Program Studi**: D4 Teknik Informatika

---

## Daftar Proyek & Tugas

| Minggu / Tugas | Folder | Deskripsi |
| --- | --- | --- |
| Minggu 1 | [`01-week-1-mobile-development-ecosystem-flutter-refresh`](./01-week-1-mobile-development-ecosystem-flutter-refresh) | Pembuatan aplikasi Profil Mahasiswa & Setup Flutter |
| Minggu 2 | [`02-week-2-declarative-ui-responsive-design`](./02-week-2-declarative-ui-responsive-design) | Academic Overview Dashboard Responsif, Tema Terang/Gelap, dan Aksesibilitas |
| Minggu 3 | [`03-week-3-navigation-state-management`](./03-week-3-navigation-state-management) | Aplikasi ToDo & Statistik dengan GoRouter, Riverpod (Notifier & AsyncNotifier), dan Automated Testing |
| Minggu 4 | [`04-week-4-networking-rest-api`](./04-week-4-networking-rest-api) | Aplikasi Paged Posts dengan Dio, Riverpod, pagination, dan error handling jaringan |
| Minggu 5 | [`05-week-5-local-storage-offline-first`](./05-week-5-local-storage-offline-first) | Aplikasi Offline Notes dengan SharedPreferences, SQLite (sqflite), dirty flag, dan antrean sinkronisasi (offline-first) |
| Minggu 6 | [`06-week-6-authentication-security-fcm`](./06-week-6-authentication-security-fcm) | Aplikasi Campus Notify dengan auth aman (flutter_secure_storage), Dio auto-refresh 401, Firebase Cloud Messaging, dan deep link notifikasi |
| Minggu 7 | [`07-week-7-clean-architecture`](./07-week-7-clean-architecture) | Refactor `week5_offline_notes` ke Clean Architecture feature-first: 3 layer, dependency rule terbukti via 3 grep sterilitas, use case diuji dengan fake repository, behavior identik (screenshot before/after) |
| Minggu 8 | [`08-week-8-mid-project-review`](./08-week-8-mid-project-review) | Review tengah semester atas project Minggu 5–7: gerbang kualitas, temuan refactor, dan `.gitignore` root |
| Minggu 9 | [`09-week-9-ai-assisted-development`](./09-week-9-ai-assisted-development) | AI-assisted development: fitur pencarian judul catatan (case-insensitive) dengan use case murni + `AsyncNotifier` |
| Minggu 10 | [`10-week-10-ai-feature-integration`](./10-week-10-ai-feature-integration) | Integrasi fitur AI: chat Google Gemini + penyimpanan API key aman (`flutter_secure_storage`) |
| Minggu 11 | [`11-week-11-performance-optimization`](./11-week-11-performance-optimization) | Optimasi performa measure-first: profiling 1.000 catatan, rebuild root 1→0, `GoRouter` sekali, kebocoran controller 10→0 |
| Minggu 12 | [`12-week-12-testing-quality-assurance`](./12-week-12-testing-quality-assurance) | Testing & QA: 124 test unit/widget, 1 integration test, coverage 74,29%, 3 bug diperbaiki dengan bukti merah→hijau |
| Minggu 13 | [`13-week-13-ci-cd-automation`](./13-week-13-ci-cd-automation) | CI/CD: GitHub Actions (format/analyze/test/build), artefak APK + AAB, versi `1.1.0+13`, trigger CI yang mati diperbaiki |
| Minggu 14 | [`14-week-14-deployment-monitoring`](./14-week-14-deployment-monitoring) | Deployment & monitoring: kandidat beta `1.2.0+14` bertanda tangan keystore beta, telemetry Crashlytics + 1 event Analytics di balik antarmuka teruji, workflow `Beta Release`; distribusi & dashboard **belum** terverifikasi (dinyatakan terbuka) |
| Minggu 15 | [`15-week-15-secure-mobile-development`](./15-week-15-secure-mobile-development) | Secure mobile development: threat model 11 jalur serangan, 9 temuan ditutup (API key lewat header, EncryptedSharedPreferences, backup/cleartext ditutup, permission iklan dicabut, log hanya di debug, rilis di-obfuscate), 148 test hijau, bukti statis + dinamis di emulator; distribusi Firebase & migrasi storage dinyatakan terbuka |