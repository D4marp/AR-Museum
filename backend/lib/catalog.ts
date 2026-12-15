import { createClient } from '@supabase/supabase-js';
import demo from '../data/demo.json';

export class CatalogError extends Error {
  constructor(public code: string, public status: number, message: string) { super(message); }
}
export type Collection = (typeof demo.collections)[number];
export function isDemo() { return process.env.DEMO_MODE === 'true'; }

// Fail with a clean 503 instead of holding the serverless function open.
const timedFetch: typeof fetch = (input, init) => fetch(input, { ...init, signal: init?.signal ?? AbortSignal.timeout(6000) });
const connect = (url: string, key: string) =>
  createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false }, global: { fetch: timedFetch } });
let cachedClient: { id: string; client: ReturnType<typeof connect> } | undefined;

function database() {
  const url = process.env.SUPABASE_URL;
  const key = process.env.SUPABASE_PUBLISHABLE_KEY;
  if (!url || !key) throw new CatalogError('SERVICE_UNAVAILABLE', 503, 'Service belum dikonfigurasi');
  // Public requests always use the publishable key, so RLS also applies here.
  const id = `${url}\n${key}`;
  if (cachedClient?.id !== id) {
    cachedClient = { id, client: connect(url, key) };
  }
  return cachedClient.client;
}
// The visitor only sees a generic 503; the cause goes to the server log (Vercel > Logs).
function failed(source: string, error: { code?: string; message?: string } | null) {
  console.error(`[catalog] ${source} failed`, error?.code ?? '', error?.message ?? 'no row');
  return new CatalogError('SERVICE_UNAVAILABLE', 503, 'Katalog sementara tidak tersedia');
}
function publicUrl(path: string | null) {
  if (!path) return null;
  return database().storage.from('museum-public').getPublicUrl(path).data.publicUrl;
}
type Row = {
  id: string; code: string; slug: string; name: string; summary: string; history: string;
  origin: string; community: string | null; period: string | null;
  categories: { name: string; slug: string } | null;
  thumbnail_path: string | null; glb_path: string | null; usdz_path: string | null;
  audio_path: string | null; audio_duration_sec: number; audio_transcript: string;
  source_note: string; attribution: string; asset_version: number; model_scale: number;
  is_featured: boolean; sort_order: number; is_demo: boolean;
};
function present(row: Row) {
  return {
    id: row.id, code: row.code, slug: row.slug, name: row.name, summary: row.summary,
    history: row.history, origin: row.origin, community: row.community, period: row.period,
    category: row.categories?.name ?? '', category_slug: row.categories?.slug ?? '',
    thumbnail_url: publicUrl(row.thumbnail_path), audio_transcript: row.audio_transcript,
    source_note: row.source_note, attribution: row.attribution, is_featured: row.is_featured,
    sort_order: row.sort_order, is_demo: row.is_demo,
    assets: { version: row.asset_version, glb_url: publicUrl(row.glb_path),
      usdz_url: publicUrl(row.usdz_path), audio_url: publicUrl(row.audio_path),
      audio_duration_sec: row.audio_duration_sec, model_scale: row.model_scale },
  };
}
const columns = '*, categories(name, slug)';
export async function collections() {
  if (isDemo()) return demo.collections;
  const { data, error } = await database().from('collections').select(columns).eq('is_active', true).order('sort_order').order('id');
  if (error) throw failed('collections', error);
  return (data as unknown as Row[]).map(present);
}
export async function collection(field: 'id' | 'code', value: string) {
  if (isDemo()) return demo.collections.find(c => c[field] === value) ?? null;
  const { data, error } = await database().from('collections').select(columns).eq('is_active', true).eq(field, value).maybeSingle();
  if (error) throw failed('collection', error);
  return data ? present(data as unknown as Row) : null;
}
export async function categories() {
  if (isDemo()) return demo.categories;
  const { data, error } = await database().from('categories').select('id,slug,name,sort_order').order('sort_order');
  if (error) throw failed('categories', error);
  return data;
}
export async function museum() {
  if (isDemo()) return demo.museum;
  const { data, error } = await database().from('museum_settings').select('*').eq('id', 1).maybeSingle();
  if (error || !data) throw failed('museum_settings', error);
  const { logo_path, hero_image_path, ornament_path, ...settings } = data;
  return { ...settings, logo_url: publicUrl(logo_path), hero_image_url: publicUrl(hero_image_path), ornament_url: publicUrl(ornament_path) };
}
