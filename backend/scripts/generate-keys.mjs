// Creates the ES256 key pair that signs access tokens: .keys/jwt-private.pem and .keys/jwt-public.pem.
// The .keys folder is git-ignored. Refuses to overwrite unless --force (overwriting signs out everyone).
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { exportPKCS8, exportSPKI, generateKeyPair } from 'jose';

const dir = '.keys';
const privatePath = `${dir}/jwt-private.pem`;
const publicPath = `${dir}/jwt-public.pem`;

if (existsSync(privatePath) && !process.argv.includes('--force')) {
  process.stdout.write(`${privatePath} already exists. Use --force to replace it.\n`);
  process.exit(1);
}

const { privateKey, publicKey } = await generateKeyPair('ES256', { extractable: true });
mkdirSync(dir, { recursive: true });
writeFileSync(privatePath, await exportPKCS8(privateKey), { mode: 0o600 });
writeFileSync(publicPath, await exportSPKI(publicKey));
process.stdout.write(`Wrote ${privatePath} and ${publicPath}\n`);
