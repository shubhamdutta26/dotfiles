#!/usr/bin/env python3
"""Offline regression checks; optional real Restic and GNU Stow fixture tests."""

import argparse
import contextlib
import copy
import datetime as dt
import hashlib
import importlib.machinery
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest
import uuid
from unittest.mock import patch

sys.dont_write_bytecode = True
PACKAGE = Path(__file__).resolve().parents[1]
SCRIPT = PACKAGE / ".local/bin/cloud-backup"


def load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    loader.exec_module(module)
    return module


cb = load("cloud_backup_release", SCRIPT)
migration = load("cloud_backup_migration", PACKAGE / "migrate.py")


def digest(value):
    return hashlib.sha256(value.encode()).hexdigest()


def snapshot(i, pending=False):
    return {
        "id": digest(f"snapshot-{i}"), "tree": digest(f"tree-{i}"),
        "tags": [cb.PENDING if pending else cb.MANAGED, cb.RUN_PREFIX + f"{i:032x}"],
        "time": (dt.datetime(2025, 1, 1, tzinfo=dt.timezone.utc) + dt.timedelta(days=i)).isoformat(),
    }


def make_config(root, *, retention=True, identities=True):
    source = root / "source"
    source.mkdir(exist_ok=True)
    local = root / "repository"
    local.mkdir(mode=0o700, exist_ok=True)
    directory = root / "config"
    directory.mkdir(mode=0o700, exist_ok=True)
    raw = cb.sample_config()
    raw["sources"] = [str(source)]
    raw["local_repository"] = str(local)
    raw["retention_enabled"] = retention
    path = directory / "config.json"
    cb.atomic_create_json(path, raw)
    config = cb.Config.load(path)
    if identities:
        cb.atomic_create_json(directory / "repositories.json", {
            name: {"location": config.repo(name), "id": digest("repo-" + name)}
            for name in cb.REPOS
        })
    return config


class MemoryRunner:
    """Restic fixture: checks exact arguments, tracks snapshots, never uses the network."""
    def __init__(self, config, fail=None):
        self.config = config
        self.fail = fail
        self.names = {config.repo(name): name for name in cb.REPOS}
        self.data = {name: [snapshot(i) for i in range(1, 22)] for name in cb.REPOS}
        self.data["local"].append(snapshot(23, pending=True))
        self.calls = []

    def json(self, repo, *args):
        name = self.names[repo]
        self.calls.append((name, *args))
        if args == ("cat", "config"):
            return {"id": digest(("wrong-" if self.fail == "identity" and name == "local" else "repo-") + name)}
        if args == ("snapshots", "--json"):
            return copy.deepcopy(self.data[name])
        raise AssertionError(args)

    def restic(self, repo, *args, **kwargs):
        name = self.names[repo]
        self.calls.append((name, *args))
        cmd = args[0]
        if cmd == "backup":
            if self.fail == "backup":
                raise cb.CommandError("backup", 3)
            new = snapshot(24, pending=True)
            new["tags"] = [cb.PENDING, args[4]]
            self.data[name].append(new)
        elif cmd == "tag":
            for snap in self.data[name]:
                if snap["id"] == args[-1]:
                    snap["tags"] = [cb.MANAGED, snap["tags"][1]]
                    snap["id"] = digest("approved-24")
        elif cmd == "copy":
            if self.fail == "copy" and name == "onedrive":
                raise cb.CommandError("copy", 1)
            ids = set(args[3:])
            self.data[name].extend(copy.deepcopy(s) for s in self.data["local"] if s["id"] in ids)
        elif cmd == "check":
            if self.fail == "check" and name == "local":
                raise cb.CommandError("check", 1)
        elif cmd == "forget":
            ids = set(args[2:])
            assert not any(s["id"] in ids and cb.PENDING in s["tags"] for s in self.data[name])
            self.data[name] = [s for s in self.data[name] if s["id"] not in ids]
        elif cmd == "restore":
            assert "--verify" in args
        else:
            raise AssertionError(args)


