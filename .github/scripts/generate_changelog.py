#!/usr/bin/env python3
"""Generate Markdown release notes from Conventional Commits.

Commits are read from Git between ``--from`` (exclusive) and ``--to``
(inclusive). Commits are grouped by Conventional Commit type, breaking changes
are promoted to the top, and commits that do not follow the convention are
skipped (their count is reported on stderr).

Only Git history is used; no text is invented or fetched from elsewhere.
"""

from __future__ import annotations

import argparse
import datetime as dt
import re
import subprocess
import sys
from typing import Iterator

SECTION_BY_TYPE = {
    "feat": "Features",
    "fix": "Bug Fixes",
    "perf": "Performance Improvements",
    "refactor": "Code Refactoring",
    "docs": "Documentation",
    "build": "Build System",
    "ci": "CI/CD",
    "test": "Tests",
    "chore": "Maintenance",
    "style": "Styling",
}

SECTION_ORDER = [
    "Breaking Changes",
    "Features",
    "Bug Fixes",
    "Performance Improvements",
    "Code Refactoring",
    "Documentation",
    "Build System",
    "CI/CD",
    "Tests",
    "Maintenance",
    "Styling",
    "Other Changes",
]

HEADER_RE = re.compile(
    r"^(?P<type>[A-Za-z][A-Za-z0-9-]*)"
    r"(?:\((?P<scope>[^()]*)\))?"
    r"(?P<breaking>!)?:"
    r"[ \t]*(?P<description>\S.*)$"
)
BREAKING_FOOTER_RE = re.compile(r"^BREAKING[ -]CHANGE:[ \t]*(?P<note>.*)$", re.IGNORECASE)

# Characters that could change Markdown structure if they came from a commit
# subject. Escaping them keeps release notes literal and safe.
MARKDOWN_ESCAPES = str.maketrans({character: f"\\{character}" for character in "\\`*_[]<>"})

LOG_FORMAT = "%H%x1f%s%x1f%b%x1e"
RECORD_SEPARATOR = "\x1e"
FIELD_SEPARATOR = "\x1f"


def git(*args: str) -> str:
    return subprocess.run(
        ["git", *args],
        check=True,
        capture_output=True,
        text=True,
    ).stdout


def validate_ref(ref: str) -> None:
    if not ref:
        return
    result = subprocess.run(
        ["git", "rev-parse", "--verify", "--quiet", f"{ref}^{{commit}}"],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        sys.exit(f"error: unknown Git ref: {ref}")


def parse_commits(revision_range: str) -> Iterator[tuple[str, str, str]]:
    output = git("log", "--no-merges", f"--format={LOG_FORMAT}", revision_range)
    for record in output.split(RECORD_SEPARATOR):
        record = record.strip("\n")
        if not record:
            continue
        sha, subject, body = record.split(FIELD_SEPARATOR, 2)
        yield sha, subject.strip(), body


def escape_markdown(text: str) -> str:
    return " ".join(text.split()).translate(MARKDOWN_ESCAPES)


def breaking_notes(body: str) -> list[str]:
    """Return the text of every BREAKING CHANGE / BREAKING-CHANGE footer."""
    notes: list[str] = []
    collecting = False
    for line in body.splitlines():
        footer = BREAKING_FOOTER_RE.match(line)
        if footer:
            notes.append(footer.group("note").strip())
            collecting = True
            continue
        if collecting and line[:1] in (" ", "\t") and line.strip():
            notes[-1] = f"{notes[-1]} {line.strip()}".strip()
            continue
        if line.strip():
            collecting = False
    return [note for note in notes if note]


def build_release_notes(args: argparse.Namespace) -> tuple[str, int, int]:
    revision_range = f"{args.from_ref}..{args.to_ref}" if args.from_ref else args.to_ref
    sections: dict[str, list[str]] = {name: [] for name in SECTION_ORDER}
    total = 0
    skipped = 0

    for sha, subject, body in parse_commits(revision_range):
        total += 1
        header = HEADER_RE.match(subject)
        if header is None:
            skipped += 1
            continue

        notes = breaking_notes(body)
        breaking = bool(header.group("breaking")) or bool(notes)
        section = "Breaking Changes" if breaking else SECTION_BY_TYPE.get(
            header.group("type").lower(), "Other Changes"
        )

        description = escape_markdown(header.group("description"))
        scope = header.group("scope")
        if scope:
            description = f"**{escape_markdown(scope)}:** {description}"
        if notes:
            description = f"{description} — {escape_markdown(' '.join(notes))}"

        if args.repo_url:
            reference = f"[{sha[:7]}]({args.repo_url.rstrip('/')}/commit/{sha})"
        else:
            reference = f"`{sha[:7]}`"
        sections[section].append(f"- {description} ({reference})")

    lines = [f"({args.date})"]
    for name in SECTION_ORDER:
        if sections[name]:
            lines.extend(["", f"## {name}", *sections[name]])
    entry_count = sum(len(entries) for entries in sections.values())
    if entry_count == 0:
        lines.extend(["", "_No changes recorded for this release._"])

    return "\n".join(lines) + "\n", total, skipped


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--from", dest="from_ref", default="", help="previous release ref (exclusive)")
    parser.add_argument("--to", dest="to_ref", required=True, help="release ref (inclusive)")
    parser.add_argument("--repo-url", default="", help="repository URL used for commit links")
    parser.add_argument("--output", default="", help="write Markdown to this file instead of stdout")
    parser.add_argument(
        "--date",
        default=dt.datetime.now(dt.timezone.utc).date().isoformat(),
        help="release date in YYYY-MM-DD form (defaults to today in UTC)",
    )
    args = parser.parse_args()

    validate_ref(args.from_ref)
    validate_ref(args.to_ref)

    notes, total, skipped = build_release_notes(args)
    if args.output:
        with open(args.output, "w", encoding="utf-8") as handle:
            handle.write(notes)
    else:
        sys.stdout.write(notes)

    print(
        f"changelog: {total} commits scanned, {skipped} non-conventional skipped",
        file=sys.stderr,
    )


if __name__ == "__main__":
    main()
