// Both suites build through CMake and boot through the same headless snes9x host.
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const game = fileURLToPath(new URL('../../../', import.meta.url));
const built = new Map();

export function buildRom(target) {
  if (built.has(target)) return built.get(target);
  const unit = target === 'battle-harness';
  const build = unit ? join(game, 'build', 'core-tests') : join(game, 'build');
  const options = unit ? ['-DDRAGONKIN_CORE_ONLY=ON'] : [];
  execFileSync('cmake', ['-S', game, '-B', build, ...options]);
  execFileSync('cmake', ['--build', build, '--target', target]);
  const rom = join(build, target + '.sfc');
  built.set(target, rom);
  return rom;
}

// Accept either a built ROM path or a copy containing a test's starting state.
export function captureRom(rom, commands, output = 'report.json', sram) {
  const dir = mkdtempSync(join(tmpdir(), 'dragonkin-test-'));
  try {
    if (Buffer.isBuffer(rom)) {
      const path = join(dir, 'fixture.sfc');
      writeFileSync(path, rom);
      rom = path;
    }
    if (sram) {
      writeFileSync(join(dir, 'input.srm'), sram);
      commands = ['load-sram', ...commands];
    }
    const script = join(dir, 'capture.txt');
    writeFileSync(script, commands.join('\n') + '\n');
    execFileSync(process.env.PYTHON || 'python3', [join(game, 'tools/capture.py'),
      rom, '--out', dir, '--script', script, '--symbols', 'none']);
    return Array.isArray(output)
      ? Object.fromEntries(output.map(name => [name, readFileSync(join(dir, name))]))
      : readFileSync(join(dir, output));
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}
