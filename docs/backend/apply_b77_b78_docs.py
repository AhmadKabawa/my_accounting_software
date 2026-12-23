#!/usr/bin/env python3
"""Adds the B-77/B-78 contract and statuses to the three large docs. Safe to run twice."""
from pathlib import Path

here = Path(__file__).resolve().parent
marker = "<!-- b77-b78-contract -->"


def read(name):
    with open(here / name, encoding="utf-8", newline="") as f:
        return f.read()


def write(name, text):
    with open(here / name, "w", encoding="utf-8", newline="") as f:
        f.write(text)


body = read("B77_B78_CONTRACT.md").split("\n", 1)[1].strip()

requests = read("BACKEND_REQUESTS.md")
done = "**منفَّذ على مشروع الاختبار + مختبَر SQL — غير متحقَّق REST/JWT.** العقد: [B77_B78_CONTRACT](B77_B78_CONTRACT.md)."
for old in (
    "**مفتوح.** التنفيذ بغير العملة الأساسية موقوف في التطبيق حتى توفر المعاينة.",
    "**مفتوح.** مطلوب لمصفوفة اللون × المقاس بالسعر والكمية والتكلفة.",
):
    new = f"{done} {old.split('** ', 1)[1]}"
    if new in requests:
        continue
    if old not in requests:
        raise SystemExit(f"status line not found: {old}")
    requests = requests.replace(old, new)
write("BACKEND_REQUESTS.md", requests)

for name in ("DATA_MODEL.md", "SUPABASE_API_INTEGRATION.md"):
    text = read(name)
    if marker not in text:
        title = "## B-77 / B-78 — معاينة التكلفة وأرقام المتغيرات"
        write(name, f"{text.rstrip()}\n\n{marker}\n{title}\n\n{body}\n")
print("done")
