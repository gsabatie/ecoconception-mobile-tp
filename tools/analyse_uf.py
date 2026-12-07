#!/usr/bin/env python3
"""Analyse d'une capture réseau d'UF exportée en HAR (Proxyman, Charles, mitmproxy, navigateurs).

Usage : python3 tools/analyse_uf.py <capture.har>

Sortie Markdown : totaux, tableau par hôte, top 5 des réponses les plus lourdes,
GET en double sur la même URL. Bibliothèque standard uniquement.
"""
import json
import sys
from collections import Counter, defaultdict
from urllib.parse import urlsplit


def fail(reason):
    print(f"Erreur : {reason}", file=sys.stderr)
    sys.exit(1)


def header(entry_headers, name):
    for item in entry_headers or []:
        if item.get("name", "").lower() == name:
            return item.get("value", "")
    return ""


def parse(entry):
    request = entry.get("request", {})
    response = entry.get("response", {})
    content = response.get("content", {}) or {}
    decoded = max(content.get("size", 0) or 0, 0)
    body = response.get("bodySize", -1)
    transferred = body if isinstance(body, int) and body >= 0 else decoded
    headers_size = response.get("headersSize", -1)
    if isinstance(headers_size, int) and headers_size >= 0:
        transferred += headers_size
    url = request.get("url", "")
    return {
        "host": urlsplit(url).netloc or "(inconnu)",
        "method": request.get("method", "?"),
        "url": url,
        "status": response.get("status", 0),
        "transferred": transferred,
        "decoded": decoded,
        "compressed": bool(header(response.get("headers"), "content-encoding")),
    }


def ko(n):
    return f"{n / 1024:.1f}".replace(".", ",")


def main(argv):
    if len(argv) != 2:
        print("Usage : python3 tools/analyse_uf.py <capture.har>", file=sys.stderr)
        return 2
    path = argv[1]
    try:
        with open(path, encoding="utf-8") as f:
            har = json.load(f)
    except FileNotFoundError:
        fail(f"fichier introuvable : {path}")
    except json.JSONDecodeError as e:
        fail(f"JSON invalide ({e.msg}, ligne {e.lineno})")
    except OSError as e:
        fail(str(e))

    entries = har.get("log", {}).get("entries") if isinstance(har, dict) else None
    if entries is None:
        fail("pas de log.entries dans le fichier (est-ce bien un HAR ?)")
    if not entries:
        print("Aucune requête dans la capture")
        return 0

    rows = [parse(e) for e in entries]
    total = sum(r["transferred"] for r in rows)
    decoded = sum(r["decoded"] for r in rows)

    print(f"# Analyse de l'UF : {path}\n")
    comment = har["log"].get("comment")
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