class TTY(io.StringIO):
    def isatty(self):
        return True


def package_fixture(root):
    home = root / "home"
    home.mkdir()
    dotfiles = home / "dotfiles"
    package = dotfiles / "cloud-backup"
    old = dotfiles / "bin/.local/bin/cloud-backup"
    old.parent.mkdir(parents=True)
    old.write_text("#!/bin/sh\necho legacy\n")
    old.chmod(0o755)
    other = old.parent / "other-script"
    other.write_text("#!/bin/sh\necho other\n")
    other.chmod(0o755)
    shutil.copytree(PACKAGE, package, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    return home, dotfiles, package, old, other


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        self._temp = tempfile.TemporaryDirectory(prefix="cloud-backup-release-test-")
        self.addCleanup(self._temp.cleanup)
        self.root = Path(self._temp.name)
        # Never use the user's cache or rclone configuration in tests.
        self.env = patch.dict(os.environ, {
            "XDG_CACHE_HOME": str(self.root / "cache"),
            "RCLONE_CONFIG": str(self.root / "credentials/rclone.conf"),
        })
        self.env.start()
        self.addCleanup(self.env.stop)

    def test_cli_version_help_and_dry_run(self):
        cfg = make_config(self.root)
        for arg in ("--version", "--help"):
            result = subprocess.run([sys.executable, str(SCRIPT), arg], text=True, capture_output=True, check=True)
            self.assertIn("1.1.0" if arg == "--version" else "restore-wizard", result.stdout)
        before = {p.relative_to(self.root): p.stat().st_mtime_ns for p in self.root.rglob("*")}
        result = subprocess.run([sys.executable, str(SCRIPT), "--config", str(cfg.path), "--dry-run"],
                                env={**os.environ, "PATH": "/nonexistent"},
                                capture_output=True, text=True, check=True)
        self.assertIn("DRY RUN", result.stdout)
        self.assertEqual(before, {p.relative_to(self.root): p.stat().st_mtime_ns for p in self.root.rglob("*")})

    def test_password_file_is_private_sealed_and_removed(self):
        with patch.dict(os.environ, {"RESTIC_PASSWORD": "stale", "RCLONE_DUMP": "auth"}):
            with cb.Runner("fixture-test-password") as runner:
                ref = Path(runner.env["RESTIC_PASSWORD_FILE"])
                self.assertEqual(ref.read_bytes(), b"fixture-test-password")
                self.assertEqual(stat.S_IMODE(os.fstat(runner._password_fd).st_mode), 0o400)
                self.assertFalse(os.get_inheritable(runner._password_fd))
                with self.assertRaises(OSError):
                    os.write(runner._password_fd, b"changed")
                self.assertNotIn("RESTIC_PASSWORD", runner.env)
                self.assertNotIn("RCLONE_DUMP", runner.env)
                code = "import os,pathlib; assert pathlib.Path(os.environ['RESTIC_PASSWORD_FILE']).read_bytes() == b'fixture-test-password'"
                subprocess.run([sys.executable, "-c", code], env=runner.env, check=True)
            self.assertFalse(ref.exists())
            self.assertEqual(runner._secret, "")

    def test_unsafe_configuration_rejected(self):
        cfg = make_config(self.root)
        cfg.path.chmod(0o644)
        with self.assertRaises(cb.Error):
            cb.Config.load(cfg.path)
        cfg.path.chmod(0o600)
        cfg.path.write_text('{"sources":[],"sources":["duplicate"]}')
        with self.assertRaisesRegex(cb.Error, "Duplicate key"):
            cb.Config.load(cfg.path)

    def test_hardlink_and_symlink_not_followed(self):
        cfg = make_config(self.root)
        victim = self.root / "private"
        victim.write_text("untouched")
        victim.chmod(0o600)
        log = cfg.path.parent / "operation.log"
        os.link(victim, log)
        with self.assertRaises(cb.Error):
            with cb.audit_log(cfg.path.parent):
                self.fail("Unsafe log opened")
        log.unlink()
        log.symlink_to(victim)
        with self.assertRaises((cb.Error, OSError)):
            with cb.audit_log(cfg.path.parent):
                self.fail("Unsafe log opened")
        self.assertEqual(victim.read_text(), "untouched")

    def test_backup_copy_and_retention(self):
        cfg = make_config(self.root)
        runner = MemoryRunner(cfg)
        with contextlib.redirect_stdout(io.StringIO()), patch.object(cb.uuid, "uuid4", return_value=uuid.UUID(int=24)):
            tool = cb.Backup(cfg, runner)
            run = tool.make_snapshot()
            tool.sync(new_run=run)
        for name in cb.REPOS:
            self.assertEqual(sum(cb.MANAGED in s["tags"] for s in runner.data[name]), cb.KEEP)
        self.assertEqual(sum(cb.PENDING in s["tags"] for s in runner.data["local"]), 1)

    def test_replication_failures_never_prune_any_repository(self):
        for fail in ("identity", "backup", "copy", "check"):
            with self.subTest(fail=fail), tempfile.TemporaryDirectory(dir=self.root) as directory:
                cfg = make_config(Path(directory))
                runner = MemoryRunner(cfg, fail)
                with contextlib.redirect_stdout(io.StringIO()), patch.object(cb.uuid, "uuid4", return_value=uuid.UUID(int=24)):
                    tool = cb.Backup(cfg, runner)
                    with self.assertRaises(cb.Error):
                        tool.sync(new_run=tool.make_snapshot())
                self.assertFalse(any(c[1] == "forget" for c in runner.calls))

    def test_changed_inventory_blocks_expiration(self):
        cfg = make_config(self.root)
        runner = MemoryRunner(cfg)
        tool = cb.Backup(cfg, runner)
        before = cb.approved(tool.snapshots("local"))
        runner.data["local"].append(snapshot(100))
        with self.assertRaisesRegex(cb.Error, "changed after verification"):
            tool.retain("local", before[-1].run, before)
        self.assertFalse(any(c[1] == "forget" for c in runner.calls))

    def test_local_permission_guard_cloud_still_available(self):
        cfg = make_config(self.root)
        cfg.local.chmod(0o755)
        runner = MemoryRunner(cfg)
        tool = cb.Backup(cfg, runner)
        with self.assertRaises(cb.Error):
            tool.snapshots("local")
        self.assertTrue(tool.snapshots("dropbox"))
        self.assertEqual(runner.calls, [("dropbox", "snapshots", "--json")])

    def test_restore_exact_snapshot_and_new_target(self):
        cfg = make_config(self.root)
        runner = MemoryRunner(cfg)
        tool = cb.Backup(cfg, runner)
        target = self.root / "new"
        with contextlib.redirect_stdout(io.StringIO()), patch("builtins.input", side_effect=["2", str(target), "y"]):
            cb.restore_wizard(tool, "local")
        self.assertEqual(runner.calls[-1], ("local", "restore", snapshot(20)["id"], "--target", str(target), "--verify"))
        self.assertEqual(stat.S_IMODE(target.stat().st_mode), 0o700)
        with self.assertRaises(cb.Error):
            tool.restore("local", "latest", target)

    def test_restore_protected_targets(self):
        cfg = make_config(self.root)
        for path in (cfg.sources[0] / "restore", cfg.local / "restore", cfg.path.parent / "restore",
                     cb.cache_root() / "restore", cb.rclone_config_path().parent / "restore"):
            with self.subTest(path=path), self.assertRaises(cb.Error):
                cb.check_restore_overlap(cfg, path)

    def test_doctor_and_log_viewer_do_not_write(self):
        cfg = make_config(self.root)
        log = cfg.path.parent / "operation.log"
        log.write_text("one\ntwo\x1b[31m\n")
        log.chmod(0o600)
        before = {p.relative_to(self.root): p.stat().st_mtime_ns for p in self.root.rglob("*")}
        with contextlib.redirect_stdout(io.StringIO()) as out, patch.object(cb.shutil, "which", return_value="/fixture/tool"), patch.object(cb.subprocess, "run", side_effect=AssertionError("unexpected command")):
            cb.system_diagnostics(cfg.path)
            cb.view_operation_log(cfg.path, 1)
        self.assertIn("0 failed", out.getvalue())
        self.assertIn(r"two\x1b[31m", out.getvalue())
        self.assertNotIn("\x1b", out.getvalue())
        self.assertEqual(before, {p.relative_to(self.root): p.stat().st_mtime_ns for p in self.root.rglob("*")})

    def test_retention_requires_confirmation(self):
        cfg = make_config(self.root, retention=False)
        with patch("sys.stdin", TTY()), contextlib.redirect_stdout(TTY()), patch("builtins.input", side_effect=["1", "n"]):
            cb.retention_wizard(cfg.path)
        self.assertFalse(cb.Config.load(cfg.path).retention)
        with patch("sys.stdin", TTY()), contextlib.redirect_stdout(TTY()), patch("builtins.input", side_effect=["1", "y", "y"]):
            cb.retention_wizard(cfg.path)
        self.assertTrue(cb.Config.load(cfg.path).retention)
        self.assertFalse(any(cfg.local.iterdir()))

    def test_migration_does_not_touch_unrelated_target(self):
        home, _, package, old, _ = package_fixture(self.root)
        target = home / ".local/bin/cloud-backup"
        target.parent.mkdir(parents=True)
        target.write_text("unrelated")
        with self.assertRaises(migration.MigrationError):
            migration.migrate_links(package, home)
        self.assertEqual(target.read_text(), "unrelated")
        self.assertTrue(old.exists())

    def test_migration_failure_restores_old_executable(self):
        home, _, package, old, other = package_fixture(self.root)
        target = home / ".local/bin/cloud-backup"
        target.parent.mkdir(parents=True)
        target.symlink_to(old)
        original = old.read_bytes()
        def fail(dotfiles, home, *, simulate=False):
            if not simulate:
                target.symlink_to(package / ".local/bin/cloud-backup")
                raise subprocess.CalledProcessError(1, "stow")
        with patch.object(migration, "run_stow", side_effect=fail), contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(subprocess.CalledProcessError):
                migration.migrate_links(package, home)
        self.assertEqual(old.read_bytes(), original)
        self.assertEqual(target.resolve(), old)
        self.assertTrue(other.exists())

    def test_migration_success_retires_only_the_old_script(self):
        home, _, package, old, other = package_fixture(self.root)
        target = home / ".local/bin/cloud-backup"
        target.parent.mkdir(parents=True)
        target.symlink_to(old)
        original = old.read_bytes()
        other_original = other.read_bytes()
        def fake_stow(dotfiles, home, *, simulate=False):
            if not simulate:
                target.symlink_to(package / ".local/bin/cloud-backup")
        with patch.object(migration, "run_stow", side_effect=fake_stow):
            retired = migration.migrate_links(package, home)
        self.assertEqual(retired.read_bytes(), original)
        self.assertFalse(old.exists())
        self.assertEqual(target.resolve(), package / ".local/bin/cloud-backup")
        self.assertEqual(other.read_bytes(), other_original)
        self.assertEqual(stat.S_IMODE(retired.parent.stat().st_mode), 0o700)

    def test_failed_regression_or_live_status_leaves_old_script(self):
        for stage in (0, 2):
            with self.subTest(stage=stage), tempfile.TemporaryDirectory(dir=self.root) as directory:
                home, _, package, old, _ = package_fixture(Path(directory))
                target = home / ".local/bin/cloud-backup"
                target.parent.mkdir(parents=True)
                target.symlink_to(old)
                original = old.read_bytes()
                results = [subprocess.CompletedProcess("fixture", 0) for _ in range(stage)]
                results.append(subprocess.CalledProcessError(1, "fixture"))
                with patch.object(migration, "PACKAGE", package), patch.object(migration.Path, "home", return_value=home), \
                     patch.object(migration.subprocess, "run", side_effect=results), patch("sys.stdin", TTY()), \
                     contextlib.redirect_stdout(io.StringIO()), patch.object(migration, "migrate_links") as retire:
                    with self.assertRaises(subprocess.CalledProcessError):
                        migration.main()
                    retire.assert_not_called()
                self.assertEqual(old.read_bytes(), original)
                self.assertEqual(target.resolve(), old)

    @unittest.skipUnless(shutil.which("stow"), "GNU Stow not installed")
    def test_real_stow_migration_folded_and_unfolded(self):
        for folded in (True, False):
            with self.subTest(folded=folded), tempfile.TemporaryDirectory(dir=self.root) as directory:
                home, dotfiles, package, old, other = package_fixture(Path(directory))
                with tempfile.TemporaryDirectory() as rc:
                    command = [shutil.which("stow"), "--dir", str(dotfiles), "--target", str(home)]
                    if not folded:
                        command.append("--no-folding")
                    subprocess.run([*command, "--stow", "bin"], cwd=rc, env={**os.environ, "HOME": rc}, check=True)
                target = home / ".local/bin/cloud-backup"
                original = old.read_bytes()
                retired = migration.migrate_links(package, home)
                self.assertEqual(retired.read_bytes(), original)
                self.assertFalse(old.exists())
                self.assertEqual(target.resolve(), package / ".local/bin/cloud-backup")
                self.assertEqual((home / ".local/bin/other-script").resolve(), other)
                for name in ("README.md", "RCLONE-SETUP.md", "migrate.py", "tests", ".gitignore"):
                    self.assertFalse(os.path.lexists(home / name), name)

    @unittest.skipUnless(shutil.which("restic"), "Restic not installed")
    def test_real_restic_four_independent_local_repositories(self):
        """Exercise real authenticated init, backup, copy, check and restore, without clouds."""
        cfg = make_config(self.root, identities=False, retention=False)
        payload = cfg.sources[0] / "fixture.txt"
        payload.write_text("cloud-backup release fixture\n")
        remotes = {}
        for name in cb.CLOUDS:
            location = self.root / f"replica-{name}"
            location.mkdir(mode=0o700)
            remotes[cfg.repo(name)] = str(location)

        class LocalReplicaRunner(cb.Runner):
            def restic(self, repo, *args, capture=False):
                return super().restic(remotes.get(repo, repo), *args, capture=capture)
            def remote_empty(self, remote):
                return not any(Path(remotes["rclone:" + remote]).iterdir())

        # This password and the source files are disposable test fixtures.
        with LocalReplicaRunner("release-fixture-password-not-for-real-use") as runner:
            tool = cb.Backup(cfg, runner)
            tool.init()
            self.assertEqual(len({entry["id"] for entry in tool.state.values()}), 4)
            run = tool.make_snapshot()
            tool.sync(new_run=run)
            for name in cb.REPOS:
                self.assertTrue(any(s.run == run for s in cb.approved(tool.snapshots(name))))
            destination = self.root / "restore-test"
            tool.restore("gdrive", "latest", destination)
            found = list(destination.rglob("fixture.txt"))
            self.assertEqual(len(found), 1)
            self.assertEqual(found[0].read_text(), payload.read_text())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--require-restic", action="store_true")
    parser.add_argument("--require-stow", action="store_true")
    args = parser.parse_args()
    for required, tool in ((args.require_restic, "restic"), (args.require_stow, "stow")):
        if required and not shutil.which(tool):
            parser.error(f"{tool} is required for migration; no files have been changed")
    unittest.main(argv=[sys.argv[0]], verbosity=2)
