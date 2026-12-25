#!/usr/bin/env python3
"""Test, then move only the legacy cloud-backup executable into retirement."""

import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


PACKAGE = Path(__file__).resolve().parent
VERSION = "1.1.0"


class MigrationError(RuntimeError):
    pass


def old_and_new(package):
    if package.name != "cloud-backup":
        raise MigrationError("Extract the cloud-backup folder directly into your dotfiles directory.")
    dotfiles = package.parent
    return (dotfiles / "bin/.local/bin/cloud-backup",
            package / ".local/bin/cloud-backup")


def file_digest(path):
    return hashlib.sha256(path.read_bytes()).digest()


def inspect_placement(package, home):
    old, new = old_and_new(package)
    target = home / ".local/bin/cloud-backup"
    if old.is_symlink() or not old.is_file():
        raise MigrationError(f"Expected the old regular executable at {old}; nothing changed.")
    if not new.is_file() or new.is_symlink() or not os.access(new, os.X_OK):
        raise MigrationError(f"Missing or non-executable replacement: {new}")
    # Don't let a symlinked package directory redirect the retirement outside dotfiles.
    if old.resolve() != old or new.resolve() != new:
        raise MigrationError("Package files must resolve to their expected paths inside dotfiles.")
    if target.is_symlink() or target.exists():
        if target.resolve(strict=False) != old:
            raise MigrationError(f"Installed target does not belong to the old package: {target}")
    return old, new, target


def run_stow(dotfiles, home, *, simulate=False, fold=False):
    """Explicit paths; isolate resource files which could inject --adopt/--override."""
    executable = shutil.which("stow")
    if not executable:
        raise MigrationError("GNU Stow is required; install stow first.")
    with tempfile.TemporaryDirectory(prefix="cloud-backup-stow-") as temp:
        args = [executable, "--dir", str(dotfiles), "--target", str(home), "--verbose"]
        if not fold:
            args.append("--no-folding")
        if simulate:
            args.append("--simulate")
        # Avoid .stowrc in the working directory or the user's HOME.
        env = {**os.environ, "HOME": temp}
        subprocess.run([*args, "--stow", "cloud-backup"], cwd=temp, env=env, check=True)


def migrate_links(package, home, *, expected_digest=None):
    """Link migration only, after caller has tested and obtained consent."""
    old, new, target = inspect_placement(package, home)
    if expected_digest is not None and file_digest(old) != expected_digest:
        raise MigrationError("Old script changed during testing; rerun migration.")
    had_target = target.exists() or target.is_symlink()
    was_link = target.is_symlink()
    original_link = os.readlink(target) if was_link else None
    retired_dir = Path(tempfile.mkdtemp(prefix=".cloud-backup-retired-", dir=home))
    retired = retired_dir / "cloud-backup"
    moved = False
    removed_link = False
    try:
        # Remove only an individual link known to point to the old file.
        # If ~/.local/bin was tree-folded by Stow, target is the old file itself;
        # in that case moving the old package file is sufficient.
        if was_link:
            if not target.is_symlink() or os.readlink(target) != original_link or target.resolve() != old:
                raise MigrationError("Old executable link changed. Nothing overwritten.")
            target.unlink()
            removed_link = True
        shutil.move(str(old), str(retired))
        moved = True
        run_stow(package.parent, home, simulate=True)
        run_stow(package.parent, home)
        if not target.is_symlink() or target.resolve(strict=True) != new:
            raise MigrationError("Stow did not create the expected executable link.")
        version = subprocess.run([str(target), "--version"], check=True, text=True,
                                 capture_output=True).stdout.strip()
        if version != VERSION:
            raise MigrationError(f"Unexpected installed version: {version}")
        return retired
    except BaseException:
        # Never remove unrelated paths. A freshly unfolded parent may remain as a
        # directory, but other Stow-managed executables are left intact.
        try:
            if target.is_symlink() and target.resolve(strict=False) == new:
                target.unlink()
            if moved:
                if old.exists() or old.is_symlink():
                    raise MigrationError(f"Old path was recreated; original is safely retained at {retired}")
                shutil.move(str(retired), str(old))
            if had_target and (moved or removed_link):
                if not target.exists() and not target.is_symlink():
                    # Recreate the former executable link, including after tree unfolding.
                    target.symlink_to(os.path.relpath(old, target.parent.resolve()))
                if target.resolve(strict=True) != old:
                    raise MigrationError("The old target was not restored; an unrelated path was not overwritten.")
            retired_dir.rmdir()
            print("Migration stopped. Previous executable restored.", file=sys.stderr)
        except (OSError, MigrationError) as rollback_error:
            print(f"Rollback needs your attention: {rollback_error}", file=sys.stderr)
            print(f"Check the old file at {old} and retirement directory {retired_dir}.", file=sys.stderr)
        raise


def main():
    if not sys.stdin.isatty():
        raise MigrationError("Run migration in an interactive terminal.")
    home = Path.home().resolve()
    old, new, _ = inspect_placement(PACKAGE, home)
    fingerprint = file_digest(old)
    new_fingerprint = file_digest(new)
    print("1. Running regression tests (temporary local repositories only)...", flush=True)
    subprocess.run([sys.executable, str(PACKAGE / "tests/test_release.py"),
                    "--require-restic", "--require-stow"], check=True)
    print("\n2. Checking the replacement against your existing configuration...", flush=True)
    subprocess.run([str(new), "doctor"], check=True)
    subprocess.run([str(new), "status"], check=True)
    print(f"\nOld: {old}\nNew: {new}\nNo backup or retention operation has been run.")
    if input("Retire the old executable and install the new Stow package? [y/N]: ").strip().lower() not in ("y", "yes"):
        print("Cancelled. The old executable is unchanged.")
        return
    if file_digest(new) != new_fingerprint:
        raise MigrationError("Replacement changed during testing; rerun migration.")
    retired = migrate_links(PACKAGE, home, expected_digest=fingerprint)
    print(f"\nInstalled cloud-backup {VERSION}.")
    print(f"Old executable retired to: {retired}")
    print("Your repositories, configuration, and credentials were not migrated or rewritten.")
    print("Run: cloud-backup --version")
    print(f"Review Git changes: cd {PACKAGE.parent} && git status --short")


if __name__ == "__main__":
    try:
        main()
    except (MigrationError, OSError, subprocess.CalledProcessError, KeyboardInterrupt, EOFError) as exc:
        print(f"Migration did not complete: {exc}", file=sys.stderr)
        sys.exit(1)
