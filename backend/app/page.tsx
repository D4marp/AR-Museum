export default function Status() {
  return <main style={{ maxWidth: 640, margin: '12vh auto', padding: 32 }}>
    <p style={{ color: '#174C4D', letterSpacing: 3 }}>MUSEUM AR / API</p>
    <h1>Layanan katalog museum</h1><p>Versi 0.1.0 · Fondasi MVP</p>
    <p>Endpoint publik untuk aplikasi Android dan iOS. Status ini menunjukkan layanan HTTP; koneksi database diperiksa melalui permintaan katalog.</p>
    {/* JSON endpoint requires a full document request, rather than client page navigation. */}
    {/* eslint-disable-next-line @next/next/no-html-link-for-pages */}
    <a href="/api/v1/health" style={{ color: '#174C4D' }}>Periksa health →</a>
  </main>;
}
