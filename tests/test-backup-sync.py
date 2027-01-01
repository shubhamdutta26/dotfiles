"""Offline fixtures only. No real repositories, credentials, devices or home paths."""
import contextlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import runpy
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
STATS = ROOT / 'bin/.local/bin/sync-writing-stats'
PROTON = ROOT / 'proton-sync/.local/bin/proton-sync'
LOCAL = ROOT / 'local-docs-sync/.local/bin/local-docs-sync'


class SyncTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.env = dict(HOME=tmp.name, PATH=os.environ['PATH'], LC_ALL='C.UTF-8')
        self.lr = self.home / '.config/Zettlr/stats.json'
        self.ui = self.home / '.local/share/zettui/stats.json'
        self.base = {'wordCount': {'2026-01-01': 10}, 'charCount': {}, 'pomodoros': {}}

    def call(self, *args, ok=True, answer=''):
        result = subprocess.run(args, env=self.env, cwd=self.home, capture_output=True,
                                text=True, input=answer, timeout=30)
        self.assertEqual(result.returncode == 0, ok, result.stdout + result.stderr)
        return result.stdout + result.stderr

    @unittest.skipUnless(shutil.which('stow'), 'GNU Stow missing')
    def test_only_backup_commands_are_linked(self):
        packages = self.home / 'packages'
        target = self.home / 'target'
        target.mkdir()
        for name in ('cloud-backup', 'proton-sync'):
            shutil.copytree(ROOT / name, packages / name, symlinks=True)
        self.call('stow', '--no-folding', '-d', packages, '-t', target,
                  'cloud-backup', 'proton-sync')
        links = {str(p.relative_to(target)) for p in target.rglob('*') if p.is_symlink()}
        self.assertEqual(links, {'.local/bin/cloud-backup', '.local/bin/proton-sync'})

    def test_preview_no_writes(self):
        self.lr.parent.mkdir(parents=True)
        self.lr.write_text(json.dumps(self.base))
        before = set(self.home.rglob('*'))
        self.call(STATS, '--prefer', 'zettlr', '--dry-run')
        self.assertEqual(before, set(self.home.rglob('*')))

    def test_reject_null_and_missing_histories(self):
        self.assertIn('No writing history', self.call(STATS, ok=False))
        self.lr.parent.mkdir(parents=True)
        self.lr.write_text('null')
        self.assertIn('null statistics', self.call(STATS, '--prefer', 'zettlr', ok=False))
        self.assertFalse(self.ui.exists())

    def test_round_trip_and_conflict(self):
        for path in (self.ui, self.lr):
            path.parent.mkdir(parents=True)
            path.symlink_to(self.home / path.parent.name)
            path.write_text(json.dumps(self.base))
        self.call(STATS)
        extra = {'wordsDeleted': {'2026-01-01': 2}}
        self.ui.write_text(json.dumps({**self.base, **extra, 'wordCount': {}}))
        self.call(STATS)
        self.assertEqual(json.loads(self.lr.read_text()), {**self.base, 'wordCount': {}})
        self.lr.write_text(json.dumps(self.base))
        self.call(STATS)
        self.assertEqual(json.loads(self.ui.read_text()), {**self.base, **extra})
        self.assertTrue(self.ui.is_symlink() and self.lr.is_symlink())
        for n, path in enumerate((self.ui,self.lr)):
            path.write_text(json.dumps({**self.base, 'wordCount': {'2026-01-01': n}}))
        before = self.lr.read_bytes(), self.ui.read_bytes()
        self.assertIn('Both apps changed', self.call(STATS, ok=False))
        self.assertEqual(before, (self.lr.read_bytes(), self.ui.read_bytes()))

    def test_checkpoint_link(self):
        state = self.home / 'test-state'
        state.mkdir()
        other = self.home / 'other'
        other.write_text('untouched')
        (state / 'last-sync.json').symlink_to(other)
        self.assertIn('checkpoint', self.call(STATS, '--state-dir', state, ok=False))
        self.assertEqual(other.read_text(), 'untouched')

    def test_filtered_mirror(self):
        # Source only function definitions. Never call the drive management code.
        script = """
source "$1"
MIRROR=1
USE_EXCLUDES=1
make_flags
rsync() {
    [[ " $* " == *" --exclude=*.tmp "* ]] || return 9
    printf '%s\\n' "$LISTING"
}
check_mirror_source "$HOME"
"""
        for line, valid in [('drwxr-xr-x folder', False), ('-rw------- file', True)]:
            self.env['LISTING'] = line
            self.call('bash', '-c', script, 'fixture', LOCAL, ok=valid)

    @unittest.skipUnless(shutil.which('rsync'), 'rsync missing')
    def test_real_filtered_listing(self):
        source = self.home / 'source'
        source.mkdir()
        script = 'source "$1"; MIRROR=1; USE_EXCLUDES=1; make_flags; check_mirror_source "$HOME/source"'
        (source / 'ignore.tmp').touch()
        self.call('bash','-c',script,'fixture',LOCAL,ok=False)
        (source / 'keep.txt').touch()
        self.call('bash','-c',script,'fixture',LOCAL)

    def test_changed_proton_source(self):
        with patch.dict(os.environ, self.env, clear=True):
            m = runpy.run_path(str(PROTON))
            calls = []
            def fake(args, capture=False):
                calls.append(args)
                if capture:
                    return json.dumps([{'Path':'a', 'Size':len(calls)}])
            with patch.dict(m['transfer'].__globals__, {'rclone':fake}), patch('builtins.input', return_value='UPLOAD MIRROR demo'):
                with contextlib.redirect_stdout(io.StringIO()), self.assertRaisesRegex(m['SafetyError'],'changed after preview'):
                    m['transfer']('demo', self.home, 'demo', 'upload', True, False, False)
            self.assertEqual([c[0] for c in calls], ['lsjson','sync','lsjson'])
            self.assertIn('--dry-run', calls[1])

    @unittest.skipUnless(shutil.which('rclone'), 'rclone missing')
    def test_local_rclone_alias(self):
        remote = self.home / 'mock-drive'
        remote.mkdir()
        config = self.home / 'rclone.conf'
        config.write_text(f'[proton-drive]\ntype = alias\nremote = {remote}\n')
        self.env['RCLONE_CONFIG'] = str(config)
        local = self.home / 'Documents/01_Personal'
        local.mkdir(parents=True)
        (local / 'one').write_text('test')
        (local / 'skip.tmp').touch()
        self.call(PROTON, 'upload', 'personal', '--dry-run')
        self.assertFalse((remote / '01_Personal/one').exists())
        self.call(PROTON, 'upload', 'personal', answer='UPLOAD COPY personal\n')
        self.assertEqual((remote / '01_Personal/one').read_text(), 'test')
        self.assertFalse((remote / '01_Personal/skip.tmp').exists())
        (local / 'one').write_text('different')
        self.call(PROTON, 'download', 'personal', '--full-verify', answer='DOWNLOAD COPY personal\n')
        self.assertEqual((local / 'one').read_text(), 'test')
        extra = remote / '01_Personal/extra'
        extra.write_text('cloud-only')
        self.call(PROTON, 'upload', 'personal', '--mirror', answer='UPLOAD MIRROR personal\n')
        self.assertFalse(extra.exists())
        self.assertEqual(next((remote / '_proton-sync-history').rglob('extra')).read_text(), 'cloud-only')
        (local / 'one').unlink()
        self.assertIn('no included files', self.call(PROTON, 'upload', 'personal', '--mirror', ok=False))
        self.assertTrue((remote / '01_Personal/one').exists())
        recovery = self.home / '.local/share/proton-sync/recovery'
        self.assertEqual(next(recovery.rglob('one')).read_text(), 'different')


if __name__ == '__main__':
    unittest.main()
