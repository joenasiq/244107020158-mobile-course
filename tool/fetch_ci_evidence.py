"""Tarik bukti run GitHub Actions lalu tulis docs/evidence/ci-run.md.

Kenapa skrip ini ada: bukti pipeline harus berasal dari API GitHub, bukan
dari ingatan atau salinan manual. Skrip menulis apa adanya — termasuk saat
run masih berjalan atau belum ada run sama sekali.

Jalankan dari root repository (butuh Python 3.9+, tanpa dependency tambahan):
    python tool/fetch_ci_evidence.py

Kalau repository privat atau kena rate limit, set token:
    $env:GITHUB_TOKEN="ghp_..."   # PowerShell
    export GITHUB_TOKEN=ghp_...   # bash
"""
from __future__ import annotations

import json
import os
import pathlib
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone

REPO = "joenasiq/244107020158-mobile-course"
API = f"https://api.github.com/repos/{REPO}"
OUT = pathlib.Path("13-week-13-ci-cd-automation/docs/evidence/ci-run.md")
WORKFLOW_FILES = {"ci.yml", "flutter-ci.yml"}


def get(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": "pem-mobile-ci-evidence"})
    token = os.environ.get("GITHUB_TOKEN")
    if token:
        request.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        if exc.code == 403:
            raise SystemExit(
                "Akses ditolak (403). Kemungkinan rate limit API tanpa token.\n"
                "Set GITHUB_TOKEN lalu jalankan ulang."
            ) from exc
        raise


def jobs_of(run_id: int) -> list[dict]:
    return get(f"{API}/actions/runs/{run_id}/jobs?per_page=50").get("jobs", [])


def artifacts_of(run_id: int) -> list[dict]:
    return get(f"{API}/actions/runs/{run_id}/artifacts").get("artifacts", [])


def main() -> int:
    runs = get(f"{API}/actions/runs?per_page=20").get("workflow_runs", [])
    relevant = [run for run in runs if run.get("path", "").split("/")[-1] in WORKFLOW_FILES]

    lines: list[str] = []
    lines.append("# Bukti Run Remote — CI di GitHub Actions")
    lines.append("")
    lines.append("Dokumen ini **dihasilkan otomatis** oleh "
                 "`tool/fetch_ci_evidence.py` dari GitHub REST API.")
    lines.append(f"Waktu pengambilan: {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M UTC')}")
    lines.append(f"Repository: `{REPO}`")
    lines.append("")

    if not relevant:
        lines.append("## Status: BELUM ADA RUN")
        lines.append("")
        lines.append(
            "API mengembalikan **0 run** untuk workflow di repository ini. "
            "Artinya pipeline belum pernah dijalankan — bukan berarti hijau."
        )
        lines.append("")
        lines.append("Langkah agar ada run: commit + push ke `main`, atau jalankan "
                     "manual lewat tab Actions (`workflow_dispatch`).")
        lines.append("")
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"Tidak ada run. Ditulis: {OUT}")
        return 0

    lines.append("## Ringkasan run terakhir")
    lines.append("")
    lines.append("| Workflow | Commit | Status | Conclusion | Durasi | URL |")
    lines.append("|---|---|---|---|---|---|")
    for run in relevant[:10]:
        started = run.get("run_started_at")
        updated = run.get("updated_at")
        duration = "—"
        if started and updated:
            fmt = "%Y-%m-%dT%H:%M:%SZ"
            try:
                delta = datetime.strptime(updated, fmt) - datetime.strptime(started, fmt)
                duration = f"{int(delta.total_seconds())} s"
            except ValueError:
                pass
        lines.append(
            f"| {run.get('name')} | `{run.get('head_sha', '')[:7]}` "
            f"| {run.get('status')} | {run.get('conclusion')} "
            f"| {duration} | {run.get('html_url')} |"
        )
    lines.append("")

    latest = relevant[0]
    run_id = latest["id"]
    lines.append(f"## Detail run terakhir (`{latest.get('name')}`)")
    lines.append("")
    lines.append(f"- Commit: `{latest.get('head_sha')}`")
    lines.append(f"- Event: `{latest.get('event')}`")
    lines.append(f"- Branch: `{latest.get('head_branch')}`")
    lines.append(f"- URL: {latest.get('html_url')}")
    lines.append("")

    lines.append("### Job & step")
    lines.append("")
    lines.append("| Job | Conclusion | Step | Conclusion |")
    lines.append("|---|---|---|---|")
    for job in jobs_of(run_id):
        steps = job.get("steps") or [{"name": "—", "conclusion": "—"}]
        for index, step in enumerate(steps):
            job_name = job.get("name") if index == 0 else ""
            job_conc = job.get("conclusion") if index == 0 else ""
            lines.append(
                f"| {job_name} | {job_conc} | {step.get('name')} | {step.get('conclusion')} |"
            )
    lines.append("")

    lines.append("### Artefak")
    lines.append("")
    artifacts = artifacts_of(run_id)
    if artifacts:
        lines.append("| Nama | Ukuran | Kedaluwarsa |")
        lines.append("|---|---:|---|")
        for art in artifacts:
            size_mb = art.get("size_in_bytes", 0) / (1024 * 1024)
            lines.append(f"| {art.get('name')} | {size_mb:.1f} MB | {art.get('expires_at')} |")
    else:
        lines.append("Tidak ada artefak pada run ini.")
    lines.append("")

    lines.append("## Catatan")
    lines.append("")
    lines.append("- Hash artefak CI tidak dicantumkan di sini karena unduhan artefak "
                 "butuh autentikasi; hash build lokal ada di `local-build.txt` dan "
                 "hash artefak CI dicetak di log step \"Catat versi dan hash artefak\".")
    lines.append("- Kalau conclusion bukan `success`, lihat log step yang merah — "
                 "jangan menghapus pemeriksaan agar hijau.")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(relevant)} run ditemukan. Ditulis: {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
