"""Tarik bukti run GitHub Actions lalu tulis docs/evidence/ci-run.md.

Kenapa skrip ini ada: bukti pipeline harus berasal dari API GitHub, bukan
dari ingatan atau salinan manual. Skrip menulis apa adanya — termasuk saat
run masih berjalan, gagal, atau belum ada run sama sekali.

Jalankan dari root repository (butuh Python 3.9+, tanpa dependency tambahan):
    python tool/fetch_ci_evidence.py

Kalau repository privat atau kena rate limit, set token:
    $env:GITHUB_TOKEN="ghp_..."   # PowerShell
    export GITHUB_TOKEN=ghp_...   # bash

Batas yang diketahui: unduhan log job dan unduhan artefak di GitHub API
mewajibkan autentikasi (401/403 tanpa token). Skrip ini karena itu memakai
`digest` artefak yang disediakan API (SHA-256 dari berkas ZIP artefak)
sebagai bukti integritas, dan mencatat bahwa hash APK/AAB individual
tercetak di log step "Catat versi dan hash artefak".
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
OUT_MD = pathlib.Path("13-week-13-ci-cd-automation/docs/evidence/ci-run.md")
OUT_JSON = pathlib.Path("13-week-13-ci-cd-automation/docs/evidence/ci-runs.json")
WORKFLOW_FILES = {"ci.yml", "flutter-ci.yml"}
MAX_RUNS = 5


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


def seconds_between(start: str | None, end: str | None) -> str:
    if not start or not end:
        return "—"
    fmt = "%Y-%m-%dT%H:%M:%SZ"
    try:
        delta = datetime.strptime(end, fmt) - datetime.strptime(start, fmt)
    except ValueError:
        return "—"
    return f"{int(delta.total_seconds())} s"


def jobs_of(run_id: int) -> list[dict]:
    return get(f"{API}/actions/runs/{run_id}/jobs?per_page=50").get("jobs", [])


def artifacts_of(run_id: int) -> list[dict]:
    return get(f"{API}/actions/runs/{run_id}/artifacts").get("artifacts", [])


def main() -> int:
    raw_runs = get(f"{API}/actions/runs?per_page=40").get("workflow_runs", [])
    relevant = [
        run for run in raw_runs
        if run.get("path", "").split("/")[-1] in WORKFLOW_FILES
    ][:MAX_RUNS]

    lines: list[str] = []
    lines.append("# Bukti Run Remote — CI di GitHub Actions")
    lines.append("")
    lines.append("Dokumen ini **dihasilkan otomatis** oleh `tool/fetch_ci_evidence.py` "
                 "dari GitHub REST API. Jangan diedit tangan.")
    lines.append("")
    lines.append(f"- Waktu pengambilan: {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M UTC')}")
    lines.append(f"- Repository: `{REPO}`")
    lines.append(f"- Data mentah: `docs/evidence/ci-runs.json`")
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
        OUT_MD.parent.mkdir(parents=True, exist_ok=True)
        OUT_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
        OUT_JSON.write_text(json.dumps({"workflow_runs": []}, indent=2), encoding="utf-8")
        print(f"Tidak ada run. Ditulis: {OUT_MD}")
        return 0

    lines.append("## Ringkasan run")
    lines.append("")
    lines.append("| Workflow | Commit | Event | Status | Conclusion | Durasi | URL |")
    lines.append("|---|---|---|---|---|---|---|")
    for run in relevant:
        lines.append(
            f"| {run.get('name')} | `{run.get('head_sha', '')[:7]}` "
            f"| {run.get('event')} | {run.get('status')} | {run.get('conclusion')} "
            f"| {seconds_between(run.get('run_started_at'), run.get('updated_at'))} "
            f"| {run.get('html_url')} |"
        )
    lines.append("")

    detail: list[dict] = []
    for run in relevant:
        run_id = run["id"]
        jobs = jobs_of(run_id)
        artifacts = artifacts_of(run_id)
        detail.append({"run": run, "jobs": jobs, "artifacts": artifacts})

        lines.append(f"## `{run.get('name')}` — `{run.get('head_sha', '')[:7]}`")
        lines.append("")
        lines.append(f"- Commit lengkap: `{run.get('head_sha')}`")
        lines.append(f"- Event: `{run.get('event')}` · branch `{run.get('head_branch')}` "
                     f"· attempt {run.get('run_attempt')}")
        lines.append(f"- Mulai: {run.get('run_started_at')} · selesai: {run.get('updated_at')}")
        lines.append(f"- URL: {run.get('html_url')}")
        lines.append("")

        lines.append("| Job | Conclusion | Mulai | Selesai | Durasi |")
        lines.append("|---|---|---|---|---|")
        for job in jobs:
            lines.append(
                f"| {job.get('name')} | {job.get('conclusion')} | {job.get('started_at')} "
                f"| {job.get('completed_at')} "
                f"| {seconds_between(job.get('started_at'), job.get('completed_at'))} |"
            )
        lines.append("")

        lines.append("<details><summary>Step per job</summary>")
        lines.append("")
        lines.append("| Job | # | Step | Conclusion |")
        lines.append("|---|---|---|---|")
        for job in jobs:
            for step in job.get("steps") or []:
                lines.append(
                    f"| {job.get('name')} | {step.get('number')} "
                    f"| {step.get('name')} | {step.get('conclusion')} |"
                )
        lines.append("")
        lines.append("</details>")
        lines.append("")

        lines.append("### Artefak")
        lines.append("")
        if artifacts:
            lines.append("| Nama | Ukuran | SHA-256 (digest ZIP artefak) | Kedaluwarsa |")
            lines.append("|---|---:|---|---|")
            for art in artifacts:
                digest = art.get("digest") or "—"
                lines.append(
                    f"| `{art.get('name')}` | {art.get('size_in_bytes')} B "
                    f"| `{digest}` | {art.get('expires_at')} |"
                )
        else:
            lines.append("Tidak ada artefak pada run ini.")
        lines.append("")

    lines.append("## Batas pengambilan bukti")
    lines.append("")
    lines.append("- `digest` di atas adalah SHA-256 dari **berkas ZIP artefak** yang "
                 "dihitung GitHub, bukan hash APK/AAB di dalamnya.")
    lines.append("- Unduhan log job dan unduhan artefak lewat API mewajibkan "
                 "autentikasi (401/403 tanpa token), sehingga skrip ini tidak "
                 "mengunduh keduanya. Hash APK/AAB individual tercetak di log step "
                 "**Catat versi dan hash artefak** pada job `Build APK & AAB`.")
    lines.append("- Hash artefak CI memang berbeda dari hash build lokal: build "
                 "Android tidak bit-reproducible. Yang sebanding adalah versi, "
                 "ukuran dalam orde sama, dan hasil test.")
    lines.append("")

    OUT_MD.parent.mkdir(parents=True, exist_ok=True)
    OUT_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
    OUT_JSON.write_text(
        json.dumps(
            {
                "repo": REPO,
                "fetched_at": datetime.now(timezone.utc).isoformat(),
                "runs": detail,
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    print(f"{len(relevant)} run ditemukan. Ditulis: {OUT_MD} dan {OUT_JSON}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
