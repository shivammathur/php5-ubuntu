import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'ubuntu-mirrors.sh'


class UbuntuMirrors(unittest.TestCase):
    def rewrite(self, version, arch, sources, distro='ubuntu'):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'etc/apt/sources.list.d').mkdir(parents=True)
            (root/'etc/os-release').write_text(f'ID={distro}\nVERSION_ID={version}\n')
            paths = [root/'etc/apt/sources.list', root/'etc/apt/sources.list.d/ubuntu.sources']
            for path in paths: path.write_text(sources)
            env = {**os.environ, 'APT_ROOT': directory, 'APT_ARCH': arch}
            subprocess.run(['bash', str(SCRIPT)], env=env, check=True, capture_output=True)
            result = [p.read_text() for p in paths]
            subprocess.run(['bash', str(SCRIPT)], env=env, check=True, capture_output=True)
            self.assertEqual(result, [p.read_text() for p in paths])
            return result[0]

    def test_ec2_azure_and_regional_sources_use_defaults(self):
        for host in ['us-east-1.ec2.archive.ubuntu.com', 'azure.archive.ubuntu.com', 'us.archive.ubuntu.com']:
            source = f'deb http://{host}/ubuntu/ noble main\nURIs: https://{host}/ubuntu\n'
            result = self.rewrite('24.04', 'amd64', source)
            self.assertNotIn(host, result)
            self.assertEqual(result.count('http://archive.ubuntu.com/ubuntu'), 2)

    def test_arm64_archive_transition_and_security(self):
        source = 'URIs: http://us-east-1.ec2.archive.ubuntu.com/ubuntu\nURIs: http://security.ubuntu.com/ubuntu\n'
        for version in ['22.04', '24.04']:
            self.assertEqual(self.rewrite(version, 'arm64', source).count('http://ports.ubuntu.com/ubuntu-ports'), 2)
        result = self.rewrite('26.04', 'arm64', source)
        self.assertIn('http://archive.ubuntu.com/ubuntu', result)
        self.assertIn('http://security.ubuntu.com/ubuntu', result)

    def test_third_party_and_other_distributions_unchanged(self):
        source = 'deb https://ppa.launchpadcontent.net/ondrej/php/ubuntu noble main\n'
        self.assertEqual(self.rewrite('24.04', 'amd64', source), source)
        source = 'deb http://us.archive.ubuntu.com/ubuntu noble main\n'
        self.assertEqual(self.rewrite('12', 'amd64', source, 'debian'), source)


if __name__ == '__main__': unittest.main()
