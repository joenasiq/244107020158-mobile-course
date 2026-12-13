"""Verifikasi hardening konfigurasi Android tanpa menyalakan perangkat.

Kenapa skrip ini ada: atribut keamanan di `AndroidManifest.xml` mudah
"hilang" tanpa ketahuan. Tidak ada analyzer Dart yang memeriksanya, dan
`flutter test` tidak menyentuh folder `android/`. Tanpa pemeriksa mesin,
satu-satunya jaminan adalah ingatan orang yang terakhir mengedit berkas.

Yang diperiksa (rujukan: OWASP Mobile Top 10 2024 — M8 Security
Misconfiguration, M6 Inadequate Privacy Controls):

  A1  android:allowBackup="false"                (M8)
  A2  android:fullBackupContent="false"          (M8)
  A3  android:dataExtractionRules -> berkas ada  (M8)
  A4  android:usesCleartextTraffic="false"       (M5/M8)
  A5  android:networkSecurityConfig -> berkas ada + isinya benar (M5)
  A6  permission AD_ID & ACCESS_ADSERVICES_* dihapus via tools:node (M6)
  A7  android:debuggable tidak diset true        (M8)
  A8  android:requestLegacyExternalStorage tidak dipakai (M8)

Pemakaian:
    python tool/check_android_hardening.py
    python tool/check_android_hardening.py --manifest <path>   # kontrol negatif

Keluar dengan kode 1 bila ada pelanggaran.
"""
from __future__ import annotations

import argparse
import pathlib
import sys
import xml.etree.ElementTree as ET

ANDROID_NS = "http://schemas.android.com/apk/res/android"
TOOLS_NS = "http://schemas.android.com/tools"

A = f"{{{ANDROID_NS}}}"
T = f"{{{TOOLS_NS}}}"

DEFAULT_MANIFEST = pathlib.Path("android/app/src/main/AndroidManifest.xml")

# Permission yang tidak boleh tersisa di manifest aplikasi.
#
# AD_ID dan ACCESS_ADSERVICES_* masuk lewat `play-services-measurement`
# (dependensi Firebase Analytics). Aplikasi ini tidak memakai iklan dan
# tidak butuh advertising ID, jadi meminta permission itu berarti
# mengumpulkan identifier yang tidak diperlukan (M6: data minimization).
FORBIDDEN_PERMISSIONS = (
    "com.google.android.gms.permission.AD_ID",
    "android.permission.ACCESS_ADSERVICES_ATTRIBUTION",
    "android.permission.ACCESS_ADSERVICES_AD_ID",
    "android.permission.ACCESS_ADSERVICES_TOPICS",
)

failures: list[str] = []
passes: list[str] = []


def ok(check_id: str, message: str) -> None:
    passes.append(f"[PASS] {check_id}: {message}")


def fail(check_id: str, message: str) -> None:
    failures.append(f"[FAIL] {check_id}: {message}")


