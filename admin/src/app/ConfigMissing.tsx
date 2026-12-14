export function ConfigMissing() {
  return (
    <div className="flex min-h-screen items-center justify-center px-6">
      <div className="w-full max-w-lg rounded-[20px] border border-hairline bg-surface p-8">
        <p className="eyebrow text-red">Setup</p>
        <h1 className="display-title mt-2 text-4xl">NO PROJECT</h1>
        <p className="mt-4 text-sm leading-relaxed text-fg-secondary">
          The console needs the project URL and its publishable key. Copy <code className="rounded bg-white/5 px-1.5 py-0.5">.env.example</code> to{' '}
          <code className="rounded bg-white/5 px-1.5 py-0.5">.env.local</code>, fill both values in from the Supabase dashboard (Project
          Settings, Data API), and reload.
        </p>
        <p className="mt-3 text-xs text-fg-dim">The key is the publishable one. A secret or service role key must never go in this file.</p>
      </div>
    </div>
  );
}
