// Override of the CERIT-SC framework's lib/shared.ts (framework v16.17.1).
// Only change: public-file paths honour BASE_PATH (see next.config.mjs).
const basePath = process.env.NEXT_PUBLIC_BASE_PATH ?? '';

export const appName = 'Documentation';
export const docsRoute = '/docs';
export const docsImageRoute = '/og/docs';
export const docsContentRoute = '/llms.mdx/docs';
export const includeCzech = process.env.NEXT_PUBLIC_CZECH === 'true';
export const logo = `${basePath}/img/e-infra/logo.svg`;
export const footerImangePath = `${basePath}/img/logos/einfra_cerit-zapati.svg`;

// fill this with your actual GitHub info, for example:
export const gitConfig = {
  user: 'fuma-nama',
  repo: 'fumadocs',
  branch: 'main',
};
