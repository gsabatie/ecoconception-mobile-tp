#!/usr/bin/env python3
"""Analyse d'une capture réseau d'UF exportée en HAR (Proxyman, Charles, mitmproxy, navigateurs)
ou en CSV (Proxyman : Export > CSV).

Usage : python3 tools/analyse_uf.py <capture.har|capture.csv>

Sortie Markdown : totaux, tableau par hôte, top 5 des réponses les plus lourdes,
GET en double sur la même URL. Bibliothèque standard uniquement.

Le CSV Proxyman ne donne que la taille des corps : sans les en-têtes HTTP, le total
« transféré » est plus bas que celui du HAR de la même capture.
"""
import csv
import json
import sys
from collections import Counter, defaultdict
from urllib.parse import urlsplit

# Colonnes de l'export CSV Proxyman, lues par nom (leur position change selon les versions).
CSV_URL = "URL"
CSV_METHOD = "Method"
CSV_STATUS = "Status Code"
CSV_BODY = "Response Body Size (bytes)"  # corps décompressé
CSV_COMPRESSED = "Compressed Response Size (bytes)"  # corps sur le réseau, 0 si non compressé
CSV_COLUMNS = (CSV_URL, CSV_METHOD, CSV_STATUS, CSV_BODY, CSV_COMPRESSED)


def fail(reason):
    print(f"Erreur : {reason}", file=sys.stderr)
    sys.exit(1)


def header(entry_headers, name):
    for item in entry_headers or []:
        if item.get("name", "").lower() == name:
            return item.get("value", "")
    return ""


def make_row(url, method, status, transferred, decoded, compressed):
    return {
        "host": urlsplit(url).netloc or "(inconnu)",
        "method": method or "?",
        "url": url,
        "status": status,
        "transferred": transferred,
        "decoded": decoded,
        "compressed": compressed,
    }


def parse_har_entry(entry):
    request = entry.get("request", {})
    response = entry.get("response", {})
    content = response.get("content", {}) or {}
    decoded = max(content.get("size", 0) or 0, 0)
    body = response.get("bodySize", -1)
    transferred = body if isinstance(body, int) and body >= 0 else decoded
    headers_size = response.get("headersSize", -1)
    if isinstance(headers_size, int) and headers_size >= 0:
        transferred += headers_size
    return make_row(
        request.get("url", ""),
        request.get("method"),
        response.get("status", 0),
        transferred,
        decoded,
        bool(header(response.get("headers"), "content-encoding")),
    )


def to_int(value):
    try:
        return max(int(float(value)), 0)
    except (TypeError, ValueError):
        return 0


def parse_csv_row(line):
    decoded = to_int(line[CSV_BODY])
    compressed = to_int(line[CSV_COMPRESSED])
    return make_row(
        line[CSV_URL],
        line[CSV_METHOD],
        to_int(line[CSV_STATUS]),
        compressed or decoded,
        decoded,
        compressed > 0,
    )


def load_har(path):
    with open(path, encoding="utf-8") as f:
        har = json.load(f)
    entries = har.get("log", {}).get("entries") if isinstance(har, dict) else None
    if entries is None:
        fail("pas de log.entries dans le fichier (est-ce bien un HAR ?)")
    return [parse_har_entry(e) for e in entries], har["log"].get("comment")


def load_csv(path):
    # utf-8-sig : tolère le BOM qu'Excel ou Numbers ajoutent en réenregistrant le fichier.
    with open(path, encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        missing = [c for c in CSV_COLUMNS if c not in (reader.fieldnames or [])]
        if missing:
            fail(f"colonnes absentes : {', '.join(missing)} (est-ce bien un export CSV Proxyman ?)")
        rows = [parse_csv_row(line) for line in reader]
    return rows, "Export CSV Proxyman : tailles des corps seulement, sans les en-têtes HTTP."


def ko(n):
    return f"{n / 1024:.1f}".replace(".", ",")


def main(argv):
    if len(argv) != 2:
        print("Usage : python3 tools/analyse_uf.py <capture.har|capture.csv>", file=sys.stderr)
        return 2
    path = argv[1]
    try:
        rows, comment = load_csv(path) if path.lower().endswith(".csv") else load_har(path)
    except FileNotFoundError:
        fail(f"fichier introuvable : {path}")
    except json.JSONDecodeError as e:
        fail(f"JSON invalide ({e.msg}, ligne {e.lineno})")
    except csv.Error as e:
        fail(f"CSV invalide ({e})")
    except UnicodeDecodeError:
        fail("fichier non UTF-8")
    except OSError as e:
        fail(str(e))

    if not rows:
        print("Aucune requête dans la capture")
        return 0

    total = sum(r["transferred"] for r in rows)
    decoded = sum(r["decoded"] for r in rows)

    print(f"# Analyse de l'UF : {path}\n")
    if comment:
        print(f"> {comment}\n")
    print(f"- Requêtes : {len(rows)}")
    print(f"- Transféré : {ko(total)} Ko")
    print(f"- Décompressé : {ko(decoded)} Ko")
    print(f"- Réponses 304 : {sum(1 for r in rows if r['status'] == 304)}\n")

    print("## Par hôte\n")
    print("| Hôte | Requêtes | Ko transférés | % compressé | 304 |")
    print("|---|---:|---:|---:|---:|")
    by_host = defaultdict(list)
    for r in rows:
        by_host[r["host"]].append(r)
    for host, items in sorted(by_host.items(), key=lambda kv: -sum(r["transferred"] for r in kv[1])):
        compressed = 100 * sum(1 for r in items if r["compressed"]) / len(items)
        not_modified = sum(1 for r in items if r["status"] == 304)
        print(f"| {host} | {len(items)} | {ko(sum(r['transferred'] for r in items))} | {compressed:.0f} % | {not_modified} |")

    print("\n## Top 5 des réponses les plus lourdes\n")
    print("| Méthode | URL | Statut | Ko transférés | Compressé |")
    print("|---|---|---:|---:|---|")
    for r in sorted(rows, key=lambda r: -r["transferred"])[:5]:
        print(f"| {r['method']} | {r['url']} | {r['status']} | {ko(r['transferred'])} | {'oui' if r['compressed'] else 'non'} |")

    print("\n## GET en double\n")
    duplicates = Counter(r["url"] for r in rows if r["method"] == "GET")
    duplicates = [(url, n) for url, n in duplicates.most_common() if n > 1]
    if duplicates:
        print("| URL | Nombre |")
        print("|---|---:|")
        for url, n in duplicates:
            print(f"| {url} | {n} |")
    else:
        print("Aucun GET en double.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
