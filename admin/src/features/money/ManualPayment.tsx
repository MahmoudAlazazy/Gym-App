import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Card } from '../../ui/Card';
import { Button } from '../../ui/Button';
import { Field, Input, Select } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { formatCents } from '../../domain/money';
import { PAYMENT_KINDS, PAYMENT_KIND_HINTS, PAYMENT_KIND_LABELS, splitForKind, type PaymentKind } from '../../domain/paymentKind';
import { recordPayment } from '../../data/money';
import { listCoachOptions } from '../../data/coaches';
import { listClientOptions } from '../../data/money';
import { t } from '../../lib/copy';

/** One month to twelve, the way the admin says them. */
const DURATION_MONTHS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

const DURATION_LABELS: Record<number, string> = {
  1: t('شهر'),
  2: t('شهرين'),
  3: t('3 شهور'),
  4: t('4 شهور'),
  5: t('5 شهور'),
  6: t('6 شهور'),
  7: t('7 شهور'),
  8: t('8 شهور'),
  9: t('9 شهور'),
  10: t('10 شهور'),
  11: t('11 شهر'),
  12: t('سنة'),
};

/**
 * Recording money by hand.
 *
 * The kind is the first question because it decides what the money is: only a
 * client paying a coach carries a commission, and the split under the amount is
 * shown before it is saved so the admin sees what he is about to book.
 */
