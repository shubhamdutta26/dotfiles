"""Offline tests for package selection and Stow safety, with a fake Stow."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 'bin/.local/bin/setup-dotfiles.sh'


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
        self.assertTrue(self.calls()[0].endswith('--simulate nvim portable-shell'))
        self.assertFalse((self.home / '.config').exists())

    def test_apply_optional(self):
        result = self.run_setup('--apply', 'rstudio', 'positron', 'rstudio')
        self.assertEqual(result.returncode, 0, result.stderr)
        preview, apply = self.calls()
        self.assertTrue(preview.endswith('--simulate nvim portable-shell rstudio positron'))
        self.assertEqual(apply, preview.replace(' --simulate', ''))
        self.assertIn('--no-folding', apply)

    def test_failed_preview_does_not_apply(self):
        self.env['FAIL_PREVIEW'] = '1'
        path = self.home / '.config/nvim/lua/config/options.lua'
        path.parent.mkdir(parents=True)
        path.write_text('keep me')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(len(self.calls()), 1)
        self.assertEqual(path.read_text(), 'keep me')

    def test_reject_legacy_and_unknown_packages(self):
        for arg in ('hypr', 'bin', 'git', 'zettui', 'zettui-stats', 'xcompose', '--adopt'):
            self.assertEqual(self.run_setup('--apply', arg).returncode, 2)
        self.assertEqual(self.calls(), [])

    def test_refuse_custom_stowrc(self):
        (self.home / '.stowrc').write_text('--adopt\n')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])

    def test_refuse_linked_directory(self):
        (self.home / 'other').mkdir()
        (self.home / '.config').symlink_to(self.home / 'other')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])

    def test_refuse_nonstandard_xdg(self):
        self.env['XDG_CONFIG_HOME'] = str(self.home / 'other')
        self.assertNotEqual(self.run_setup('--apply').returncode, 0)
        self.assertEqual(self.calls(), [])


if __name__ == '__main__':
    unittest.main()
