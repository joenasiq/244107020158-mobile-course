// Widget pencarian catatan (presentation layer).
//
// Dipisah dari NotesPage agar widget tetap ringan (< 40 baris).
// State pencarian (query) dikelola oleh provider terpisah
// (searchQueryProvider di notes_providers.dart).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notes_providers.dart' show searchQueryProvider;

class SearchBar extends ConsumerWidget {
  const SearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        key: const Key('search-note-field'),
        decoration: InputDecoration(
          hintText: 'Cari catatan...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onChanged: (query) {
          ref.read(searchQueryProvider.notifier).setQuery(query);
        },
      ),
    );
  }
}
