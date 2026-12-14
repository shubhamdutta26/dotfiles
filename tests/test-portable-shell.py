import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class PortableShellTests(unittest.TestCase):
    def test_nvim_format_flags(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            executable = home / 'nvim'
            executable.write_text('#!/bin/bash\nprintf "type=%s\\n" "${QUARTO_TYPE-unset}"\nprintf "arg=<%s>\\n" "$@"\n')
            executable.chmod(0o700)
            (home / '.bashrc').write_bytes((ROOT / 'portable-shell/.config/bash/personal.sh').read_bytes())
            env = dict(os.environ, HOME=tmp, PATH=tmp + ':/usr/bin:/bin', TERM='xterm')
            env.pop('QUARTO_TYPE', None)
            cmd = '\n'.join([
                'source "$HOME/.bashrc"', 'source "$HOME/.bashrc"',
                'nvim test-document.qmd', 'nvim test-document.qmd --typst',
                'nvim "my slides.qmd" --revealjs', 'nvim --revealjs slides.qmd',
                'nvim -n note.md', 'nvim -- --typst',
                'QUARTO_TYPE=revealjs nvim manual.qmd',
                'printf "parent=%s\\n" "${QUARTO_TYPE-unset}"',
                'if type qvim >/dev/null 2>&1; then echo unexpected-qvim; fi',
            ])
            result = subprocess.run(['bash', '--noprofile', '--norc', '-ic', cmd], env=env, capture_output=True, text=True, check=True)
            for expected in (
                'type=unset\narg=<test-document.qmd>', 'type=typst\narg=<test-document.qmd>',
                'type=revealjs\narg=<my slides.qmd>', 'type=revealjs\narg=<slides.qmd>',
                'type=unset\narg=<-n>\narg=<note.md>', 'type=unset\narg=<-->\narg=<--typst>',
                'type=revealjs\narg=<manual.qmd>', 'parent=unset',
            ):
                self.assertIn(expected, result.stdout)
            self.assertNotIn('unexpected-qvim', result.stdout)
            result = subprocess.run(['bash', '--noprofile', '--norc', '-ic',
                'nvim() { echo custom-nvim; }; qvim() { echo custom-qvim; }; source "$HOME/.bashrc"; nvim; qvim'],
                env=env, capture_output=True, text=True, check=True)
            self.assertIn('custom-nvim\ncustom-qvim', result.stdout)
            result = subprocess.run(['bash', '--noprofile', '--norc', '-c',
                'source "$HOME/.bashrc"; declare -F nvim qvim || true'], env=env, capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, '')


if __name__ == "__main__":
    unittest.main()
