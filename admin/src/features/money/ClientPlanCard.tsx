import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Card } from '../../ui/Card';
import { Button } from '../../ui/Button';
import { Field, Input } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { readClientPlan, saveClientPlan } from '../../data/money';
import { formatCents } from '../../domain/money';
import { t } from '../../lib/copy';

const toEgp = (cents: number | null): string => (cents === null ? '' : (cents / 100).toFixed(2));
const toCents = (value: string): number => {
  const parsed = Number(value.replace(/[^\d.]/g, ''));
  return Number.isFinite(parsed) ? Math.round(parsed * 100) : 0;
};

/**
 * The client's own plan.
 *
 * A client with no coach pays the platform for his own plan; these two prices
 * are what the app shows him. They are the platform's in full, so no commission
 * is applied to this stream anywhere.
 */
export function ClientPlanCard() {
  const queryClient = useQueryClient();
  const plan = useQuery({ queryKey: ['client-plan'], queryFn: readClientPlan });
  const [monthly, setMonthly] = useState('');
  const [quarterly, setQuarterly] = useState('');

  useEffect(() => {
    if (!plan.data) return;
    setMonthly(toEgp(plan.data.monthlyCents));
    setQuarterly(toEgp(plan.data.quarterlyCents));
  }, [plan.data]);

  const save = useMutation({
    mutationFn: () =>
      saveClientPlan({
        monthlyCents: toCents(monthly),
        quarterlyCents: quarterly.trim() === '' ? null : toCents(quarterly),
      }),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['client-plan'] });
      void queryClient.invalidateQueries({ queryKey: ['settings'] });
    },
  });

  const current = plan.data;
  const monthlyCents = toCents(monthly);
  const dirty =
    current !== undefined &&
    (monthlyCents !== (current.monthlyCents ?? 0) ||
      (quarterly.trim() === '' ? null : toCents(quarterly)) !== current.quarterlyCents);

  return (
    <Card className="p-5">
      <h2 className="section-heading">{t('اشتراك العميل من غير مدرب')}</h2>
      <p className="mt-1.5 text-[12.5px] text-fg-secondary">
        {t('سعر الأدمن بيحدده، وهو اللي بيظهر للعميل في التطبيق. للمنصة بالكامل.')}
      </p>

      <div className="mt-4 grid gap-3 sm:grid-cols-2">
        <Field label={t('شهري (جنيه)')} hint={t('السعر الأساسي')} htmlFor="client-plan-monthly">
          <Input
            id="client-plan-monthly"
            inputMode="decimal"
            placeholder="0.00"
            value={monthly}
            onChange={(event) => setMonthly(event.target.value)}
          />
        </Field>
        <Field label={t('ربع سنوي (جنيه)')} hint={t('سعر تاني اختياري')} htmlFor="client-plan-quarterly">
          <Input
            id="client-plan-quarterly"
            inputMode="decimal"
            placeholder="—"
            value={quarterly}
            onChange={(event) => setQuarterly(event.target.value)}
          />
        </Field>
      </div>

      {current === undefined ? null : current.monthlyCents === null ? (
        <p className="mt-3 text-[11.5px] text-fg-dim">{t('لسه مفيش سعر محدد.')}</p>
      ) : (
        <p className="mt-3 text-[11.5px] text-fg-dim">
          {t('المحفوظ دلوقتي')} {formatCents(current.monthlyCents, 'EGP')}
          {current.quarterlyCents === null ? '' : ` · ${formatCents(current.quarterlyCents, 'EGP')}`}
        </p>
      )}

      {save.isError ? (
        <div className="mt-3">
          <Notice tone="warn" title={t('السعر لم يُحفظ')}>
            {' '}
            {(save.error as Error).message}{' '}
          </Notice>
        </div>
      ) : null}

      <div className="mt-4 flex justify-end">
        <Button onClick={() => save.mutate()} disabled={!dirty || save.isPending} loading={save.isPending}>
          {t('حفظ السعر')}
        </Button>
      </div>
    </Card>
  );
}
