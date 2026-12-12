# Bukti Run Remote — CI di GitHub Actions

Dokumen ini **dihasilkan otomatis** oleh `tool/fetch_ci_evidence.py` dari GitHub REST API. Jangan diedit tangan.

- Waktu pengambilan: 2026-12-12 09:42 UTC
- Repository: `joenasiq/244107020158-mobile-course`
- Data mentah: `docs/evidence/ci-runs.json`

## Ringkasan run

| Workflow | Commit | Event | Status | Conclusion | Durasi | URL |
|---|---|---|---|---|---|---|
| ci | `b953ee5` | push | completed | success | 112 s | https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087184 |
| Flutter CI | `b953ee5` | push | completed | success | 409 s | https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087163 |

## `ci` — `b953ee5`

- Commit lengkap: `b953ee560dbfc20f1063e6e69e05ad02be57d6c2`
- Event: `push` · branch `main` · attempt 1
- Mulai: 2026-12-12T09:09:06Z · selesai: 2026-12-12T09:10:58Z
- URL: https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087184

| Job | Conclusion | Mulai | Selesai | Durasi |
|---|---|---|---|---|
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | success | 2026-12-12T09:09:10Z | 2026-12-12T09:10:58Z | 108 s |
| verify (07-week-7-clean-architecture/week5_offline_notes) | success | 2026-12-12T09:09:10Z | 2026-12-12T09:10:39Z | 89 s |
| verify (11-week-11-performance-optimization/week5_offline_notes) | success | 2026-12-12T09:09:09Z | 2026-12-12T09:10:49Z | 100 s |

<details><summary>Step per job</summary>

| Job | # | Step | Conclusion |
|---|---|---|---|
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 1 | Set up job | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 2 | Run actions/checkout@v4 | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 3 | Run subosito/flutter-action@v2 | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 4 | Run flutter pub get | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 5 | Run dart format --output=none --set-exit-if-changed . | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 6 | Run flutter analyze --fatal-infos | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 7 | Run flutter test | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 13 | Post Run subosito/flutter-action@v2 | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 14 | Post Run actions/checkout@v4 | success |
| verify (12-week-12-testing-quality-assurance/week5_offline_notes) | 15 | Complete job | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 1 | Set up job | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 2 | Run actions/checkout@v4 | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 3 | Run subosito/flutter-action@v2 | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 4 | Run flutter pub get | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 5 | Run dart format --output=none --set-exit-if-changed . | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 6 | Run flutter analyze --fatal-infos | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 7 | Run flutter test | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 13 | Post Run subosito/flutter-action@v2 | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 14 | Post Run actions/checkout@v4 | success |
| verify (07-week-7-clean-architecture/week5_offline_notes) | 15 | Complete job | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 1 | Set up job | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 2 | Run actions/checkout@v4 | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 3 | Run subosito/flutter-action@v2 | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 4 | Run flutter pub get | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 5 | Run dart format --output=none --set-exit-if-changed . | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 6 | Run flutter analyze --fatal-infos | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 7 | Run flutter test | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 13 | Post Run subosito/flutter-action@v2 | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 14 | Post Run actions/checkout@v4 | success |
| verify (11-week-11-performance-optimization/week5_offline_notes) | 15 | Complete job | success |

</details>

### Artefak

Tidak ada artefak pada run ini.

## `Flutter CI` — `b953ee5`

- Commit lengkap: `b953ee560dbfc20f1063e6e69e05ad02be57d6c2`
- Event: `push` · branch `main` · attempt 1
- Mulai: 2026-12-12T09:09:06Z · selesai: 2026-12-12T09:15:55Z
- URL: https://github.com/joenasiq/244107020158-mobile-course/actions/runs/48956087163

| Job | Conclusion | Mulai | Selesai | Durasi |
|---|---|---|---|---|
| Format, analyze, test | success | 2026-12-12T09:09:09Z | 2026-12-12T09:10:56Z | 107 s |
| Build APK & AAB | success | 2026-12-12T09:10:58Z | 2026-12-12T09:15:54Z | 296 s |

<details><summary>Step per job</summary>

| Job | # | Step | Conclusion |
|---|---|---|---|
| Format, analyze, test | 1 | Set up job | success |
| Format, analyze, test | 2 | Run actions/checkout@v4 | success |
| Format, analyze, test | 3 | Run subosito/flutter-action@v2 | success |
| Format, analyze, test | 4 | Versi toolchain | success |
| Format, analyze, test | 5 | Run flutter pub get | success |
| Format, analyze, test | 6 | Run dart format --output=none --set-exit-if-changed . | success |
| Format, analyze, test | 7 | Run flutter analyze --fatal-infos | success |
| Format, analyze, test | 8 | Run flutter test --coverage | success |
| Format, analyze, test | 9 | Run actions/upload-artifact@v4 | success |
| Format, analyze, test | 17 | Post Run subosito/flutter-action@v2 | success |
| Format, analyze, test | 18 | Post Run actions/checkout@v4 | success |
| Format, analyze, test | 19 | Complete job | success |
| Build APK & AAB | 1 | Set up job | success |
| Build APK & AAB | 2 | Run actions/checkout@v4 | success |
| Build APK & AAB | 3 | Run subosito/flutter-action@v2 | success |
| Build APK & AAB | 4 | Run actions/setup-java@v4 | success |
| Build APK & AAB | 5 | Run flutter pub get | success |
| Build APK & AAB | 6 | Run flutter build apk --release | success |
| Build APK & AAB | 7 | Run flutter build appbundle --release | success |
| Build APK & AAB | 8 | Catat versi dan hash artefak | success |
| Build APK & AAB | 9 | Pastikan APK dan AAB ada | success |
| Build APK & AAB | 10 | Run actions/upload-artifact@v4 | success |
| Build APK & AAB | 18 | Post Run actions/setup-java@v4 | success |
| Build APK & AAB | 19 | Post Run subosito/flutter-action@v2 | success |
| Build APK & AAB | 20 | Post Run actions/checkout@v4 | success |
| Build APK & AAB | 21 | Complete job | success |

</details>

### Artefak

| Nama | Ukuran | SHA-256 (digest ZIP artefak) | Kedaluwarsa |
|---|---:|---|---|
| `android-builds` | 77745356 B | `sha256:dd7ed1e306dcb7b99cd0058df53c202565274a7a9fbab65bb9a0e307af63aaa4` | 2026-12-19T09:15:48Z |
| `coverage-lcov` | 3304 B | `sha256:0420f53bd52b72361cceaf66d8fb9ad95a94ef685bcf6554adaf92587ed217f9` | 2026-12-19T09:10:46Z |

## Batas pengambilan bukti

- `digest` di atas adalah SHA-256 dari **berkas ZIP artefak** yang dihitung GitHub, bukan hash APK/AAB di dalamnya.
- Unduhan log job dan unduhan artefak lewat API mewajibkan autentikasi (401/403 tanpa token), sehingga skrip ini tidak mengunduh keduanya. Hash APK/AAB individual tercetak di log step **Catat versi dan hash artefak** pada job `Build APK & AAB`.
- Hash artefak CI memang berbeda dari hash build lokal: build Android tidak bit-reproducible. Yang sebanding adalah versi, ukuran dalam orde sama, dan hasil test.

