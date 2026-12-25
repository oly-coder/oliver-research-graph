#!/usr/bin/env python3
"""Scan an Obsidian vault and write data/nodes.csv and data/edges.csv.

Standard library only. Usage:
  python scan_obsidian.py
  python scan_obsidian.py --push
"""

import csv
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict
from itertools import combinations
from pathlib import Path

# === EDIT THIS PATH ===
VAULT_DIR = Path(r"C:\Users\Oliver\Path\To\ObsidianVault")
REPO_DIR = Path(__file__).resolve().parent

OUT_DIR = REPO_DIR / "data"
SKIP_DIRS = {".obsidian", ".trash", ".git", "node_modules"}

TAG_RE = re.compile(r"(?<![\w#])#([A-Za-zÀ-ỹ0-9_-]+(?:/[A-Za-zÀ-ỹ0-9_-]+)?)")
HEX_RE = re.compile(r"^(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$")


def strip_code(text: str) -> str:
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"~~~.*?~~~", " ", text, flags=re.S)
    return re.sub(r"`[^`]*`", " ", text)


def split_frontmatter(text: str):
    if not text.startswith("---"):
        return "", text
    parts = text.split("---", 2)
    if len(parts) < 3:
        return "", text
    return parts[1], parts[2]


def parse_frontmatter_tags(fm: str):
    tags = []
    if not fm:
        return tags
    inline = re.search(r"^tags:\s*\[([^\]]*)\]", fm, re.M)
    if inline:
        tags += [t.strip().strip("'\"#") for t in inline.group(1).split(",") if t.strip()]
    single = re.search(r"^tags:[ \t]*([^\[\n][^\n]*)$", fm, re.M)
    if single and not inline:
        value = single.group(1).strip().strip("'\"")
        if value and value not in {"|", ">"}:
            tags += [t.strip().strip("'\"#") for t in re.split(r"[,\s]+", value) if t.strip()]
    block = re.search(r"^tags:\s*\n((?:[ \t]*-[^\n]*\n?)+)", fm, re.M)
    if block:
        for line in block.group(1).splitlines():
            item = line.strip()
            if item.startswith("-"):
                tag = item[1:].strip().strip("'\"#")
                if tag:
                    tags.append(tag)
    return tags


def normalize_tag(tag: str):
    tag = tag.strip().lstrip("#").strip()
    if not tag or HEX_RE.fullmatch(tag):
        return None
    if "/" in tag:
        domain, keyword = tag.split("/", 1)
        keyword = keyword.split("/")[-1]
    else:
        domain, keyword = "", tag
    keyword = keyword.strip()
    if len(keyword) < 2 or keyword.isdigit():
        return None
    return domain.strip(), keyword


def label_of(kw_id: str) -> str:
    return kw_id.replace("-", " ").replace("_", " ").strip()


def main() -> None:
    if not VAULT_DIR.is_dir():
        sys.exit(f"Vault not found: {VAULT_DIR}\nEdit VAULT_DIR at the top of scan_obsidian.py.")

    docs = []
    keyword_domain = {}
    keyword_notes = defaultdict(set)
    co_occur = Counter()

    for root, dirs, files in os.walk(VAULT_DIR):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and not d.startswith(".")]
        for fname in files:
            if not fname.endswith(".md"):
                continue
            fpath = Path(root) / fname
            raw = fpath.read_text(encoding="utf-8", errors="ignore")
            fm, body = split_frontmatter(raw)
            clean_body = strip_code(body)
            rel_parts = fpath.relative_to(VAULT_DIR).parts
            folder_domain = rel_parts[0] if len(rel_parts) > 1 else "General"

            raw_tags = set(parse_frontmatter_tags(fm)) | set(TAG_RE.findall(clean_body))
            note_kws = set()
            for tag in raw_tags:
                parsed = normalize_tag(tag)
                if not parsed:
                    continue
                dom, kw = parsed
                kw_id = kw.lower()
                domain = (dom or folder_domain).replace("-", " ").replace("_", " ").strip().title() or "General"
                keyword_domain.setdefault(kw_id, domain)
                keyword_notes[kw_id].add(fpath.stem)
                note_kws.add(kw_id)

            for a, b in combinations(sorted(note_kws), 2):
                co_occur[(a, b)] += 1
            docs.append(strip_code(raw).lower())

    mentions = Counter()
    for kw_id in keyword_domain:
        term = label_of(kw_id)
        pattern = re.compile(rf"(?<!\w){re.escape(term)}(?!\w)", re.IGNORECASE)
        total = sum(len(pattern.findall(text)) for text in docs)
        mentions[kw_id] = max(total, len(keyword_notes[kw_id]))

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with (OUT_DIR / "nodes.csv").open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["id", "label", "domain", "mentions", "notes"])
        for kw_id, count in mentions.most_common():
            notes_str = "|".join(sorted(keyword_notes[kw_id])[:15])
            writer.writerow([kw_id, label_of(kw_id).title(), keyword_domain[kw_id], count, notes_str])

    edges = {}
    for (a, b), weight in co_occur.items():
        dom = keyword_domain[a] if keyword_domain[a] == keyword_domain[b] else "Cross-domain"
        edges[(a, b)] = (dom, weight)

    by_domain = defaultdict(list)
    for kw_id, dom in keyword_domain.items():
        by_domain[dom].append(kw_id)
    for dom, kws in by_domain.items():
        ordered = sorted(kws, key=lambda k: mentions[k], reverse=True)
        hub = ordered[0]
        for other in ordered[1:]:
            pair = tuple(sorted((hub, other)))
            if pair not in edges:
                edges[pair] = (dom, 1)

    with (OUT_DIR / "edges.csv").open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["source", "target", "domain", "weight"])
        for (a, b), (dom, weight) in sorted(edges.items()):
            writer.writerow([a, b, dom, weight])

    print(f"Done: {len(mentions)} keywords, {len(edges)} links -> {OUT_DIR}")

    if "--push" in sys.argv:
        subprocess.run(["git", "-C", str(REPO_DIR), "add", "data"], check=True)
        subprocess.run(["git", "-C", str(REPO_DIR), "commit", "-m", "Update research graph CSV"], check=False)
        subprocess.run(["git", "-C", str(REPO_DIR), "push"], check=True)


if __name__ == "__main__":
    main()
