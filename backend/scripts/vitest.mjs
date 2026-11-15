// Runs Vitest with the Windows drive letter upper-cased in the working directory.
// With a lowercase drive (e.g. VS Code opened at `e:\`), Vitest loads its runner twice and every
// suite fails with "Cannot read properties of undefined (reading 'config')".
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';

const require = createRequire(import.meta.url);
const upperDrive = (p) => p.replace(/^[a-z]:/, (drive) => drive.toUpperCase());
const vitestBin = upperDrive(join(dirname(require.resolve('vitest/package.json')), 'vitest.mjs'));
const cwd = upperDrive(process.cwd());

const result = spawnSync(process.execPath, [vitestBin, ...process.argv.slice(2)], {
  cwd,
  stdio: 'inherit',
});
process.exit(result.status ?? 1);
