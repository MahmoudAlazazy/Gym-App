import { t } from '../lib/copy';
export function ConfigMissing() {
  return (
    <div className="flex min-h-screen items-center justify-center px-6">
      <div className="w-full max-w-lg rounded-[20px] border border-hairline bg-surface p-8">
        <p className="eyebrow text-red">{t('الإعداد')}</p>
        <h1 className="display-title mt-2 text-4xl">{t('لا يوجد عنوان للـAPI')}</h1>
        <p className="mt-4 text-sm leading-relaxed text-fg-secondary">
          {' '}{t('الكونسول بيقرأ من الـAPI. انسخ')}{' '}
          <code dir="ltr" className="rounded bg-white/5 px-1.5 py-0.5">.env.example</code> {' '}{t('لـ')}{' '}
          <code dir="ltr" className="rounded bg-white/5 px-1.5 py-0.5">.env.local</code>{t('، وحدّد VITE_API_URL، وبعدين اعمل تحديث للصفحة.')}{' '}</p>
        <p className="mt-3 text-xs text-fg-dim">{t('مفيش أي مفتاح سري في الملف ده: الدخول بيتم بتوكن الأدمن نفسه.')}</p>
      </div>
    </div>
  );
}
