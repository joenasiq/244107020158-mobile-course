"""Validasi struktur workflow GitHub Actions tanpa jaringan.

Kenapa ada skrip ini: YAML yang "terlihat benar" bisa tetap ditolak
GitHub (mis. `on` tanpa mapping, `needs` menunjuk job yang tidak ada,
atau `path` artefak yang salah prefiks). Skrip ini memeriksa hal-hal
yang bisa diperiksa mesin, sehingga kesalahan ketahuan sebelum push.

Jalankan dari root repository:
    python tool/validate_workflows.py

Keluar dengan kode 1 kalau ada pelanggaran.
"""
from __future__ import annotations

import pathlib
import re
import sys

import yaml

WORKFLOW_DIR = pathlib.Path(".github/workflows")

# Prefiks project yang boleh muncul di `path` artefak, PER WORKFLOW.
#
# Sebelumnya ini satu konstanta (`WEEK13_PROJECT`). Minggu 14 menambah
# workflow kedua yang membangun project lain, jadi pemeriksaan yang
# di-hardcode akan menolak workflow baru itu secara salah. Pemetaan ini
# membuat aturannya tetap ketat: setiap workflow hanya boleh mengunggah
# artefak dari project miliknya sendiri, sehingga artefak minggu 13 dan
# minggu 14 tidak bisa tertukar tanpa ketahuan.
PROJECT_PREFIXES: dict[str, tuple[str, ...]] = {
    "flutter-ci.yml": ("13-week-13-ci-cd-automation/week5_offline_notes",),
    "beta-release.yml": ("14-week-14-deployment-monitoring/week5_offline_notes",),
}

errors: list[str] = []
notes: list[str] = []


def check(path: pathlib.Path) -> None:
    text = path.read_text(encoding="utf-8")
    try:
        doc = yaml.safe_load(text)
    except yaml.YAMLError as exc:  # pragma: no cover - hanya saat file rusak
        errors.append(f"{path.name}: YAML tidak bisa dibaca: {exc}")
        return

    if not isinstance(doc, dict):
        errors.append(f"{path.name}: isi file bukan mapping")
        return

    name = doc.get("name")
    if not name:
        errors.append(f"{path.name}: tidak punya `name`")

    # `on:` di YAML 1.1 terbaca sebagai boolean True oleh PyYAML, jadi
    # kedua bentuk harus diterima.
    on = doc.get("on", doc.get(True))
    if not isinstance(on, dict):
        errors.append(f"{path.name}: `on` harus berupa mapping event")
        return

    if "permissions" not in doc:
        errors.append(f"{path.name}: `permissions` tidak dideklarasikan")
    else:
        perms = doc["permissions"]
        if not isinstance(perms, dict):
            errors.append(f"{path.name}: `permissions` harus mapping")
        elif perms.get("contents") != "read":
            errors.append(
                f"{path.name}: `permissions.contents` sebaiknya `read` "
                f"(sekarang: {perms.get('contents')!r})"
            )

    if "concurrency" not in doc:
        notes.append(f"{path.name}: tanpa `concurrency` (run bisa menumpuk)")

    jobs = doc.get("jobs")
    if not isinstance(jobs, dict) or not jobs:
        errors.append(f"{path.name}: `jobs` kosong")
        return

    for job_id, job in jobs.items():
        if not isinstance(job, dict):
            errors.append(f"{path.name}: job `{job_id}` bukan mapping")
            continue
        if "runs-on" not in job:
            errors.append(f"{path.name}: job `{job_id}` tanpa `runs-on`")
        needs = job.get("needs")
        if needs is not None:
            needed = [needs] if isinstance(needs, str) else list(needs)
            for dep in needed:
                if dep not in jobs:
                    errors.append(
                        f"{path.name}: job `{job_id}` needs `{dep}` "
                        f"yang tidak ada"
                    )
        steps = job.get("steps")
        if not isinstance(steps, list) or not steps:
            errors.append(f"{path.name}: job `{job_id}` tanpa `steps`")
            continue
        for index, step in enumerate(steps, start=1):
            if not isinstance(step, dict):
                errors.append(
                    f"{path.name}: job `{job_id}` step {index} bukan mapping"
                )
                continue
            if "uses" not in step and "run" not in step:
                errors.append(
                    f"{path.name}: job `{job_id}` step {index} "
                    f"tidak punya `uses` atau `run`"
                )
            if "uses" in step and "run" in step:
                errors.append(
                    f"{path.name}: job `{job_id}` step {index} "
                    f"punya `uses` dan `run` sekaligus"
                )
            uses = step.get("uses", "")
            if isinstance(uses, str) and uses and not re.search(r"@", uses):
                errors.append(
                    f"{path.name}: job `{job_id}` step {index} "
                    f"`uses: {uses}` tanpa versi (mis. @v4)"
                )
            # Artefak: `path` relatif ke root repo, bukan ke working-directory.
            if isinstance(uses, str) and uses.startswith("actions/upload-artifact"):
                with_block = step.get("with") or {}
                if with_block.get("if-no-files-found") != "error":
                    notes.append(
                        f"{path.name}: job `{job_id}` step {index} "
                        f"tanpa `if-no-files-found: error`"
                    )
                allowed = PROJECT_PREFIXES.get(path.name)
                if allowed is None:
                    # Workflow yang mengunggah artefak WAJIB terdaftar di
                    # PROJECT_PREFIXES. Tanpa entri, prefiksnya tidak bisa
                    # diperiksa dan kesalahan path lolos diam-diam.
                    errors.append(
                        f"{path.name}: mengunggah artefak tetapi belum "
                        f"terdaftar di PROJECT_PREFIXES"
                    )
                    continue
                paths = with_block.get("path", "")
                if isinstance(paths, str):
                    for line in paths.strip().splitlines():
                        candidate = line.strip()
                        if not candidate:
                            continue
                        if not candidate.startswith(allowed):
                            errors.append(
                                f"{path.name}: job `{job_id}` path artefak "
                                f"`{candidate}` tidak diawali salah satu dari "
                                f"{allowed} (path relatif ke root repo)"
                            )
        # `working-directory` yang ditulis literal harus benar-benar ada.
        # Nilai bertemplat (`${{ matrix.project }}`) dilewati: isinya baru
        # diketahui saat run, dan memeriksanya di sini akan salah alarm.
        defaults = job.get("defaults") or {}
        run_defaults = defaults.get("run") or {}
        literal_dirs = []
        wd = run_defaults.get("working-directory")
        if isinstance(wd, str):
            literal_dirs.append(wd)
        for step in steps:
            if isinstance(step, dict) and isinstance(
                step.get("working-directory"), str
            ):
                literal_dirs.append(step["working-directory"])
        for literal in literal_dirs:
            if "${{" in literal:
                continue
            if not pathlib.Path(literal).is_dir():
                errors.append(
                    f"{path.name}: job `{job_id}` working-directory "
                    f"`{literal}` tidak ada di disk"
                )
    notes.append(f"{path.name}: OK ({len(jobs)} job)")


def main() -> int:
    files = sorted(WORKFLOW_DIR.glob("*.yml"))
    if not files:
        print("Tidak ada workflow ditemukan.", file=sys.stderr)
        return 1

    for path in files:
        check(path)

    for note in notes:
        print(f"  catatan: {note}")
    for err in errors:
        print(f"  GAGAL  : {err}", file=sys.stderr)

    if errors:
        print(f"\n{len(errors)} pelanggaran ditemukan.", file=sys.stderr)
        return 1

    print(f"\n{len(files)} workflow valid secara struktur.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
