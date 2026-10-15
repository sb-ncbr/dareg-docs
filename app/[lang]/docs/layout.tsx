// Override of the CERIT-SC framework's app/[lang]/docs/layout.tsx (framework v16.17.1).
// Only change: the "Ask AI" chat is shown only when an LLM endpoint (LOCAL_URL) is configured,
// and not under BASE_PATH, because the framework's chat client calls /api/chat at the domain root.
import { source } from '@/lib/source';
import { DocsLayout, DocsLayoutProps } from 'fumadocs-ui/layouts/docs';
import { baseOptions } from '@/lib/layout.shared';
import { AISearch, AISearchPanel, AISearchTrigger } from '@/components/ai/search';
import { MessageCircleIcon } from 'lucide-react';
import { cn } from '@/lib/cn';
import { buttonVariants } from 'fumadocs-ui/components/ui/button';
import './docs.css'

export default async function Layout({ params, children }: LayoutProps<'/[lang]/docs'>) {
  const { lang } = await params;
  const aiEnabled = Boolean(process.env.LOCAL_URL) && !process.env.NEXT_PUBLIC_BASE_PATH;

  const docsLayoutOptions: DocsLayoutProps = {
    tree: source.getPageTree(lang),
    sidebar: {
      defaultOpenLevel: 1,
      collapsible: false,
      style: {
        background: "transparent"
      }
    },
    themeSwitch: { enabled: false }
  }

  return (
    <DocsLayout {...baseOptions()} {...docsLayoutOptions}>
      {aiEnabled && (
      <AISearch>
        <AISearchPanel />
        <AISearchTrigger
          position="float"
          className={cn(
            buttonVariants({
              variant: 'secondary',
              className: 'text-fd-muted-foreground rounded-2xl',
            }),
          )}
        >
          <MessageCircleIcon className="size-4.5" />
          Ask AI
        </AISearchTrigger>
      </AISearch>
      )}

      {children}
    </DocsLayout>
  );
}
