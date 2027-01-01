"""Isolated maintenance previews and export regression tests."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / 'bin/.local/bin'
CLEAN = ROOT / 'maintenance/.local/bin/arch-cleaner'


class Utilities(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.env = dict(HOME=tmp.name, PATH=tmp.name + ':' + os.environ['PATH'], LC_ALL='C.UTF-8')
        self.stub('pacman', 'exit 1')
        self.stub('chromium', 'exit 1')
        self.stub('decktape', r"""
[[ "$*" != *--no-sandbox* && "$*" != *--disable-setuid-sandbox* ]] || exit 9
printf '%%PDF-1.7\n' > "${!#}"
while (( $# )); do
    if [[ $1 == --screenshots-directory ]]; then touch "$2/slide.png"; fi
    shift
done
""")
        self.notes = self.home / 'My notes'
        self.notes.mkdir()
        (self.notes / 'test.md').write_text('---\ntitle: Sample\n---\n# Sample\n\nBody\n')
        self.html = self.home / 'My talk.html'
        self.html.write_text('<html></html>')

    def stub(self, name, text):
        path = self.home / name
        path.write_text('#!/bin/bash\n' + text + '\n')
        path.chmod(0o700)

    def call(self, *args, ok=True, error=None):
        result = subprocess.run(args, cwd=self.home, env=self.env, capture_output=True,
                                text=True, stdin=subprocess.DEVNULL)
        self.assertEqual(result.returncode == 0, ok, result.stdout + result.stderr)
        if error is not None:
            self.assertIn(error, result.stderr, result.stdout + result.stderr)
        return result.stdout

    @unittest.skipIf(os.geteuid() == 0, 'Cleaner refuses root')
    def test_cache_selection(self):
        # Isolate system paths, even on a host running pacman.
        self.stub('cleaner', CLEAN.read_text().replace('/usr/bin/paccache', str(self.home / 'absent')))
        for name in ('thumbnails','noctalia','unrecognized','pip','yay'):
            folder = self.home / '.cache' / name
            folder.mkdir(parents=True)
            (folder / 'keep').touch()
        (self.home / '.cache/fontconfig').symlink_to(self.notes)
        result = self.call('cleaner', 'clean', '--dry-run')
        self.assertIn('/thumbnails', result)
        for name in ('noctalia','unrecognized','pip','fontconfig'):
            self.assertNotIn('/' + name, result)
        self.assertIn('/pip', self.call('cleaner', 'scan', '--dev'))
        self.assertEqual(len(list(self.home.glob('.cache/*/keep'))), 5)
        self.call('cleaner', '--keep', '1', ok=False)

    def test_deck(self):
        self.call(BIN/'deck-export', '--screenshot', self.html)
        self.assertTrue((self.home/'slides/My talk/slide.png').exists())
        pdf = self.html.with_suffix('.pdf')
        self.assertTrue(pdf.read_bytes().startswith(b'%PDF-'))
        self.call(BIN/'deck-export', self.html, ok=False)
        self.stub('decktape', 'echo broken > "${!#}"; exit 1')
        self.call(BIN/'deck-export', '--force', self.html, ok=False)
        self.assertTrue(pdf.read_bytes().startswith(b'%PDF-'))
        self.assertFalse(list(self.home.glob('.deck-export.*')))

    def test_duplicate_names_and_links(self):
        self.call(BIN/'deck-export', self.html, self.html, ok=False)
        pdf = self.html.with_suffix('.pdf')
        self.assertFalse(pdf.exists())
        pdf.symlink_to(self.html)
        self.call(BIN/'deck-export', '--force', self.html, ok=False)
        self.assertEqual(self.html.read_text(), '<html></html>')

    def test_missing_yaml(self):
        # Disable site packages to reproduce a missing system PyYAML.
        self.call('/usr/bin/python3', '-I', '-S', BIN/'zettlr-export',
                  '--output-dir', self.home, self.notes, ok=False, error='pacman -S --needed python-yaml')
        self.assertFalse((self.home / 'all-notes.md').exists())

    def test_failed_book(self):
        self.stub('pandoc', 'touch "$HOME/pandoc-called"; exit 4')
        for suffix in ('md','epub'):
            (self.home / ('all-notes.' + suffix)).write_text('original')
        self.call(BIN/'zettlr-export','--output-dir', self.home, '--force', self.notes,
                  ok=False, error='EPUB conversion failed')
        self.assertTrue((self.home / 'pandoc-called').exists())
        for suffix in ('md','epub'):
            self.assertEqual((self.home / ('all-notes.' + suffix)).read_text(), 'original')

    @unittest.skipUnless(shutil.which('pandoc'), 'Requires Pandoc')
    def test_book(self):
        self.call(BIN/'zettlr-export','--output-dir', self.home, self.notes, self.notes)
        self.assertEqual((self.home/'all-notes.md').read_text().count('## Sample'), 1)
        with zipfile.ZipFile(self.home/'all-notes.epub') as archive:
            self.assertEqual(archive.read('mimetype'), b'application/epub+zip')


if __name__ == '__main__':
    unittest.main()
