#!/usr/bin/env python3
"""Merge selected Zettlr Markdown folders and build one EPUB with Pandoc.

Requirements (Arch Linux): sudo pacman -S --needed python python-yaml pandoc-cli
Run: python ~/build_zettlr_book.py
Edit the SETTINGS section to choose directories and output details.
"""

from pathlib import Path
import re
import subprocess
import sys
from datetime import datetime
import yaml


# ======================== SETTINGS: EDIT THESE ========================
NOTES_DIRECTORIES = [
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Antibody",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Cell based assays",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Chromatography",
    Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Developability",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Experimental concepts",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Experimental protocols",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Developability",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Flow cytometry",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Library screen",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Readings",
    #Path.home() / "Documents" / "01_Personal" / "01_Personal-notes" / "Recipes",
]

OUTPUT_DIRECTORY = Path.home() / "Zettlr" / "Export"
OUTPUT_BASENAME = "all-notes"   # -> all-notes.md and all-notes.epub
BOOK_TITLE = "My Personal Notes"
BOOK_AUTHOR = "Shubham Dutta"
BOOK_LANGUAGE = "en-US"
# =====================================================================


FENCE_RE = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
HEADING_RE = re.compile(r"^ {0,3}(#{1,6})(?:[ \t]+|$)(.*)$")


def read_note(path: Path) -> tuple[str, str]:
    """Get YAML title and Markdown body; remove YAML front matter."""
    lines = path.read_text(encoding="utf-8-sig").splitlines()
    if not lines or lines[0].strip() != "---":
        raise ValueError(f"Missing YAML front matter: {path}")

    end = next(
        (i for i in range(1, len(lines)) if lines[i].strip() in ("---", "...")),
        None,
    )
    if end is None:
        raise ValueError(f"Unclosed YAML front matter: {path}")

    try:
        metadata = yaml.safe_load("\n".join(lines[1:end]))
    except yaml.YAMLError as exc:
        raise ValueError(f"Invalid YAML front matter in {path}: {exc}") from exc

    if not isinstance(metadata, dict):
        raise ValueError(f"YAML front matter is not a mapping: {path}")

    title = metadata.get("title")
    if not isinstance(title, str) or not title.strip():
        raise ValueError(f"Missing or empty YAML 'title' field: {path}")

    return " ".join(title.split()), "\n".join(lines[end + 1:]).strip()


def format_body(body: str, yaml_title: str) -> str:
    """Shift ATX headings down two levels, without touching fenced code."""
    result = []
    fence_char = None
    fence_size = 0
    seen_content = False

    for line in body.splitlines():
        fence = FENCE_RE.match(line)
        if fence_char is not None:
            if fence and fence.group(1)[0] == fence_char:
                if len(fence.group(1)) >= fence_size and not fence.group(2).strip():
                    fence_char = None
            result.append(line)
            seen_content = True
            continue

        if fence:
            fence_char = fence.group(1)[0]
            fence_size = len(fence.group(1))
            result.append(line)
            seen_content = True
            continue

        match = HEADING_RE.match(line)
        if match:
            level = len(match.group(1))
            content = match.group(2).strip()
            plain_heading = re.sub(r"\s+#+\s*$", "", content).strip()

            # Avoid a repeated opening '# Title' that duplicates YAML title.
            if not seen_content and level == 1 and plain_heading.casefold() == yaml_title.casefold():
                seen_content = True
                continue

            line = f"{'#' * min(level + 2, 6)} {content}"

        if line.strip():
            seen_content = True
        result.append(line)

    return "\n".join(result).strip()


def build() -> None:
    if not NOTES_DIRECTORIES:
        raise ValueError("Add at least one directory to NOTES_DIRECTORIES.")
    if not OUTPUT_BASENAME or Path(OUTPUT_BASENAME).name != OUTPUT_BASENAME:
        raise ValueError("OUTPUT_BASENAME must be a simple filename without folders.")

    destination = OUTPUT_DIRECTORY.expanduser().resolve()
    date_prefix = datetime.now().strftime("%Y-%m-%d_%H-%M")
    filename = f"{date_prefix}_{OUTPUT_BASENAME}"
    
    merged_md = destination / f"{filename}.md"
    epub_file = destination / f"{filename}.epub"

    seen = set()
    chapters = []
    for directory in NOTES_DIRECTORIES:
        root = Path(directory).expanduser().resolve()
        if not root.is_dir():
            raise ValueError(f"Selected directory does not exist: {root}")

        paths = sorted(
            (p for p in root.rglob("*") if p.is_file() and p.suffix.lower() == ".md"),
            key=lambda p: p.relative_to(root).as_posix().casefold(),
        )

        notes = []
        for path in paths:
            canonical = path.resolve()
            if canonical == merged_md or canonical in seen:
                continue
            seen.add(canonical)
            title, body = read_note(path)
            notes.append((title, format_body(body, title)))

        if notes:
            chapters.append((root.name, notes))
        else:
            print(f"No new Markdown notes found in: {root}")

    if not chapters:
        raise ValueError("No Markdown notes found in the selected directories.")

    destination.mkdir(parents=True, exist_ok=True)
    with merged_md.open("w", encoding="utf-8") as out:
        for chapter, notes in chapters:
            out.write(f"# {chapter}\n\n")
            print(f"Chapter: {chapter} ({len(notes)} notes)")
            for title, body in notes:
                out.write(f"## {title}\n\n")
                if body:
                    out.write(f"{body}\n\n")

    print(f"\nMerged {sum(len(notes) for _, notes in chapters)} notes into {merged_md}")

    command = [
        "pandoc", str(merged_md),
        "--from=markdown-yaml_metadata_block",
        "--to=epub3",
        "--standalone",
        "--toc",
        "--toc-depth=2",
        "--split-level=2",
        "--metadata", f"title={BOOK_TITLE}",
        "--metadata", f"author={BOOK_AUTHOR}",
        "--metadata", f"lang={BOOK_LANGUAGE}",
        "-o", str(epub_file),
    ]
    # Intentionally no --number-sections: headings have no numbering.
    try:
        subprocess.run(command, check=True)
    except FileNotFoundError as exc:
        raise RuntimeError("Pandoc was not found. Install it: sudo pacman -S pandoc-cli") from exc
    except subprocess.CalledProcessError as exc:
        raise RuntimeError(
            f"EPUB conversion failed, but the merged Markdown is saved at {merged_md}"
        ) from exc

    print(f"EPUB created: {epub_file}")


if __name__ == "__main__":
    try:
        build()
    except (OSError, UnicodeError, ValueError, RuntimeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)
