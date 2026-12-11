"""Package checks for the Super Nintendo ROM and its place on the shared release."""
import hashlib
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'dragonkin' / 'tools'))
import snes_rom
from package_dragonkin import package
from package_runner import SECTOR, package as package_runner
from publish_runner import publish
from test_release_pipeline import COMMIT, FakeGitHub


def _pack(marker, counts, body):
    return marker + struct.pack('<' + 'H' * len(counts), *counts) + body


def sample_rom():
    rom = bytearray(snes_rom.SIZE)
    rom[0:3] = bytes((0x78, 0x18, 0xFB))
    payload = b''.join((
        _pack(snes_rom.MARKER, (64, 2048, 512), bytes(64 + 2048 + 512)),
        _pack(snes_rom.TOY_MARKER, (64, 2048, 512), bytes(64 + 2048 + 512)),
        _pack(snes_rom.TITLE_MARKER, (64, 2048, 512), bytes(64 + 2048 + 512)),
    ))
    rom[3:3 + len(payload)] = payload
    rom[snes_rom.HEADER:snes_rom.HEADER + 21] = snes_rom.TITLE
    rom[0x7FD5:0x7FDA] = bytes((0x20, 0x00, snes_rom.size_code(), 0x00, 0x01))
    rom[0x7FFC:0x7FFE] = bytes((0x00, 0x80))
    fixed = snes_rom.fix_checksum(rom)
    snes_rom.validate(fixed)
    again = snes_rom.fix_checksum(fixed)
    if again != fixed or (sum(fixed) & 0xFFFF) != (fixed[0x7FDE] | (fixed[0x7FDF] << 8)):
        raise AssertionError('checksum fix did not settle')
    return bytes(fixed)


class DragonkinRomTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.rom_dir = self.root / 'rom'
        self.rom_dir.mkdir()
        (self.rom_dir / 'dragonkin.sfc').write_bytes(sample_rom())
        self.out = self.root / 'dist'

    def test_archive_contains_the_sfc_and_its_checksum(self):
        package(self.rom_dir, self.out, COMMIT, 'https://example.test/build/1')
        import zipfile
        with zipfile.ZipFile(self.out / 'dragonkin.zip') as archive:
            self.assertEqual(archive.namelist(), ['dragonkin.sfc'])
            self.assertEqual(archive.read('dragonkin.sfc'), (self.rom_dir / 'dragonkin.sfc').read_bytes())
        digest = hashlib.sha256((self.out / 'dragonkin.zip').read_bytes()).hexdigest()
        self.assertEqual((self.out / 'dragonkin.zip.sha256').read_text(), f'{digest}  dragonkin.zip\n')

    def test_rejects_a_rom_without_the_logo(self):
        rom = bytearray((self.rom_dir / 'dragonkin.sfc').read_bytes())
        rom[3:11] = b'XXXXXXXX'
        rom = snes_rom.fix_checksum(rom)
        (self.rom_dir / 'dragonkin.sfc').write_bytes(rom)
        with self.assertRaisesRegex(ValueError, 'logo'):
            package(self.rom_dir, self.out, COMMIT)

    def test_rejects_a_bad_checksum(self):
        rom = bytearray((self.rom_dir / 'dragonkin.sfc').read_bytes())
        rom[0x7FDE] ^= 0xFF
        (self.rom_dir / 'dragonkin.sfc').write_bytes(rom)
        with self.assertRaisesRegex(ValueError, 'checksum'):
            package(self.rom_dir, self.out, COMMIT)

    def test_shared_release_uploads_the_snes_zip_before_it_is_latest(self):
        disc = self.root / 'disc'
        disc.mkdir()
        data = bytearray(30 * SECTOR)
        data[16 * SECTOR + 24:16 * SECTOR + 31] = b'\x01CD001\x01'
        (disc / 'runner.bin').write_bytes(data)
        (disc / 'runner.cue').write_text(
            'FILE "runner.bin" BINARY\n  TRACK 01 MODE2/2352\n    INDEX 01 00:00:00\n'
            '  TRACK 02 AUDIO\n    INDEX 01 00:00:20\n')
        runner = self.root / 'runner-dist'
        package_runner(disc, runner, COMMIT, 'https://example.test/build/1')
        package(self.rom_dir, self.out, COMMIT, 'https://example.test/build/1')
        github = FakeGitHub(runner, extra=self.out)
        publish('crosshj/parascene-games', runner, COMMIT, 10, 1, github, also=self.out)
        upload = next(call for call in github.calls if call[:2] == ('release', 'upload'))
        uploaded = [Path(part).name for part in upload]
        self.assertIn('runner.zip', uploaded)
        self.assertIn('dragonkin.zip', uploaded)
        promoted = next(i for i, call in enumerate(github.calls) if call[0] == 'PATCH')
        self.assertLess(github.calls.index(upload), promoted)


if __name__ == '__main__':
    unittest.main()
