import type { Metadata } from 'next';
export const metadata: Metadata = { title: 'Museum AR · API', robots: { index: false, follow: false } };
export default function Layout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="id"><body style={{ margin: 0, background: '#F7F3EA', color: '#25231F', fontFamily: 'system-ui' }}>{children}</body></html>;
}
