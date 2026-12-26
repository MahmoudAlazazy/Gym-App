import { useEffect, useRef, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { readPage, readPages, savePage, type ContentPageDraft, type ContentPageRow } from '../../data/pages';
import { offerUndo } from '../../lib/undo';
import { formatTimestamp } from '../../lib/format';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Field, Input, Textarea } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { cn } from '../../lib/cn';
import { t } from '../../lib/copy';

const EMPTY: ContentPageDraft = {
  title_ar: '',
  title_en: '',
  body_ar: '',
  body_en: '',
  published: false,
};

/**
 * The pages the client app shows as they are: privacy, terms, support.
 *
 * The console writes both languages and decides whether a page is published.
 * An unpublished page is a 404 to the app, which shows its own empty state, so
 * nothing half-written ever reaches a person.
 */
export default function PagesPage() {
  const queryClient = useQueryClient();
  const pages = useQuery({ queryKey: ['content-pages'], queryFn: readPages });
  const [slug, setSlug] = useState<string | null>(null);
  const [draft, setDraft] = useState<ContentPageDraft>(EMPTY);
  const [saved, setSaved] = useState(false);
  const [confirming, setConfirming] = useState<null | 'publish' | 'unpublish'>(null);

  const rows: ContentPageRow[] = pages.data ?? [];
  const selected = rows.find((row) => row.slug === slug) ?? null;

  const page = useQuery({
    queryKey: ['content-page', slug],
    queryFn: () => readPage(slug as string),
    enabled: slug !== null,
  });

  useEffect(() => {
    // A failed read is not an empty page: it leaves the editor alone and the
    // screen says the read failed, so a published page is never replaced by a
    // blank draft that saving would write over.
    if (page.isError) return;
    const loaded = page.data;
    if (!loaded) {
      if (slug !== null && page.data === null) setDraft(EMPTY);
      return;
    }
    const asLoaded: ContentPageDraft = {
      title_ar: loaded.title_ar,
      title_en: loaded.title_en,
      body_ar: loaded.body_ar,
      body_en: loaded.body_en,
      published: loaded.published,
    };
    // What the page held when it was opened, kept so the undo can put it back.
    previous.current = asLoaded;
    setDraft(asLoaded);
  }, [page.data, page.isError, slug]);

    const previous = useRef<ContentPageDraft | null>(null);

const save = useMutation({
    mutationFn: () => savePage(slug as string, draft),
    onSuccess: async () => {
      setSaved(true);
      const before = previous.current;
      offerUndo({
        message: t('تم حفظ الصفحة'),
        onUndo: before
          ? async () => {
              await savePage(slug as string, before);
              await queryClient.invalidateQueries({ queryKey: ['content-pages'] });
              await queryClient.invalidateQueries({ queryKey: ['content-page', slug] });
            }
          : null,
        noUndoReason: t('الصفحة اللي قبل التعديل مش مقروءة، فمفيش رجوع من الشاشة دي.'),
      });
      await queryClient.invalidateQueries({ queryKey: ['content-pages'] });
      await queryClient.invalidateQueries({ queryKey: ['content-page', slug] });
    },
  });

  if (pages.isPending) {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow={t('المحتوى')} title={t('الصفحات')} />
        <Skeleton className="h-64 w-full rounded-card" />
      </div>
    );
  }

  if (pages.isError) {
    return <EmptyState icon="alert" title={t('تعذّرت قراءة الصفحات')} body={pages.error.message} />;
  }

  const canSave =
    slug !== null &&
    draft.title_ar.trim().length >= 2 &&
    draft.title_en.trim().length >= 2 &&
    draft.body_ar.trim().length >= 2 &&
    draft.body_en.trim().length >= 2;

  return (
    <div className="space-y-6">
      <ScreenHeader eyebrow={t('المحتوى')} title={t('الصفحات')} />

      {rows.length === 0 ? (
        <EmptyState
          icon="id-card"
          title={t('مفيش صفحات لسه')}
          body={t('الصفحات بتتكتب من هنا: الخصوصية والشروط والدعم.')}
        />
      ) : (
        <div className="grid gap-6 lg:grid-cols-[minmax(0,320px)_minmax(0,1fr)]">
          <Card className="p-0">
            <CardHeader label={t('كل الصفحات')} />
            <ul className="divide-y divide-hairline">
              {rows.map((row) => (
                <li key={row.slug}>
                  <button
                    type="button"
                    onClick={() => {
                      setSaved(false);
                      setSlug(row.slug);
                    }}
                    className={cn(
                      'flex w-full items-center justify-between gap-3 px-4 py-3 text-start',
                      row.slug === slug ? 'bg-surface' : 'bg-transparent',
                    )}
                  >
                    <span className="min-w-0">
                      <span className="block truncate text-sm text-fg">{row.title_ar || row.slug}</span>
                      <span className="block truncate text-xs text-fg-secondary">{row.slug}</span>
                    </span>
                    <Badge tone={row.published ? 'green' : 'neutral'}>
                      {row.published ? t('منشورة') : t('مسودة')}
                    </Badge>
                  </button>
                </li>
              ))}
            </ul>
          </Card>

          <Card className="space-y-4">
            <CardHeader
              label={selected ? selected.title_ar || selected.slug : t('اختار صفحة')}
              action={
                selected ? (
                  <span className="text-xs text-fg-secondary">
                    {t('آخر تحديث')} · {formatTimestamp(selected.updated_at)}
                  </span>
                ) : null
              }
            />
            {selected === null ? (
              <p className="px-4 pb-4 text-sm text-fg-secondary">
                {t('اختار صفحة من القائمة عشان تعدّلها.')}
              </p>
            ) : page.isPending ? (
              <Skeleton className="h-64 w-full rounded-card" />
            ) : page.isError ? (
              <div className="px-4 pb-4">
                <Notice tone="error" title={t('تعذّرت قراءة الصفحة')}>
                  {page.error.message}
                </Notice>
              </div>
            ) : (
              <div className="space-y-4 px-4 pb-4">
                <Field label={t('العنوان بالعربي')} htmlFor="title-ar">
                  <Input
                    id="title-ar"
                    value={draft.title_ar}
                    onChange={(event) => setDraft({ ...draft, title_ar: event.target.value })}
                  />
                </Field>
                <Field label={t('العنوان بالإنجليزي')} htmlFor="title-en">
                  <Input
                    id="title-en"
                    dir="ltr"
                    value={draft.title_en}
                    onChange={(event) => setDraft({ ...draft, title_en: event.target.value })}
                  />
                </Field>
                <Field label={t('النص بالعربي')} htmlFor="body-ar">
                  <Textarea
                    id="body-ar"
                    rows={8}
                    value={draft.body_ar}
                    onChange={(event) => setDraft({ ...draft, body_ar: event.target.value })}
                  />
                </Field>
                <Field label={t('النص بالإنجليزي')} htmlFor="body-en">
                  <Textarea
                    id="body-en"
                    dir="ltr"
                    rows={8}
                    value={draft.body_en}
                    onChange={(event) => setDraft({ ...draft, body_en: event.target.value })}
                  />
                </Field>
                <div className="flex flex-wrap items-center gap-3">
                  <Button
                    type="button"
                    loading={save.isPending}
                    disabled={!canSave}
                    onClick={() => save.mutate()}
                  >
                    {draft.published ? t('حفظ ونشر') : t('حفظ كمسودة')}
                  </Button>
                  <Button
                    type="button"
                    variant="ghost"
                    disabled={!canSave || save.isPending}
                    onClick={() => setConfirming(draft.published ? 'unpublish' : 'publish')}
                  >
                    {draft.published ? t('إلغاء النشر') : t('نشر')}
                  </Button>
                  {saved ? <Notice tone="info">{t('اتحفظت')}</Notice> : null}
                  {save.isError ? <Notice tone="error">{save.error.message}</Notice> : null}
                </div>
              </div>
            )}
          </Card>
        </div>
      )}

      <ConfirmDialog
        open={confirming !== null}
        title={confirming === 'publish' ? t('تنشر الصفحة؟') : t('تلغي نشر الصفحة؟')}
        body={
          confirming === 'publish'
            ? t('الصفحة تظهر في تطبيق العميل بالنص المكتوب هنا، بالعربي والإنجليزي، من غير مراجعة تانية.')
            : t('الصفحة تختفي من التطبيق، والعميل يشوف الحالة الفاضية بدالها. النص بيفضل محفوظ هنا.')
        }
        facts={[
          { label: t('الصفحة'), value: selected?.title_ar || selected?.slug || '' },
          { label: t('العنوان بالإنجليزي'), value: draft.title_en },
        ]}
        warning={confirming === 'publish' ? t('النص المنشور هو اللي بيوصل للعميل زي ما هو، فاقراه قبل النشر.') : null}
        confirmLabel={confirming === 'publish' ? t('أيوه، انشرها') : t('أيوه، الغِ النشر')}
        busy={save.isPending}
        onConfirm={() => {
          if (!selected) return;
          const next = { ...draft, published: confirming === 'publish' };
          setConfirming(null);
          setDraft(next);
          void savePage(selected.slug, next).then(async () => {
            setSaved(true);
            await queryClient.invalidateQueries({ queryKey: ['content-pages'] });
          });
        }}
        onClose={() => setConfirming(null)}
      />
    </div>
  );
}
