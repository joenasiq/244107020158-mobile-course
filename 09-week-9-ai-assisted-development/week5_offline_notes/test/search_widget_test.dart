// Widget test fitur pencarian (minggu 9).
//
// Kenapa file ini ada terpisah dari test/screenshot_test.dart?
// Codelab minggu 9 mensyaratkan "+1 widget test untuk empty state". Screenshot
// test memang sudah mengassert empty state, tapi efek sampingnya menulis file
// PNG ke ../screenshots/ — jadi ia bukan test regresi murni: menjalankannya
// mengubah working tree. File ini menguji perilaku yang sama **tanpa** efek
// samping, sehingga bisa dijalankan berulang sebagai penjaga regresi.
//
// Yang diuji di sini adalah jalur UI → provider → use case → repository,
// yaitu lapisan yang tidak tersentuh search_test.dart (test murni use case).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';

import 'harness.dart';

/// Fixture kecil: 3 catatan, satu judul huruf kapital di tengah.
///
/// Judul 'Belanja mingguan' dipakai untuk membuktikan pencarian
/// case-insensitive di level UI — bug halusinasi AI minggu ini ada di
/// `String.contains()` yang case-sensitive, dan hanya ketahuan bila
/// query-nya berlainan huruf besar/kecil dari judulnya.
List<Note> fixtureNotes() => [
  Note(
    id: 1,
    title: 'Belanja mingguan',
    body: 'Susu, telur, roti',
    updatedAt: DateTime(2026, 11, 2, 8, 0),
  ),
  Note(
    id: 2,
    title: 'Ide praktikum',
    body: 'Pencarian judul catatan',
    updatedAt: DateTime(2026, 11, 1, 9, 0),
  ),
  Note(
    id: 3,
    title: 'Rencana belajar',
    body: 'Clean Architecture',
    updatedAt: DateTime(2026, 10, 30, 15, 0),
  ),
];

/// Teks empty state pencarian, sesuai `notes_page.dart` (_SearchResults).
const String kEmptySearchTitle = 'Tidak ada catatan yang cocok';
const String kEmptySearchHint = 'Coba kata kunci lain';

void main() {
  Future<void> pumpNotesPage(
    WidgetTester tester, {
    bool throwError = false,
  }) async {
    await tester.pumpWidget(
      buildTestApp(notes: fixtureNotes(), throwError: throwError),
    );
    await tester.pumpAndSettle();
  }

  group('pencarian judul notes (widget)', () {
    testWidgets('query kosong menampilkan semua catatan', (tester) async {
      await pumpNotesPage(tester);

      expect(find.text('Belanja mingguan'), findsOneWidget);
      expect(find.text('Ide praktikum'), findsOneWidget);
      expect(find.text('Rencana belajar'), findsOneWidget);
      // Empty state pencarian tidak boleh muncul saat belum ada query.
      expect(find.text(kEmptySearchTitle), findsNothing);
    });

    testWidgets('query cocok bersifat case-insensitive di level UI', (
      tester,
    ) async {
      await pumpNotesPage(tester);

      // 'BELANJA' (kapital semua) harus menemukan 'Belanja mingguan'.
      await tester.enterText(find.byType(TextField), 'BELANJA');
      await tester.pumpAndSettle();

      expect(find.text('Belanja mingguan'), findsOneWidget);
      expect(find.text('Ide praktikum'), findsNothing);
      expect(find.text('Rencana belajar'), findsNothing);
    });

    testWidgets('query tidak cocok menampilkan empty state pencarian', (
      tester,
    ) async {
      await pumpNotesPage(tester);

      await tester.enterText(find.byType(TextField), 'zzz-tidak-ada');
      await tester.pumpAndSettle();

      // Dua assertion berbeda: empty state ADA, dan daftar benar-benar HILANG.
      expect(find.text(kEmptySearchTitle), findsOneWidget);
      expect(find.text(kEmptySearchHint), findsOneWidget);
      expect(find.byIcon(Icons.search_off), findsOneWidget);
      expect(find.text('Belanja mingguan'), findsNothing);
      expect(find.text('Ide praktikum'), findsNothing);
    });

    testWidgets(
      'query dihapus mengembalikan daftar penuh (tidak ada hasil basi)',
      (tester) async {
        await pumpNotesPage(tester);

        await tester.enterText(find.byType(TextField), 'rencana');
        await tester.pumpAndSettle();
        expect(find.text('Rencana belajar'), findsOneWidget);
        expect(find.text('Ide praktikum'), findsNothing);

        // Kosongkan query: notesProvider dibaca ulang, semua catatan kembali.
        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();

        expect(find.text('Belanja mingguan'), findsOneWidget);
        expect(find.text('Ide praktikum'), findsOneWidget);
        expect(find.text('Rencana belajar'), findsOneWidget);
        expect(find.text(kEmptySearchTitle), findsNothing);
      },
    );

    testWidgets(
      'kegagalan repository menampilkan pesan ramah, bukan nama kelas',
      (tester) async {
        await pumpNotesPage(tester, throwError: true);

        // Regresi yang dijaga: `Failure.toString()` dioverride menjadi pesannya,
        // jadi '$err' di UI tidak pernah mencetak "Instance of 'LocalFailure'".
        expect(
          find.text(
            'Gagal membaca catatan dari penyimpanan lokal. (db locked, simulasi)',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Instance of'), findsNothing);
        expect(find.text('Coba lagi'), findsOneWidget);
      },
    );
  });
}
