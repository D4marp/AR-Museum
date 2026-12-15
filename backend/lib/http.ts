import { createHash, randomUUID } from 'node:crypto';
import { CatalogError, categories, collection, collections, isDemo, museum } from './catalog';
import { collectionIdSchema, scanCodeSchema } from './validation';

function json(data: unknown, request: Request) {
  const body = JSON.stringify({ data, meta: { demo: isDemo() } });
  const etag = `"${createHash('sha256').update(body).digest('hex')}"`;
  const headers = { 'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'public, max-age=60, s-maxage=60', ETag: etag,
    'X-Content-Type-Options': 'nosniff' };
  // A CDN that compresses the body may hand the tag back as weak (W/"...").
  const tags = request.headers.get('if-none-match')?.split(',').map(tag => tag.trim().replace(/^W\//, ''));
  return tags?.includes(etag)
    ? new Response(null, { status: 304, headers }) : new Response(body, { headers });
}
export async function publicGet(request: Request, path: string[]) {
  try {
    const route = path.join('/');
    if (route === 'health') return Response.json({ data: { service: 'museum-ar-api', version: '0.1.0', status: 'ok' } }, { headers: { 'Cache-Control': 'no-store' } });
    if (route === 'museum') return json(await museum(), request);
    if (route === 'categories') return json(await categories(), request);
    if (route === 'collections') return json(await collections(), request);
    if (path.length === 2 && (path[0] === 'scan' || path[0] === 'collections')) {
      const value = path[0] === 'scan' ? scanCodeSchema.safeParse(path[1]) : collectionIdSchema.safeParse(path[1]);
      if (!value.success) throw new CatalogError('INVALID_INPUT', 400, 'Kode atau ID koleksi tidak valid');
      const item = await collection(path[0] === 'scan' ? 'code' : 'id', value.data);
      if (!item) throw new CatalogError('COLLECTION_NOT_FOUND', 404, 'Koleksi tidak ditemukan');
      return json(item, request);
    }
    throw new CatalogError('NOT_FOUND', 404, 'Endpoint tidak ditemukan');
  } catch (error) {
    const known = error instanceof CatalogError;
    const requestId = randomUUID();
    if (!known) console.error('[api] unexpected error', requestId, error);
    return Response.json({ error: { code: known ? error.code : 'SERVICE_UNAVAILABLE',
      message: known ? error.message : 'Layanan sementara tidak tersedia' }, request_id: requestId },
    { status: known ? error.status : 503, headers: { 'Cache-Control': 'no-store' } });
  }
}
