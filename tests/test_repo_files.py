"""Offline checks for the repo files. Run with: pytest -q"""
import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", "zabbix-docker", "out", "__pycache__", ".pytest_cache"}

TICKET_HEADER = (
    "ticket_id,opened,source_alert,host,service,severity,impact,summary,"
    "actions_taken,diagnostics_file,escalated_to,escalation_time,status,"
    "resolved,resolution_notes,kb_article"
).split(",")
CHANGE_HEADER = (
    "change_id,date,description,reason,risk,rollback,approved_by,"
    "implemented_by,result"
).split(",")


def repo_files():
    for path in ROOT.rglob("*"):
        if path.is_file() and not any(part in SKIP_DIRS for part in path.relative_to(ROOT).parts):
            yield path


def read(path):
    return path.read_text(encoding="utf-8")


def check_csv(rel, header):
    with open(ROOT / rel, newline="", encoding="utf-8") as fh:
        rows = [r for r in csv.reader(fh) if any(cell.strip() for cell in r)]
    assert rows, f"{rel} is empty"
    assert rows[0] == header, f"{rel} header mismatch"
    assert len(rows) == 1, f"{rel} must have zero data rows"


def test_ticket_log_header_only():
    check_csv("tickets/incident-ticket-log.csv", TICKET_HEADER)


def test_change_log_header_only():
    check_csv("changes/change-log.csv", CHANGE_HEADER)


def test_no_em_or_en_dashes():
    bad = [str(p.relative_to(ROOT)) for p in repo_files()
           if "\u2014" in read(p) or "\u2013" in read(p)]
    assert not bad, f"long dashes found in: {bad}"


SECRET_PATTERNS = [
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    re.compile(r"\b(?:ghp|gho|ghs|ghu|github_pat)_[A-Za-z0-9_]{20,}"),
    re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{10,}"),
    re.compile(r"(?i)password\s*[=:]\s*['\"]?[^\s'\"<>]{4,}"),
    re.compile(r"\b(?=[A-Za-z0-9]*\d)(?=[A-Za-z0-9]*[A-Za-z])[A-Za-z0-9]{32,}\b"),
]


def test_no_secret_looking_strings():
    hits = []
    for p in repo_files():
        if p.name == "test_repo_files.py":
            continue
        text = read(p)
        for pat in SECRET_PATTERNS:
            if pat.search(text):
                hits.append(f"{p.relative_to(ROOT)}: {pat.pattern}")
    assert not hits, hits


def test_env_example_placeholders_only():
    lines = [l for l in read(ROOT / ".env.example").splitlines()
             if l.strip() and not l.startswith("#")]
    values = dict(l.split("=", 1) for l in lines)
    assert set(values) == {"ZBX_REPO_TAG", "ZABBIX_WEB_PORT", "ZABBIX_SERVER_IP", "VM_NAME"}
    assert values["ZBX_REPO_TAG"] == "7.0.32"
    assert values["ZABBIX_SERVER_IP"] == "" and values["VM_NAME"] == ""


def test_gitignore():
    entries = set(read(ROOT / ".gitignore").split())
    for item in (".env", "zabbix-docker/", "out/", "*.log"):
        assert item in entries


def test_readme_neutral():
    text = read(ROOT / "README.md")
    assert "have not been run" not in text.lower()
    assert not re.search(r"(?im)^#+\s*status\b", text), "README must not have a Status section"
    assert len(text.splitlines()) <= 25


def test_shell_scripts():
    scripts = sorted((ROOT / "scripts").glob("*.sh"))
    assert len(scripts) == 5
    for s in scripts:
        text = read(s)
        assert text.startswith("#!/usr/bin/env bash\n"), s.name
        assert "set -euo pipefail" in text, s.name
        assert not re.search(r"rm\s+-rf\s+/(\s|$)", text), s.name
    assert "--yes" in read(ROOT / "scripts/trigger-test-alert.sh")


def test_setup_clones_upstream_and_no_compose_copied():
    text = read(ROOT / "scripts/setup-zabbix.sh")
    assert 'git clone --depth 1 --branch "$ZBX_REPO_TAG" "$UPSTREAM_URL"' in text
    assert 'UPSTREAM_URL="https://github.com/zabbix/zabbix-docker"' in text
    assert "7.0.32" not in text, "pin must live only in .env.example"
    copied = [p for p in repo_files() if p.name.startswith(("compose", "docker-compose"))]
    assert not copied, copied


def test_no_banned_tools():
    banned = re.compile(r"(?i)servicenow|sciencelogic|solarwinds|prometheus|grafana")
    hits = [str(p.relative_to(ROOT)) for p in repo_files()
            if p.name != "test_repo_files.py" and banned.search(read(p))]
    assert not hits, hits


def test_run_md_has_numbered_steps():
    text = read(ROOT / "RUN.md")
    for n in range(1, 15):
        assert re.search(rf"(?m)^### {n}\. ", text), f"RUN.md step {n} missing"
    assert "What you may say on your resume after this" in text


EXPECTED_SERVICES = ["mysql-server", "server-db-init", "zabbix-server", "zabbix-web-nginx-mysql"]


def test_start_brings_up_only_four_services():
    text = read(ROOT / "scripts/setup-zabbix.sh")
    m = re.search(r"(?m)^ZABBIX_SERVICES=\(([^)]*)\)", text)
    assert m, "ZABBIX_SERVICES array not found"
    assert m.group(1).split() == EXPECTED_SERVICES
    up_lines = [l.strip() for l in text.splitlines() if re.search(r"\bcompose up\b", l)]
    assert up_lines == ['compose up -d "${ZABBIX_SERVICES[@]}"'], up_lines
    down_lines = [l.strip() for l in text.splitlines() if re.search(r"\bcompose down\b", l)]
    assert down_lines == ["compose down -v"], down_lines
    assert 'docker compose -f compose.yaml "$@"' in text
    assert 'ZABBIX_WEB_NGINX_HTTP_PORT="${ZABBIX_WEB_PORT}"' in text
    assert re.search(r"(?m)^\s*ZABBIX_WEB_NGINX_HTTPS_PORT=8443 \\$", text)
