import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Card } from '../../ui/Card';
import { Button } from '../../ui/Button';
import { Field, Input } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import {
  readClientPlan,
  readPaymentDestinations,
  saveClientPlan,
  savePaymentDestinations,
  type PaymentDestinationRow,
} from '../../data/money';
import { formatCents } from '../../domain/money';
import { t } from '../../lib/copy';

const toEgp = (cents: number | null): string => (cents === null ? '' : (cents / 100).toFixed(2));
const toCents = (value: string): number => {
  const parsed = Number(value.replace(/[^\d.]/g, ''));
  return Number.isFinite(parsed) ? Math.round(parsed * 100) : 0;
};

/**
 * The client's own plan, and where the money for it is sent.
 *
 * A client with no coach pays the platform for his own plan; these two prices
 * are what the app shows him, and the destinations below are the numbers he
 * transfers to before he uploads a receipt. Both are data: a fourth destination
 * is a row the admin adds here, not a deploy.
 */
export function ClientPlanCard() {
  const queryClient = useQueryClient();
  const plan = useQuery({ queryKey: ['client-plan'], queryFn: readClientPlan });
  const destinations = useQuery({ queryKey: ['payment-destinations'], queryFn: readPaymentDestinations });
  const [monthly, setMonthly] = useState('');
  const [quarterly, setQuarterly] = useState('');
  const [rows, setRows] = useState<PaymentDestinationRow[]>([]);

  useEffect(() => {
    if (!plan.data) return;
    setMonthly(toEgp(plan.data.monthlyCents));
    setQuarterly(toEgp(plan.data.quarterlyCents));
  }, [plan.data]);

  useEffect(() => {
    if (!destinations.data) return;
    setRows(destinations.data);
  }, [destinations.data]);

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

  const saveDestinations = useMutation({
    mutationFn: () => savePaymentDestinations(rows),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['payment-destinations'] });
    },
  });

  const current = plan.data;
  const monthlyCents = toCents(monthly);
  const dirty =
    current !== undefined &&
    (monthlyCents !== (current.monthlyCents ?? 0) ||
      (quarterly.trim() === '' ? null : toCents(quarterly)) !== current.quarterlyCents);

  const updateRow = (index: number, patch: Partial<PaymentDestinationRow>) =>
    setRows((prev) => prev.map((row, i) => (i === index ? { ...row, ...patch } : row)));

  const addRow = () =>
    setRows((prev) => [...prev, { kind: `custom_${prev.length + 1}_${Date.now()}`, label: '', value: '' }]);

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

      {/* Where the money goes. The same list feeds both apps' payment screens. */}
      <div className="mt-5 border-t border-hairline pt-4">
        <h3 className="text-[13px] font-semibold text-fg">{t('أرقام الدفع')}</h3>
        <p className="mt-1 text-[11.5px] text-fg-secondary">
          {t('الأرقام دي بتظهر للعميل والمدرب فوق رفع الإيصال. سيبها فاضية لو مش عايزها تظهر.')}
        </p>

        <div className="mt-3 space-y-2">
          {rows.map((row, index) => (
            <div key={row.kind} className="flex items-end gap-2">
              <div className="w-36">
                {index < 3 ? (
                  <p className="pb-2.5 text-[12px] text-fg-secondary">{row.label}</p>
                ) : (
                  <Input
                    aria-label={t('اسم الرقم')}
                    placeholder={t('اسم الرقم')}
                    value={row.label}
                    onChange={(event) => updateRow(index, { label: event.target.value })}
                  />
                )}
              </div>
              <div className="flex-1">
                <Input
                  aria-label={row.label || t('الرقم')}
                  placeholder={row.kind === 'instapay' ? 'name@instapay' : '01xxxxxxxxx'}
                  dir="ltr"
                  value={row.value}
                  onChange={(event) => updateRow(index, { value: event.target.value })}
                />
              </div>
            </div>
          ))}
        </div>

        {saveDestinations.isError ? (
          <div className="mt-3">
            <Notice tone="warn" title={t('الأرقام لم تُحفظ')}>
              {' '}
              {(saveDestinations.error as Error).message}{' '}
            </Notice>
          </div>
        ) : null}

        <div className="mt-3 flex justify-between">
          <Button variant="secondary" size="sm" onClick={addRow}>
            {t('إضافة رقم')}
          </Button>
          <Button onClick={() => saveDestinations.mutate()} loading={saveDestinations.isPending}>
            {t('حفظ أرقام الدفع')}
          </Button>
        </div>
      </div>
    </Card>
  );
}
