import { Skeleton } from '../ui/Skeleton';
import { t } from '../lib/copy';

/**
 * The first paint while the session is read.
 *
 * A cold API instance can take half a minute to answer, and a screen of faint
 * skeleton bars on a black page reads as "broken", not "loading". The label and
 * the spinner say which one it is.
 */
export function BootScreen() {
  return (
    <div className="flex min-h-screen" aria-busy="true">
      <div className="pointer-events-none fixed inset-x-0 top-0 z-10 flex items-center justify-center gap-3 border-b border-hairline bg-ink-raised/90 px-4 py-2 text-[11px] tracking-[0.2em] text-fg-dim backdrop-blur">
        <span className="size-3 animate-spin rounded-full border-2 border-hairlineStrong border-t-red" />
        {t('جاري التحميل')}
      </div>
      <aside className="hidden w-60 shrink-0 border-r border-hairline bg-ink-raised p-5 md:block">
        <Skeleton className="h-7 w-24" />
        <div className="mt-10 space-y-3">
          <Skeleton className="h-9 w-full" />
          <Skeleton className="h-9 w-full" />
        </div>
      </aside>
      <main className="flex-1 p-8">
        <Skeleton className="h-3 w-24" />
        <Skeleton className="mt-3 h-10 w-64" />
        <div className="mt-8 space-y-2">
          <Skeleton className="h-20 w-full rounded-[20px]" />
          <Skeleton className="h-20 w-full rounded-[20px]" />
          <Skeleton className="h-20 w-full rounded-[20px]" />
        </div>
      </main>
    </div>
  );
}

export function PageSkeleton() {
  return (
    <div className="space-y-6">
      <Skeleton className="h-3 w-24" />
      <Skeleton className="h-10 w-72" />
      <div className="space-y-2">
        <Skeleton className="h-20 w-full rounded-[20px]" />
        <Skeleton className="h-20 w-full rounded-[20px]" />
        <Skeleton className="h-20 w-full rounded-[20px]" />
      </div>
    </div>
  );
}
