import os
from pathlib import Path
import subprocess
import tempfile
import unittest


class AptRetry(unittest.TestCase):
    def test_failed_refresh_does_not_abort_the_next_install_attempt(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'apt-get').write_text('''#!/bin/bash
echo "$*" >> "$APT_TEST_LOG"
case " $* " in
  *" install "*)
    if [[ ! -f "$APT_TEST_LOG.once" ]]; then touch "$APT_TEST_LOG.once"; exit 1; fi ;;
  *" update "*) exit 100 ;;
esac
''')
            (root/'sleep').write_text('#!/bin/bash\nexit 0\n')
            for name in ['apt-get','sleep']: (root/name).chmod(0o755)
            log=root/'calls'
            result=subprocess.run(['bash',str(Path(__file__).resolve().parents[1]/'apt-retry.sh'),'install','-y','fixture'],
                env={**os.environ,'PATH':str(root)+':'+os.environ['PATH'],'APT_TEST_LOG':str(log)},capture_output=True)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(log.read_text().count('install -y fixture'),2)
            self.assertIn('update',log.read_text())


if __name__ == '__main__': unittest.main()
