import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { parse } from 'yaml';
import { buildTestApp } from './helpers.js';

const METHODS = ['get', 'post', 'put', 'patch', 'delete'] as const;
const specPath = fileURLToPath(new URL('../../shared/openapi.yaml', import.meta.url));

interface OpenApiDoc {
  paths: Record<string, Partial<Record<(typeof METHODS)[number], unknown>>>;
}

/** `/v1/accounts/{id}` -> `/v1/accounts/:id` */
function toExpressPath(openApiPath: string): string {
  return openApiPath.replace(/\{([^}]+)\}/g, ':$1');
}

describe('routes match shared/openapi.yaml', () => {
  const spec = parse(readFileSync(specPath, 'utf8')) as OpenApiDoc;
  const contract = new Set(
    Object.entries(spec.paths).flatMap(([path, ops]) =>
      METHODS.filter((m) => m in ops).map((m) => `${m.toUpperCase()} ${toExpressPath(path)}`),
    ),
  );
  const { routes } = buildTestApp();
  const implemented = new Set(routes.map((r) => `${r.method.toUpperCase()} ${r.path}`));

  it('implements every operation in the contract', () => {
    expect([...contract].filter((op) => !implemented.has(op))).toEqual([]);
  });

  it('has no routes missing from the contract', () => {
    expect([...implemented].filter((op) => !contract.has(op))).toEqual([]);
  });
});
