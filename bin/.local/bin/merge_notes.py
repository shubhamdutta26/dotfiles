#!/usr/bin/env python3
"""Combine selected Zettlr Markdown folders into an EPUB-ready Markdown book.

Each selected folder becomes a level-1 chapter. Each note's YAML `title`
becomes a level-2 subchapter. Existing ATX headings in notes move down
by two levels, so a note's `# Section` becomes `### Section`.
"""

import argparse
import re
from pathlib import Path

import yaml


FENCE_START = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
ATX_HEADING = re.compile(r"^( {0,3})(#{1,6})([ \t]+|$)(.*)$")


def load_note(path: Path) -> tuple[str, str]:
    """Return (YAML title, Markdown body), excluding opening front matter."""
    lines = path.read_text(encoding="utf-8-sig").splitlines()
    if not lines or lines[0].strip() != "---":
        raise ValueError(f"Missing opening YAML front matter: {path}")

    closing = next(
        (i for i in range(1, len(lines)) if lines[i].strip() in ("---", "...")),
        None,
    )
    if closing is None:
        raise ValueError(f"Unclosed YAML front matter: {path}")

    try:
        metadata = yaml.safe_load("\n".join(lines[1:closing]))
    except yaml.YAMLError as exc:
        raise ValueError(f"Invalid YAML in {path}: {exc}") from exc

    if not isinstance(metadata, dict):
        raise ValueError(f"YAML header must contain fields: {path}")

    title = metadata.get("title")
    if not isinstance(title, str) or not title.strip():
        raise ValueError(f"Missing or non-text YAML 'title': {path}")

    title = " ".join(title.split())
    body = "\n".join(lines[closing + 1 :]).strip()
    return title, body


def shift_note_headings(body: str, note_title: str) -> str:
    """Increase note ATX headings by two; leave fenced code untouched."""
    result = []
    fence_char = None
    fence_length = 0
    first_content_seen = False

    for line in body.splitlines():
        fence = FENCE_START.match(line)
        if fence_char is not None:
            # A closing fence must use the same character and no info string.
            if fence and fence.group(1)[0] == fence_char:
                marker = fence.group(1)
                if len(marker) >= fence_length and not fence.group(2).strip():
                    fence_char = None
            result.append(line)
            first_content_seen = True
            continue

        if fence:
            fence_char = fence.group(1)[0]
            fence_length = len(fence.group(1))
            result.append(line)
            first_content_seen = True
            continue

        heading = ATX_HEADING.match(line)
        if heading:
            level = len(heading.group(2))
            heading_text = heading.group(4).strip()
            bare_text = re.sub(r"[ \t]+#+[ \t]*$", "", heading_text).strip()

            # Avoid repeating the YAML title if a note starts with that H1.
            if not first_content_seen and level == 1 and bare_text == note_title:
                first_content_seen = True
                continue

            new_level = min(level + 2, 6)  # Markdown has at most 6 levels.
            line = f"{'#' * new_level} {heading_text}"

        if line.strip():
            first_content_seen = True
        result.append(line)

    return "\n".join(result).strip()


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Combine selected Markdown folders into a book with YAML note titles."
    )
    parser.add_argument(
        "directories", nargs="+", type=Path,
        help="Folders to include, in chapter order (subfolders included)",
    )
    parser.add_argument(
        "-o", "--output", type=Path, required=True,
        help="Destination for the combined Markdown file",
    )
    args = parser.parse_args()

    output = args.output.expanduser().resolve()
    seen = set()
    chapters = []

    # Load and validate everything before writing the output file.
    for directory in args.directories:
        root = directory.expanduser().resolve()
        if not root.is_dir():
            parser.error(f"Directory not found: {root}")

        chapter_notes = []
        paths = sorted(
            (p for p in root.rglob("*") if p.is_file() and p.suffix.lower() == ".md"),
            key=lambda p: p.relative_to(root).as_posix().casefold(),
        )

        for path in paths:
            canonical = path.resolve()
            if canonical == output or canonical in seen:
                continue
            seen.add(canonical)
            try:
                title, body = load_note(path)
            except (OSError, UnicodeError, ValueError) as exc:
                parser.error(str(exc))
            chapter_notes.append((title, shift_note_headings(body, title)))

        if chapter_notes:
            chapters.append((root.name, chapter_notes))
        else:
            print(f"Skipping folder with no new Markdown notes: {root}")

    if not chapters:
        parser.error("No Markdown notes found in the selected folders.")

    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", encoding="utf-8") as merged:
        for chapter_name, notes in chapters:
            merged.write(f"# {chapter_name}\n\n")
            print(f"Chapter: {chapter_name} ({len(notes)} notes)")
            for title, body in notes:
                merged.write(f"## {title}\n\n")
                if body:
                    merged.write(f"{body}\n\n")

    print(f"\nMerged {sum(len(notes) for _, notes in chapters)} notes")
    print(f"Output: {output}")


if __name__ == "__main__":
    main()
