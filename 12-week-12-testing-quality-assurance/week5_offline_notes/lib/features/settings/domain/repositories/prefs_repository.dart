// Kontrak repository preferensi (layer domain — ABSTRAK).
//
// Domain tidak tahu apakah preferensi disimpan di SharedPreferences,
// Hive, atau API cloud — hanya tahu operasi apa yang tersedia.
abstract class PrefsRepository {
  Future<bool> getDarkMode();
  Future<void> setDarkMode(bool value);
  Future<String?> getLastOpened();
  Future<void> markOpenedNow();
}
