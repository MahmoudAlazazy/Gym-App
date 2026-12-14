import { Skeleton } from '../ui/Skeleton';

/** The first paint while the session is read: the frame, no blocking spinner. */
export function BootScreen() {
  return (
    <div className="flex min-h-screen">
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
