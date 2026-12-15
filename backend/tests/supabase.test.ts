import { afterEach, describe, expect, it, vi } from 'vitest';
import { publicGet } from '../lib/http';

// Exercises the production (non-demo) path against a faked PostgREST, without a real project.
afterEach(() => { vi.unstubAllEnvs(); vi.unstubAllGlobals(); vi.restoreAllMocks(); });
const get = (path: string[]) => publicGet(new Request('http://localhost/api/v1/' + path.join('/')), path);
function production(reply: () => Response) {
  vi.stubEnv('DEMO_MODE', 'false');
  vi.stubEnv('SUPABASE_URL', 'https://example.supabase.co');
  vi.stubEnv('SUPABASE_PUBLISHABLE_KEY', 'sb_publishable_test');
  const fake = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => { void input; void init; return reply(); });
  vi.stubGlobal('fetch', fake);
  return fake;
}
const row = {
  id: '10000000-0000-4000-8000-000000000001', code: 'MUSEUM-001', slug: 'a', name: 'A',
  categories: { name: 'Seni', slug: 'seni' }, thumbnail_path: 'a/thumb.webp', glb_path: 'a/model.glb',
  usdz_path: null, audio_path: null, audio_duration_sec: 0, asset_version: 2, model_scale: 1, is_demo: true, is_featured: false, sort_order: 0,
};
describe('Supabase mode', () => {
  it('reads active rows only and turns storage paths into public URLs', async () => {
    const fake = production(() => Response.json([row]));
    const res = await get(['collections']);
    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.meta.demo).toBe(false);
    expect(body.data[0]).toMatchObject({ category: 'Seni', is_demo: true,
      thumbnail_url: 'https://example.supabase.co/storage/v1/object/public/museum-public/a/thumb.webp',
      assets: { version: 2, usdz_url: null } });
    expect(String(fake.mock.calls[0][0])).toContain('is_active=eq.true');
    expect(fake.mock.calls[0][1]?.signal).toBeInstanceOf(AbortSignal);
  });
  it('hides the database error from visitors but logs it', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => {});
    production(() => Response.json({ code: '42P01', message: 'relation does not exist' }, { status: 404 }));
    const res = await get(['categories']);
    expect(res.status).toBe(503);
    expect(await res.text()).not.toContain('relation');
    expect(log).toHaveBeenCalledWith('[catalog] categories failed', '42P01', 'relation does not exist');
  });
});
