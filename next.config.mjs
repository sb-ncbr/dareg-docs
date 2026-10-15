// Override of the CERIT-SC framework's next.config.mjs (framework v16.17.1).
// Adds optional serving under a path prefix: set BASE_PATH (e.g. /docs) at build time.
// With BASE_PATH unset, this is identical to the framework's file.
import { createMDX } from 'fumadocs-mdx/next';

const withMDX = createMDX();

const basePath = process.env.BASE_PATH || '';

/** @type {import('next').NextConfig} */
const config = {
  reactStrictMode: true,
  ...(basePath && { basePath }),
  // Exposed to client code that builds root-relative URLs (search API, auth, logo).
  env: {
    NEXT_PUBLIC_BASE_PATH: basePath,
  },
  async redirects() {
    return [
      {
        source: '/',
        destination: process.env.STARTPAGE,
        permanent: true,
      },
      {
        source: '/:lang/docs',
        destination: process.env.STARTPAGE,
        permanent: true,
      },
      {
        source: '/:lang',
        destination: process.env.STARTPAGE,
        permanent: true,
      }
    ];
  },
};

export default withMDX(config);
