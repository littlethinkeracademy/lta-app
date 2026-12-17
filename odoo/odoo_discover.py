"""
Odoo discovery for the LTA app.

Connects to Odoo 18 with a read-only API user and writes a report of HOW your
students, parents and classes are stored: installed modules, candidate models,
record COUNTS and field names.

It does NOT read or print any personal data (no names, phones, emails).
The report is safe to share with Claude.

Usage:
    1. Copy ../.env.example to ../.env and fill in the ODOO_* values.
    2. python odoo_discover.py
    3. Share the file docs/odoo-discovery-report.md
"""
import os
import sys
import xmlrpc.client
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "odoo-discovery-report.md"

# Words that usually appear in model names for students, parents, classes.
KEYWORDS = [
    "student", "child", "kid", "pupil", "parent", "guardian", "family",
    "class", "grade", "batch", "course", "school", "education", "admission",
    "enrol", "enroll", "branch", "campus", "academic", "op.",
]
# Field types worth showing; we skip computed UI noise.
SHOW_TYPES = {
    "char", "text", "date", "datetime", "boolean", "integer", "float",
    "selection", "many2one", "one2many", "many2many", "binary", "image", "html",
}


def load_env():
    env_file = ROOT / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))
    need = ["ODOO_URL", "ODOO_DB", "ODOO_USER", "ODOO_API_KEY"]
    missing = [k for k in need if not os.environ.get(k)]
    if missing:
        sys.exit(f"Missing in .env: {', '.join(missing)}")
    return {k: os.environ[k] for k in need}


def main():
    cfg = load_env()
    url = cfg["ODOO_URL"].rstrip("/")
    print(f"Connecting to {url} (database: {cfg['ODOO_DB']}) ...")
    common = xmlrpc.client.ServerProxy(f"{url}/xmlrpc/2/common", allow_none=True)
    try:
        version = common.version()
        uid = common.authenticate(cfg["ODOO_DB"], cfg["ODOO_USER"], cfg["ODOO_API_KEY"], {})
    except Exception as e:  # network, SSL, or API not allowed on this plan
        sys.exit(f"Could not connect: {e}\n"
                 "If you use Odoo Online, the external API may need a higher plan. "
                 "Check the URL, database name and API key.")
    if not uid:
        sys.exit("Login failed: check ODOO_USER and ODOO_API_KEY.")
    models = xmlrpc.client.ServerProxy(f"{url}/xmlrpc/2/object", allow_none=True)

    def call(model, method, args, kw=None):
        return models.execute_kw(cfg["ODOO_DB"], uid, cfg["ODOO_API_KEY"], model, method, args, kw or {})

    lines = [f"# Odoo discovery report",
             f"Generated {datetime.now():%Y-%m-%d %H:%M} · Odoo server {version.get('server_version')}",
             "", "No personal data is included: only model names, field names and record counts.", ""]

    # 1. Installed modules that look relevant
    try:
        mods = call("ir.module.module", "search_read",
                    [[["state", "=", "installed"]]], {"fields": ["name", "shortdesc"]})
    except Exception as e:
        mods = []
        lines += [f"_Could not list modules ({e})._", ""]
    rel_mods = [m for m in mods if any(k.strip(".") in (m["name"] + " " + (m["shortdesc"] or "")).lower() for k in KEYWORDS)]
    lines += ["## Installed modules that look relevant", ""]
    lines += [f"- `{m['name']}` — {m['shortdesc']}" for m in sorted(rel_mods, key=lambda m: m["name"])] or ["- none found"]
    lines += ["", f"Total installed modules: {len(mods)}", ""]

    # 2. Candidate models
    domain = ["|"] * (len(KEYWORDS) - 1) + [["model", "ilike", k] for k in KEYWORDS]
    cand = call("ir.model", "search_read", [domain], {"fields": ["model", "name", "transient"]})
    cand = [c for c in cand if not c["transient"]]
    # Always include contacts and companies (parents are often res.partner; branches often res.company)
    for extra in ["res.partner", "res.company", "hr.employee"]:
        if not any(c["model"] == extra for c in cand):
            found = call("ir.model", "search_read", [[["model", "=", extra]]], {"fields": ["model", "name", "transient"]})
            cand += found

    lines += ["## Candidate models", "", "| Model | Name | Records |", "|---|---|---|"]
    counts = {}
    for c in sorted(cand, key=lambda c: c["model"]):
        try:
            n = call(c["model"], "search_count", [[]])
        except Exception:
            n = "no access"
        counts[c["model"]] = n
        lines.append(f"| `{c['model']}` | {c['name']} | {n} |")
    lines.append("")

    # 3. Fields of models that actually hold records
    lines += ["## Fields", ""]
    for c in sorted(cand, key=lambda c: c["model"]):
        n = counts.get(c["model"])
        if not isinstance(n, int) or n == 0:
            continue
        try:
            fields = call(c["model"], "fields_get", [], {"attributes": ["string", "type", "relation", "required", "store"]})
        except Exception as e:
            lines += [f"### `{c['model']}`", f"_Could not read fields ({e})._", ""]
            continue
        rows = []
        for fname, f in sorted(fields.items()):
            if f.get("type") not in SHOW_TYPES or not f.get("store", True):
                continue
            if fname.startswith(("message_", "activity_", "website_", "__")):
                continue
            rel = f" → `{f['relation']}`" if f.get("relation") else ""
            req = " (required)" if f.get("required") else ""
            rows.append(f"| `{fname}` | {f.get('string', '')} | {f['type']}{rel}{req} |")
        lines += [f"### `{c['model']}` — {n} records", "", "| Field | Label | Type |", "|---|---|---|"] + rows + [""]

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Done. Report written to {OUT}")
    print("Open it, check it contains no personal data, then share it with Claude.")


if __name__ == "__main__":
    main()
