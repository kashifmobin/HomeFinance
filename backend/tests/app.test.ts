import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { buildTestApp } from './helpers.js';

interface ErrorBody {
  error: { code: string; message: string };
}

describe('health endpoints', () => {
  it('GET /healthz returns ok', async () => {
    const res = await request(buildTestApp().app).get('/healthz');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  it('GET /readyz returns ok when the database answers', async () => {
    const res = await request(buildTestApp().app).get('/readyz');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  it('GET /readyz returns 503 when the database check fails', async () => {
    const { app } = buildTestApp({ checkDatabase: () => Promise.reject(new Error('down')) });
    const res = await request(app).get('/readyz');
    expect(res.status).toBe(503);
    expect(res.body).toEqual({ status: 'unavailable' });
  });
});

describe('middleware', () => {
  const { app } = buildTestApp();

  it('returns the standard error shape for unknown routes', async () => {
    const res = await request(app).get('/nope');
    expect(res.status).toBe(404);
    expect(res.body).toEqual({ error: { code: 'not_found', message: 'Route not found' } });
  });

  it('rejects malformed JSON with 400 invalid_json', async () => {
    const res = await request(app)
      .post('/healthz')
      .set('content-type', 'application/json')
      .send('{"broken":');
    expect(res.status).toBe(400);
    expect((res.body as ErrorBody).error.code).toBe('invalid_json');
  });

  it('rejects bodies over the size limit with 413', async () => {
    const res = await request(app)
      .post('/healthz')
      .set('content-type', 'application/json')
      .send(JSON.stringify({ pad: 'x'.repeat(200 * 1024) }));
    expect(res.status).toBe(413);
    expect((res.body as ErrorBody).error.code).toBe('payload_too_large');
  });

  it('sets a request id, echoing a well-formed incoming one', async () => {
    const generated = await request(app).get('/healthz');
    expect(generated.headers['x-request-id']).toMatch(/^[0-9a-f-]{36}$/);

    const echoed = await request(app).get('/healthz').set('x-request-id', 'abc12345-test');
    expect(echoed.headers['x-request-id']).toBe('abc12345-test');

    const rejected = await request(app).get('/healthz').set('x-request-id', 'bad id with spaces');
    expect(rejected.headers['x-request-id']).toMatch(/^[0-9a-f-]{36}$/);
  });

  it('sends security headers and hides the framework', async () => {
    const res = await request(app).get('/healthz');
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['x-powered-by']).toBeUndefined();
  });

  it('sends no CORS headers when no origins are allowed', async () => {
    const res = await request(app).get('/healthz').set('origin', 'http://evil.test');
    expect(res.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('allows a configured CORS origin', async () => {
    const { app: corsApp } = buildTestApp({
      config: { corsOrigins: ['http://ok.test'], nodeEnv: 'test' },
    });
    const res = await request(corsApp).get('/healthz').set('origin', 'http://ok.test');
    expect(res.headers['access-control-allow-origin']).toBe('http://ok.test');
  });
});