def resolve(res_dir: pathlib.Path, reference: str) -> pathlib.Path | None:
    """Ubah `@xml/foo` menjadi path berkas di folder res."""
    if not reference.startswith("@"):
        return None
    kind, _, name = reference[1:].partition("/")
    if not kind or not name:
        return None
    return res_dir / kind / f"{name}.xml"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--manifest",
        type=pathlib.Path,
        default=DEFAULT_MANIFEST,
        help="path AndroidManifest.xml yang diperiksa",
    )
    args = parser.parse_args()

    manifest_path: pathlib.Path = args.manifest
    if not manifest_path.is_file():
        print(f"[FAIL] manifest tidak ditemukan: {manifest_path}")
        return 1

    tree = ET.parse(manifest_path)
    root = tree.getroot()
    application = root.find("application")
    if application is None:
        print("[FAIL] tidak ada elemen <application>")
        return 1

    res_dir = manifest_path.parent / "res"

    # --- A1/A2: backup ----------------------------------------------------
    if application.get(f"{A}allowBackup") == "false":
        ok("A1", 'android:allowBackup="false"')
    else:
        fail(
            "A1",
            'android:allowBackup harus "false" '
            f'(sekarang: {application.get(f"{A}allowBackup")!r})',
        )

    if application.get(f"{A}fullBackupContent") == "false":
        ok("A2", 'android:fullBackupContent="false"')
    else:
        fail(
            "A2",
            'android:fullBackupContent harus "false" '
            f'(sekarang: {application.get(f"{A}fullBackupContent")!r})',
        )

    # --- A3: data extraction rules (Android 12+) --------------------------
    rules_ref = application.get(f"{A}dataExtractionRules")
    if not rules_ref:
        fail("A3", "android:dataExtractionRules belum diset")
    else:
        rules_file = resolve(res_dir, rules_ref)
        if rules_file is None or not rules_file.is_file():
            fail("A3", f"berkas aturan ekstraksi tidak ada: {rules_ref}")
        else:
            text = rules_file.read_text(encoding="utf-8")
            missing = [
                tag
                for tag in ("<cloud-backup>", "<device-transfer>", "<exclude")
                if tag not in text
            ]
            if missing:
                fail(
                    "A3",
                    f"{rules_file.name} tidak memuat {', '.join(missing)}",
                )
            else:
                ok("A3", f"{rules_ref} mengecualikan cloud-backup & transfer")

    # --- A4: cleartext ----------------------------------------------------
    if application.get(f"{A}usesCleartextTraffic") == "false":
        ok("A4", 'android:usesCleartextTraffic="false"')
    else:
        fail(
            "A4",
            'android:usesCleartextTraffic harus "false" '
            f'(sekarang: {application.get(f"{A}usesCleartextTraffic")!r})',
        )

    # --- A5: network security config --------------------------------------
    nsc_ref = application.get(f"{A}networkSecurityConfig")
    if not nsc_ref:
        fail("A5", "android:networkSecurityConfig belum diset")
    else:
        nsc_file = resolve(res_dir, nsc_ref)
        if nsc_file is None or not nsc_file.is_file():
            fail("A5", f"berkas network security config tidak ada: {nsc_ref}")
        else:
            nsc = ET.parse(nsc_file).getroot()
            base = nsc.find("base-config")
            if base is None:
                fail("A5", f"{nsc_file.name} tidak punya <base-config>")
            elif base.get("cleartextTrafficPermitted") != "false":
                fail(
                    "A5",
                    "base-config harus cleartextTrafficPermitted=\"false\"",
                )
            else:
                anchors = base.findall(".//trust-anchors/certificates")
                sources = {a.get("src") for a in anchors}
                if "user" in sources:
                    fail(
                        "A5",
                        "trust-anchors memuat CA pengguna (membuka MITM)",
                    )
                elif "system" not in sources:
                    fail("A5", "trust-anchors tidak memuat CA sistem")
                else:
                    ok("A5", f"{nsc_ref}: cleartext ditolak, hanya CA sistem")

    # --- A6: permission yang tidak diperlukan ------------------------------
    declared = {
        p.get(f"{A}name"): p.get(f"{T}node")
        for p in root.findall("uses-permission")
    }
    missing_removals = [
        perm
        for perm in FORBIDDEN_PERMISSIONS
        if declared.get(perm) != "remove"
    ]
    if missing_removals:
        fail(
            "A6",
            "permission berikut belum dihapus dengan tools:node=\"remove\": "
            + ", ".join(missing_removals),
        )
    else:
        ok("A6", f"{len(FORBIDDEN_PERMISSIONS)} permission iklan dihapus")

    # --- A7: debuggable ----------------------------------------------------
    if application.get(f"{A}debuggable") == "true":
        fail("A7", "android:debuggable=\"true\" ada di manifest utama")
    else:
        ok("A7", "android:debuggable tidak diset true")

    # --- A8: legacy storage ------------------------------------------------
    if application.get(f"{A}requestLegacyExternalStorage") == "true":
        fail("A8", "android:requestLegacyExternalStorage=\"true\"")
    else:
        ok("A8", "android:requestLegacyExternalStorage tidak dipakai")

    for line in passes:
        print(line)
    for line in failures:
        print(line)

    print(
        f"\nRingkasan: {len(passes)} lolos, {len(failures)} gagal "
        f"(manifest: {manifest_path})"
    )
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
