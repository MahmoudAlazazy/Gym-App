export function ConfigMissing() {
  return (
    <div className="flex min-h-screen items-center justify-center px-6">
      <div className="w-full max-w-lg rounded-[20px] border border-hairline bg-surface p-8">
        <p className="eyebrow text-red">الإعداد</p>
        <h1 className="display-title mt-2 text-4xl">لا يوجد مشروع</h1>
        <p className="mt-4 text-sm leading-relaxed text-fg-secondary">
          الكونسول محتاج رابط المشروع ومفتاحه العام. انسخ{' '}
          <code dir="ltr" className="rounded bg-white/5 px-1.5 py-0.5">.env.example</code> لـ{' '}
          <code dir="ltr" className="rounded bg-white/5 px-1.5 py-0.5">.env.local</code>، واملأ القيمتين من لوحة
          Supabase (Project Settings ثم Data API)، وبعدين اعمل تحديث للصفحة.
        </p>
        <p className="mt-3 text-xs text-fg-dim">المفتاح المطلوب هو المفتاح العام. مفتاح secret أو service role ممنوع يدخل الملف ده.</p>
      </div>
    </div>
  );
}
