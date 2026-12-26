"""Isolated metadata gate tests; no real keys, secrets, APKs or project data."""
import tempfile
import unittest
from pathlib import Path
from verify_release_contract import verify_signing_mode

A = ':'.join(['AA'] * 32)
B = ':'.join(['BB'] * 32)
ENV = 'android-shared-permanent'


class SigningModeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.project = Path(self.tmp.name) / 'project'
        self.shared = Path(self.tmp.name) / 'central'
        for root in (self.project, self.shared):
            (root / 'signing').mkdir(parents=True)
            (root / 'signing' / 'EXPECTED_SIGNER_SHA256.txt').write_text(A + '\n')
            (root / 'signing' / 'BACKUP_RECOVERY_STATUS.txt').write_text('PASS\nVerifiedFingerprint=' + A + '\n')

    def check(self, mode='shared', env=ENV, expected=A):
        cfg = {} if mode is None else {'SIGNING_MODE': mode}
        verify_signing_mode(self.project, cfg, expected, env, self.shared)

    def test_shared_verified(self):
        self.check()

    def test_legacy_dedicated_verified(self):
        self.check(None, 'android-existing')

    def test_dedicated_wrong_environment(self):
        with self.assertRaises(SystemExit):
            self.check('dedicated')

    def test_shared_wrong_environment(self):
        with self.assertRaises(SystemExit):
            self.check(env='android-existing')

    def test_shared_missing_environment(self):
        with self.assertRaises(SystemExit):
            self.check(env=None)

    def test_shared_project_fingerprint_mismatch(self):
        with self.assertRaises(SystemExit):
            self.check(expected=B)

    def test_shared_pending_recovery(self):
        (self.shared / 'signing' / 'BACKUP_RECOVERY_STATUS.txt').write_text('PENDING\n')
        with self.assertRaises(SystemExit):
            self.check()

    def test_shared_pending_signer(self):
        (self.shared / 'signing' / 'EXPECTED_SIGNER_SHA256.txt').write_text('PENDING\n')
        with self.assertRaises(SystemExit):
            self.check()

    def test_shared_recovered_fingerprint_mismatch(self):
        (self.shared / 'signing' / 'BACKUP_RECOVERY_STATUS.txt').write_text('PASS\nVerifiedFingerprint=' + B + '\n')
        with self.assertRaises(SystemExit):
            self.check()

    def test_unknown_mode(self):
        with self.assertRaises(SystemExit):
            self.check('fallback')

    def test_legacy_pending_recovery(self):
        (self.project / 'signing' / 'BACKUP_RECOVERY_STATUS.txt').write_text('PENDING\n')
        with self.assertRaises(SystemExit):
            self.check(None, 'android-existing')


if __name__ == '__main__':
    unittest.main()
