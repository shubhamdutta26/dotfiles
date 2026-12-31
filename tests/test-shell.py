import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class ShellTests(unittest.TestCase):
    def test_nvim_format_flags(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            executable = home / 'nvim'
            executable.write_text('#!/bin/bash\nprintf "type=%s\\n" "${QUARTO_TYPE-unset}"\nprintf "arg=<%s>\\n" "$@"\n')
            executable.chmod(0o700)
            (home / '.bashrc').write_bytes((ROOT / 'shell/.config/bash/personal.sh').read_bytes())
            env = dict(os.environ, HOME=tmp, PATH=tmp + ':/usr/bin:/bin', TERM='xterm')
            env.pop('QUARTO_TYPE', None)
            cmd = '\n'.join([
                'source "$HOME/.bashrc"', 'source "$HOME/.bashrc"',
                'nvim test-document.qmd', 'nvim test-document.qmd --typst',
                'nvim "my slides.qmd" --revealjs', 'nvim --revealjs slides.qmd',
                'nvim -n note.md', 'nvim -- --typst',
                'QUARTO_TYPE=revealjs nvim manual.qmd',
                'printf "parent=%s\\n" "${QUARTO_TYPE-unset}"',
                'if declare -F qvim >/dev/null 2>&1; then echo unexpected-qvim; fi',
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


    def test_archcrafted_shell(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            config = home / '.config/bash'
            config.mkdir(parents=True)
            (config / 'personal.sh').symlink_to(ROOT / 'shell/.config/bash/personal.sh')
            (config / 'local.sh').write_text('export LOCAL_MARKER=ok\n')
            (home / '.bashrc').write_text(
                'source "$HOME/.config/bash/personal.sh"\n'
                'source "$HOME/.config/bash/local.sh"\n')
            (home / 'nvim').symlink_to('/bin/true')
            (home / 'qvim').symlink_to(ROOT / 'qvim/.local/bin/qvim')
            env = dict(HOME=tmp, PATH=tmp + ':/usr/bin:/bin', TERM='xterm')
            result = subprocess.run(['bash', '--noprofile', '-ic',
                'type -t nvim; type -t qvim; echo "$LOCAL_MARKER"'],
                env=env, capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, 'function\nfile\nok\n')
            result = subprocess.run(['bash', '--norc', '-ic',
                'alias nvim=custom qvim=private; source "$HOME/.bashrc"; alias nvim qvim'],
                env=env, capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, "alias nvim='custom'\nalias qvim='private'\n")

    def test_qvim_launcher(self):
        with tempfile.TemporaryDirectory() as tmp:
            executable = Path(tmp) / 'nvim'
            executable.write_text(
                '#!/bin/bash\nprintf "%s\\0" "$NVIM_APPNAME" "$QUARTO_TYPE" "$@"\nexit 17\n')
            executable.chmod(0o700)
            env = dict(HOME=tmp, PATH=tmp + ':/usr/bin:/bin', QUARTO_TYPE='revealjs')
            launcher = ROOT / 'qvim/.local/bin/qvim'
            for args, expected in [
                ([], ['typst']),
                (['doc.qmd'], ['typst', 'doc.qmd']),
                (['my slides.qmd', '--revealjs'], ['revealjs', 'my slides.qmd']),
                (['--revealjs', '--typst', '-n', ''], ['typst', '-n', '']),
                (['--revealjs', '--', '--typst', '*'], ['revealjs', '--', '--typst', '*']),
            ]:
                with self.subTest(args=args):
                    result = subprocess.run([launcher, *args], env=env, capture_output=True, text=True)
                    self.assertEqual(result.returncode, 17, result.stderr)
                    self.assertEqual(result.stdout.split('\0'), ['qvim', *expected, ''])


if __name__ == "__main__":
    unittest.main()
