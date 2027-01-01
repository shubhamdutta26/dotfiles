"""Offline tests for package selection and Stow safety, with a fake Stow."""
import os
import shutil
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 'install.sh'


@unittest.skipIf(os.geteuid() == 0, 'Run as an ordinary user')
class SetupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.log = self.home / 'calls'
        fake = self.home / 'stow'
        fake.write_text('''#!/bin/bash
printf '%s\\n' "$*" >> "$STOW_LOG"
if [[ " $* " == *" --simulate "* ]]; then exit "${FAIL_PREVIEW:-0}"; fi
''')
        fake.chmod(0o700)
        self.env = dict(os.environ, HOME=str(self.home), STOW_LOG=str(self.log),
                        PATH=f'{self.home}:/usr/bin:/bin')
        self.env.pop('XDG_CONFIG_HOME', None)
        self.env.pop('FAIL_PREVIEW', None)

    def run_setup(self, *args):
        return subprocess.run(['bash', str(SCRIPT), *args], cwd=self.home,
                              env=self.env, capture_output=True, text=True)

    def calls(self):
        return self.log.read_text().splitlines() if self.log.exists() else []

    def test_default_preview(self):
        result = self.run_setup()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.calls()), 1)
        self.assertTrue(self.calls()[0].endswith('--simulate nvim shell'))
        self.assertFalse((self.home / '.config').exists())

    def test_apply_optional(self):
        result = self.run_setup('--apply', 'rstudio', 'positron', 'bin', 'qvim', 'rstudio')
        self.assertEqual(result.returncode, 0, result.stderr)
        preview, apply = self.calls()
        self.assertTrue(preview.endswith('--simulate nvim shell rstudio positron bin qvim'))
        self.assertEqual(apply, preview.replace(' --simulate', ''))
        self.assertIn('--no-folding', apply)

    def test_optional_tools(self):
        result = self.run_setup('--plan', 'maintenance', 'local-docs-sync', 'maintenance')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.calls()), 1)
        self.assertTrue(self.calls()[0].endswith('--simulate nvim shell maintenance local-docs-sync'))
        self.assertIn(f'-d {ROOT} -t {self.home} ', self.calls()[0])

    def test_selected_dependencies_are_advisory(self):
        # Restrict PATH so the result does not depend on installed applications.
        for name in ('bash', 'dirname', 'realpath', 'find'):
            (self.home / name).symlink_to(shutil.which(name))
        self.env['PATH'] = str(self.home)
        preview = self.run_setup()
        self.assertEqual(preview.returncode, 0, preview.stderr)
        self.assertNotIn('restic', preview.stderr)
        selected = self.run_setup('cloud-backup', 'bin')
        self.assertEqual(selected.returncode, 0, selected.stderr)
        self.assertIn('restic', selected.stderr)
        self.assertEqual(selected.stderr.count('rclone'), 1)
        self.assertIn('pandoc', selected.stderr)
        self.assertTrue(self.calls()[-1].endswith('--simulate nvim shell cloud-backup bin'))

    def test_script_locations(self):
        self.assertTrue(os.access(SCRIPT, os.X_OK))
        for package, names in {
            'bin': ('deck-export', 'zettlr-export', 'sync-writing-stats'),
            'maintenance': ('arch-cleaner',),
            'local-docs-sync': ('local-docs-sync',),
        }.items():
            for name in names:
                self.assertTrue(os.access(ROOT / package / '.local/bin' / name, os.X_OK), name)
        for name in ('anaconda.sh', 'rust.sh', 'r.R'):
            self.assertTrue((ROOT / 'setup' / name).is_file())
        self.assertFalse(list((ROOT / 'bin/.local/bin').glob('setup-*')))
        for name in ('arch-cleaner', 'local-docs-sync'):
            self.assertFalse((ROOT / 'bin/.local/bin' / name).exists())

    def test_refuse_linked_bin_directory(self):
        (self.home / '.local').mkdir()
        (self.home / '.local/bin').symlink_to(ROOT / 'bin/.local/bin')
        self.assertNotEqual(self.run_setup('--apply', 'maintenance').returncode, 0)
        self.assertEqual(self.calls(), [])

    def test_failed_preview_does_not_apply(self):
        self.env['FAIL_PREVIEW'] = '1'
        path = self.home / '.config/nvim/lua/config/options.lua'
        path.parent.mkdir(parents=True)
        path.write_text('keep me')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(len(self.calls()), 1)
        self.assertEqual(path.read_text(), 'keep me')

    def test_reject_legacy_and_unknown_packages(self):
        for arg in ('proton-sync', 'foot', 'setup', 'portable-shell', 'hypr', 'git', 'zettui', 'zettui-stats', 'zettlr', 'bash', 'kitty', 'monitors-home', 'monitors-work', '--adopt'):
            self.assertEqual(self.run_setup('--apply', arg).returncode, 2)
        self.assertEqual(self.calls(), [])

    def test_compose_is_desktop_managed(self):
        for mode in ('--plan', '--apply'):
            self.assertEqual(self.run_setup(mode, 'xcompose').returncode, 2)
        self.assertEqual(self.calls(), [])
        self.assertFalse((ROOT / 'xcompose/.XCompose').exists())
        self.assertNotIn('xcompose', self.run_setup('--help').stdout)

    def test_refuse_custom_stowrc(self):
        (self.home / '.stowrc').write_text('--adopt\n')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])

    def test_refuse_linked_directory(self):
        (self.home / 'other').mkdir()
        (self.home / '.config').symlink_to(self.home / 'other')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])

    def starter(self):
        path = self.home / '.config/nvim/lua/config'
        path.mkdir(parents=True)
        for file in (ROOT / 'tests/fixtures/lazyvim-starter').glob('*.lua'):
            shutil.copyfile(file, path / file.name)
        return path

    def test_migrate_known_starter(self):
        path = self.starter()
        (path / 'lazy.lua').write_text('keep')
        result = self.run_setup('--apply', '--migrate-starter')
        self.assertEqual(result.returncode, 0, result.stderr)
        backups = list(self.home.glob('.nvim-before-stow.*'))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].stat().st_mode & 0o777, 0o700)
        for file in ('autocmds.lua', 'keymaps.lua', 'options.lua'):
            self.assertFalse((path / file).exists())  # fake Stow never creates links
            self.assertEqual((backups[0] / file).read_bytes(),
                             (ROOT / 'tests/fixtures/lazyvim-starter' / file).read_bytes())
        self.assertEqual((path / 'lazy.lua').read_text(), 'keep')
        self.assertEqual(len(self.calls()), 2)

    def test_migrate_refuses_custom_file_before_moving_any(self):
        path = self.starter()
        (path / 'options.lua').write_text('-- custom preference')
        self.assertNotEqual(self.run_setup('--apply', '--migrate-starter').returncode, 0)
        self.assertEqual(len(list(path.glob('*.lua'))), 3)
        self.assertEqual((path / 'options.lua').read_text(), '-- custom preference')
        self.assertEqual(list(self.home.glob('.nvim-before-stow.*')), [])
        self.assertEqual(self.calls(), [])

    def test_migrate_failed_preview_restores_starter(self):
        path = self.starter()
        originals = {file.name: file.read_bytes() for file in path.glob('*.lua')}
        self.env['FAIL_PREVIEW'] = '1'
        self.assertNotEqual(self.run_setup('--apply', '--migrate-starter').returncode, 0)
        self.assertEqual({file.name: file.read_bytes() for file in path.glob('*.lua')}, originals)
        self.assertEqual(len(self.calls()), 1)
        self.assertEqual(len(list(self.home.glob('.nvim-before-stow.*'))), 1)

    def test_migrate_plan_refused_without_mutation(self):
        path = self.starter()
        self.assertEqual(self.run_setup('--plan', '--migrate-starter').returncode, 2)
        self.assertEqual(len(list(path.glob('*.lua'))), 3)
        self.assertEqual(self.calls(), [])

    def test_migrate_existing_symlinks_untouched(self):
        path = self.starter()
        target = path / 'options.lua'
        target.unlink()
        target.symlink_to(self.home / 'foreign')
        self.env['FAIL_PREVIEW'] = '1'
        self.assertNotEqual(self.run_setup('--apply', '--migrate-starter').returncode, 0)
        self.assertTrue(target.is_symlink())
        self.assertEqual(os.readlink(target), str(self.home / 'foreign'))

    def test_refuse_nonstandard_xdg(self):
        self.env['XDG_CONFIG_HOME'] = str(self.home / 'other')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])


if __name__ == '__main__':
    unittest.main()