export function ManualPayment({ clientPaymentPercent }: { clientPaymentPercent: number | null }) {
  const queryClient = useQueryClient();
  const [kind, setKind] = useState<PaymentKind>('client_payment');
  const [amount, setAmount] = useState('');
  const [coachId, setCoachId] = useState('');
  const [clientId, setClientId] = useState('');
  const [method, setMethod] = useState('');
  const [duration, setDuration] = useState(1);
  const [durationOpen, setDurationOpen] = useState(false);

  const coaches = useQuery({ queryKey: ['coach-options'], queryFn: listCoachOptions });
  const clients = useQuery({ queryKey: ['client-options'], queryFn: listClientOptions });

  const amountCents = useMemo(() => {
    const value = Number(amount.replace(/[^\d.]/g, ''));
    return Number.isFinite(value) ? Math.round(value * 100) : 0;
  }, [amount]);
  const split = splitForKind(kind, amountCents, clientPaymentPercent);

  const save = useMutation({
    mutationFn: () =>
      recordPayment({
        kind,
        durationMonths: duration,
        amountCents,
        coachId: kind === 'client_platform' ? null : coachId || null,
        clientId: kind === 'coach_subscription' ? null : clientId || null,
        method: method.trim() || null,
        reference: null,
      }),
    onSuccess: () => {
      setAmount('');
      setMethod('');
      void queryClient.invalidateQueries({ queryKey: ['payments'] });
      void queryClient.invalidateQueries({ queryKey: ['revenue'] });
      void queryClient.invalidateQueries({ queryKey: ['earnings'] });
      void queryClient.invalidateQueries({ queryKey: ['stats'] });
    },
  });

  const canSave = amountCents > 0 && !save.isPending;

  return (
    <Card className="p-5">
      <h2 className="section-heading">{t('تسجيل دفعة')}</h2>
      <p className="mt-1.5 text-[12.5px] text-fg-secondary">
        {t('الدفعة دي بتاعة إيه؟ الاختيار هو اللي بيحدد هل العمولة تتخصم ولا لأ.')}
      </p>

      <div className="mt-4 grid gap-2 sm:grid-cols-3">
        {PAYMENT_KINDS.map((option) => {
          const active = option === kind;
          return (
            <button
              key={option}
              type="button"
              onClick={() => setKind(option)}
              aria-pressed={active}
              className={
                'rounded-xl border px-3.5 py-3 text-start transition-colors ' +
                (active ? 'border-hairline-strong bg-surface-card' : 'border-hairline bg-surface-alt hover:border-white/25')
              }
            >
              <span className="block text-[13px] font-semibold text-fg">{PAYMENT_KIND_LABELS[option]}</span>
              <span className="mt-0.5 block text-[11px] text-fg-dim">{PAYMENT_KIND_HINTS[option]}</span>
            </button>
          );
        })}
      </div>

      <div className="mt-4 grid gap-3 sm:grid-cols-2">
        <Field label={t('المدرب')} htmlFor="manual-payment-coach">
          <Select
            id="manual-payment-coach"
            value={coachId}
            disabled={kind === 'client_platform'}
            onChange={(event) => setCoachId(event.target.value)}
          >
            <option value="">{t('بدون مدرب')}</option>
            {(coaches.data ?? []).map((coach) => (
              <option key={coach.id} value={coach.id}>
                {coach.name}
              </option>
            ))}
          </Select>
        </Field>
        <Field label={t('العميل')} htmlFor="manual-payment-client">
          <Select
            id="manual-payment-client"
            value={clientId}
            disabled={kind === 'coach_subscription'}
            onChange={(event) => setClientId(event.target.value)}
          >
            <option value="">{t('بدون عميل')}</option>
            {(clients.data ?? []).map((client) => (
              <option key={client.id} value={client.id}>
                {client.name}
              </option>
            ))}
          </Select>
        </Field>
        <Field label={t('المبلغ (جنيه)')} htmlFor="manual-payment-amount">
          <Input
            id="manual-payment-amount"
            inputMode="decimal"
            placeholder="0.00"
            value={amount}
            onChange={(event) => setAmount(event.target.value)}
          />
        </Field>
        <Field label={t('طريقة الدفع')} htmlFor="manual-payment-method">
          <Input
            id="manual-payment-method"
            placeholder={t('تحويل بنكي')}
            value={method}
            onChange={(event) => setMethod(event.target.value)}
          />
        </Field>
        <Field label={t('المدة')} hint={t('الشهر لحد سنة')} htmlFor="manual-payment-duration">
          <div className="relative">
            <button
              id="manual-payment-duration"
              type="button"
              aria-haspopup="listbox"
              aria-expanded={durationOpen}
              onClick={() => setDurationOpen((open) => !open)}
              className="flex h-11 w-full items-center justify-between rounded-xl border border-hairline bg-field px-3.5 text-start text-sm text-fg"
            >
              <span>{DURATION_LABELS[duration]}</span>
              <span className="text-fg-dim">▾</span>
            </button>
            {durationOpen ? (
              <ul
                role="listbox"
                className="absolute z-20 mt-1 max-h-64 w-full overflow-auto rounded-xl border border-hairline-strong bg-surface-card p-1 shadow-lg"
              >
                {DURATION_MONTHS.map((months) => (
                  <li key={months}>
                    <button
                      type="button"
                      role="option"
                      aria-selected={months === duration}
                      onClick={() => {
                        setDuration(months);
                        setDurationOpen(false);
                      }}
                      className={
                        'w-full rounded-lg px-3 py-2 text-start text-[13px] ' +
                        (months === duration ? 'bg-surface-alt text-fg' : 'text-fg-secondary hover:bg-surface-alt')
                      }
                    >
                      {DURATION_LABELS[months]}
                    </button>
                  </li>
                ))}
              </ul>
            ) : null}
          </div>
        </Field>
      </div>

      <p className="mt-3 border-t border-hairline pt-3 text-[11.5px] text-fg-secondary">
        {split.percent === null
          ? `${t('المنصة')} ${formatCents(split.platformCents, 'EGP')} · ${t('مدفوع للمنصة بالكامل، بدون عمولة')}`
          : `${t('المنصة')} ${formatCents(split.platformCents, 'EGP')} · ${t('للمدرب')} ${formatCents(split.coachCents, 'EGP')} — ${t('بنسبة')} ${split.percent}%`}
      </p>

      {save.isError ? (
        <div className="mt-3">
          <Notice tone="warn" title={t('الدفعة لم تُسجّل')}>
            {' '}
            {(save.error as Error).message}{' '}
          </Notice>
        </div>
      ) : null}

      <div className="mt-4 flex justify-end">
        <Button onClick={() => save.mutate()} disabled={!canSave} loading={save.isPending}>
          {t('تسجيل الدفعة')}
        </Button>
      </div>
    </Card>
  );
}
