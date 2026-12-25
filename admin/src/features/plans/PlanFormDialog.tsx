import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { listCoachOptions } from '../../data/coaches';
import { createPlan } from '../../data/plans';
import { Button } from '../../ui/Button';
import { Field, Input, Select, Textarea } from '../../ui/Field';
import { Icon } from '../../ui/Icon';
import { t } from '../../lib/copy';

/** Lines in a textarea are the features: one line, one feature. */
function lines(value: string): string[] {
  return value
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line !== '');
}

/**
 * Writing a plan the club owns.
 *
 * The club's plans are the ones a client sees on every coach's page, so this
 * dialog is the admin's price list, not a review: what he writes here is on sale
 * the moment it is written. A plan can be written for one coach only, and then
 * it shows on that coach's page alone.
 *
 * The fields are the ones a coach fills in his own app, plus the target: the
 * same plan, written by the other side.
 */
export function PlanFormDialog({ open, onClose }: { open: boolean; onClose: () => void }) {
  const queryClient = useQueryClient();
  const [coachId, setCoachId] = useState('');
  const [nameAr, setNameAr] = useState('');
  const [name, setName] = useState('');
  const [price, setPrice] = useState('');
  const [intervalMonths, setIntervalMonths] = useState('1');
  const [sessions, setSessions] = useState('');
  const [featuresAr, setFeaturesAr] = useState('');
  const [features, setFeatures] = useState('');

  const coaches = useQuery({ queryKey: ['coach-options'], queryFn: listCoachOptions, staleTime: 5 * 60_000, enabled: open });

  const create = useMutation({
    mutationFn: createPlan,
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['plans'] });
      await queryClient.invalidateQueries({ queryKey: ['coaches'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
      onClose();
    },
  });

  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape' && !create.isPending) onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, create.isPending, onClose]);

  if (!open) return null;

  const priceCents = Math.round(Number(price) * 100);
  const valid =
    nameAr.trim().length >= 2 &&
    name.trim().length >= 2 &&
    price.trim() !== '' &&
    Number.isFinite(priceCents) &&
    priceCents >= 0;

  function submit() {
    if (!valid || create.isPending) return;
    create.mutate({
      coachId: coachId === '' ? null : coachId,
      name: name.trim(),
      nameAr: nameAr.trim(),
      priceCents,
      intervalMonths: Number(intervalMonths),
      sessionsPerMonth: sessions.trim() === '' ? null : Number(sessions),
      features: lines(features),
      featuresAr: lines(featuresAr),
    });
  }

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center p-4"
      role="presentation"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget && !create.isPending) onClose();
      }}
    >
      <div aria-hidden className="absolute inset-0 bg-ink/80 backdrop-blur-[2px]" />

      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="plan-form-title"
        className="relative flex max-h-[92vh] w-full max-w-2xl flex-col overflow-hidden rounded-card border border-hairline-strong bg-surface-card shadow-lift"
      >
        <div className="flex items-start gap-3 border-b border-hairline px-5 py-4">
          <span aria-hidden className="mt-0.5 grid h-8 w-8 shrink-0 place-items-center rounded-full bg-white/[0.06] text-fg">
            <Icon name="check" size={16} />
          </span>
          <div className="min-w-0">
            <p id="plan-form-title" className="text-[15px] font-semibold leading-snug text-fg">
              {t('باقة جديدة')}
            </p>
            <p className="mt-1 text-[12.5px] leading-relaxed text-fg-secondary">
              {t('الباقة اللي بتكتبها هنا بتتعرض على العملاء على طول. لو اخترت مدرب معيّن، بتظهر على صفحته هو بس.')}
            </p>
          </div>
        </div>

        <div className="min-h-0 flex-1 overflow-y-auto px-5 py-4">
          <div className="grid gap-4 sm:grid-cols-2">
            <Field
              label={t('لمين؟')}
              hint={
                coachId === ''
                  ? t('كل المدربين تعني إن الباقة بتظهر على صفحة كل مدرب.')
                  : t('بتظهر على صفحة المدرب ده بس.')
              }
            >
              <Select value={coachId} onChange={(event) => setCoachId(event.target.value)} aria-label={t('لمين؟')}>
                <option value="">{t('كل المدربين')}</option>
                {(coaches.data ?? []).map((coach) => (
                  <option key={coach.id} value={coach.id}>
                    {coach.name}
                  </option>
                ))}
              </Select>
            </Field>

            <Field label={t('المدة')}>
              <Select
                value={intervalMonths}
                onChange={(event) => setIntervalMonths(event.target.value)}
                aria-label={t('المدة')}
              >
                <option value="1">{t('كل شهر')}</option>
                <option value="3">{t('كل 3 شهور')}</option>
                <option value="6">{t('كل 6 شهور')}</option>
                <option value="12">{t('كل سنة')}</option>
              </Select>
            </Field>

            <Field label={t('الاسم بالعربي')} htmlFor="plan-name-ar">
              <Input
                id="plan-name-ar"
                value={nameAr}
                onChange={(event) => setNameAr(event.target.value)}
                placeholder={t('باقة الشهر')}
              />
            </Field>

            <Field label={t('الاسم بالإنجليزي')} htmlFor="plan-name-en">
              <Input
                id="plan-name-en"
                value={name}
                onChange={(event) => setName(event.target.value)}
                placeholder="Monthly plan"
                dir="ltr"
              />
            </Field>

            <Field label={t('السعر (ج.م)')} htmlFor="plan-price">
              <Input
                id="plan-price"
                value={price}
                onChange={(event) => setPrice(event.target.value)}
                inputMode="numeric"
                placeholder="800"
                dir="ltr"
              />
            </Field>

            <Field label={t('جلسات في الشهر')} htmlFor="plan-sessions" hint={t('اتركه فاضي لو الباقة من غير عدد جلسات.')}>
              <Input
                id="plan-sessions"
                value={sessions}
                onChange={(event) => setSessions(event.target.value)}
                inputMode="numeric"
                placeholder="12"
                dir="ltr"
              />
            </Field>

            <Field label={t('المميزات بالعربي')} htmlFor="plan-features-ar" hint={t('ميزة في كل سطر.')}>
              <Textarea
                id="plan-features-ar"
                value={featuresAr}
                onChange={(event) => setFeaturesAr(event.target.value)}
              />
            </Field>

            <Field label={t('المميزات بالإنجليزي')} htmlFor="plan-features-en" hint={t('ميزة في كل سطر.')}>
              <Textarea
                id="plan-features-en"
                value={features}
                onChange={(event) => setFeatures(event.target.value)}
                dir="ltr"
              />
            </Field>
          </div>

          {create.isError ? (
            <p className="mt-4 rounded-inner border border-red/30 bg-red/[0.07] px-3 py-2 text-[11.5px] leading-relaxed text-red">
              {create.error.message}
            </p>
          ) : null}
        </div>

        <div className="flex flex-wrap items-center justify-end gap-2 border-t border-hairline px-5 py-4">
          <Button variant="secondary" size="sm" onClick={onClose} disabled={create.isPending}>
            {t('إلغاء')}
          </Button>
          <Button size="sm" loading={create.isPending} disabled={!valid} onClick={submit}>
            {t('أنشئ الباقة')}
          </Button>
        </div>
      </div>
    </div>
  );
}
