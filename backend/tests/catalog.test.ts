import { afterEach, describe, expect, it, vi } from 'vitest';
import { publicGet } from '../lib/http';

afterEach(() => vi.unstubAllEnvs());
const get = (path: string[], headers?: HeadersInit) => publicGet(new Request('http://localhost/api/v1/' + path.join('/'), { headers }), path);
describe('public API', () => {
  it('health works without secrets and does not expose config', async () => {
    vi.stubEnv('SUPABASE_SECRET_KEY', 'never-return-this');
    const res = await get(['health']);
    expect(res.status).toBe(200);
    expect(await res.text()).not.toContain('never-return-this');
  });
  it('fails closed without production config', async () => {
    vi.stubEnv('DEMO_MODE', 'false'); vi.stubEnv('SUPABASE_URL', '');
    const res = await get(['collections']);
    expect(res.status).toBe(503);
    expect(res.headers.get('cache-control')).toBe('no-store');
  });
  it('returns ten explicitly labelled demo records and normalized scan lookup', async () => {
    vi.stubEnv('DEMO_MODE', 'true');
    const body = await (await get(['collections'])).json();
    expect(body.data).toHaveLength(10);
    expect(body.data.every((c: { is_demo: boolean }) => c.is_demo)).toBe(true);
    for (let n = 1; n <= 10; n++) {
      const code = `MUSEUM-${String(n).padStart(3, '0')}`;
      const item = await (await get(['scan', ` ${code.toLowerCase()} `])).json();
      const detail = await (await get(['collections', item.data.id])).json();
      expect(item.data.code).toBe(code); expect(item.data).toEqual(detail.data);
    }
  });
  it('rejects URLs, unknown codes and malformed UUIDs without redirecting', async () => {
    vi.stubEnv('DEMO_MODE', 'true');
    expect((await get(['scan', 'https://evil.example'])).status).toBe(400);
    expect((await get(['scan', 'MUSEUM-999'])).status).toBe(404);
    expect((await get(['collections', 'bad-id'])).status).toBe(400);
  });
  it('supports conditional GET and never caches errors', async () => {
    vi.stubEnv('DEMO_MODE', 'true');
    const res = await get(['museum']);
    const conditional = await get(['museum'], { 'if-none-match': res.headers.get('etag')! });
    expect(conditional.status).toBe(304); expect(await conditional.text()).toBe('');
    const weak = await get(['museum'], { 'if-none-match': `"old", W/${res.headers.get('etag')}` });
    expect(weak.status).toBe(304);
    const missing = await get(['scan', 'MUSEUM-999']);
    expect(missing.headers.get('cache-control')).toBe('no-store');
    expect((await missing.json()).request_id).toBeTruthy();
  });
});
