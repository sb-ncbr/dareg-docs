// Override of the CERIT-SC framework's app/[lang]/layout.tsx (framework v16.17.1).
// Only changes: search/auth endpoints and the body background image honour BASE_PATH (see next.config.mjs).
import { i18nUI } from '@/lib/layout.shared';

import { RootProvider } from 'fumadocs-ui/provider/next';
import { SessionProvider } from 'next-auth/react';
import './global.css';
import { Inter } from 'next/font/google';

import { baseUrl, createMetadata } from '@/lib/metadata';

const inter = Inter({
  subsets: ['latin'],
});

export const metadata = createMetadata({
  title: {
    template: '%s',
    default: 'e-INFRA CZ',
  },
  description: 'e-INFRA CZ documentation framework.',
  metadataBase: baseUrl,
});

export default async function Layout({
  params,
  children,
}: {
  params: Promise<{ lang: string }>;
  children: React.ReactNode;
}) {
  const lang = (await params).lang;
  const basePath = process.env.NEXT_PUBLIC_BASE_PATH ?? '';

  return (
    <html lang={lang} className={inter.className} suppressHydrationWarning>
      <body
        className="flex flex-col min-h-screen"
        // global.css sets this image with a root-relative URL; re-point it under BASE_PATH.
        style={basePath ? { backgroundImage: `url('${basePath}/img/e-infra/bg-transparent.png')` } : undefined}
      >
        <SessionProvider basePath={`${basePath}/api/auth`}>
          <RootProvider
            i18n={i18nUI.provider(lang)}
            theme={{ enableSystem: false, enabled: false }}
            search={{ options: { api: `${basePath}/api/search` } }}
          >
            {children}
          </RootProvider>
        </SessionProvider>
      </body>
    </html>
  );
}
