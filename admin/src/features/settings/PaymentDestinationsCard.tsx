import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Card } from '../../ui/Card';
import { Button } from '../../ui/Button';
import { Input } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { Skeleton } from '../../ui/Skeleton';
import { readPaymentDestinations, savePaymentDestinations, type PaymentDestinationRow } from '../../data/money';
import { t } from '../../lib/copy';

/**
 * Where the money is sent.
 *
 * These are the numbers a client or a coach transfers to before he uploads a
 * receipt, and the same list feeds both apps. It is data: a fourth destination
 * is a row the admin adds here, not a deploy. Empty means the payment screen in
 * the app shows nothing to transfer to, which is said plainly rather than left
 * as three blank boxes.
 */
export function PaymentDestinationsCard() {
  const queryClient = useQueryClient();
  const destinations = useQuery({ queryKey: ['payment-destinations'], queryFn: readPaymentDestinations });
  const [rows, setRows] = useState<PaymentDestinationRow[]>([]);

  useEffect(() => {
    if (!destinations.data) return;
    setRows(destinations.data);
  }, [destinations.data]);

  const save = useMutation({
    mutationFn: () => savePaymentDestinations(rows),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['payment-destinations'] });
    },
  });

  const updateRow = (index: number, patch: Partial<PaymentDestinationRow>) =>
    setRows((prev) => prev.map((row, i) => (i === index ? { ...row, ...patch } : row)));

  const addRow = () =>
    setRows((prev) => [...prev, { kind: `custom_${prev.length + 1}_${Date.now()}`, label: '', value: '' }]);

  const saved = destinations.data ?? [];
  const nothingSaved = saved.length > 0 && saved.every((row) => row.value.trim() === '');

  return (
    <Card className="p-5">
      <h2 className="section-heading">{t('أرقام الدفع')}</h2>
      <p className="mt-1.5 text-[12.5px] text-fg-secondary">
        {t('الأرقام دي بتظهر للعميل والمدرب فوق رفع الإيصال. سيبها فاضية لو مش عايزها تظهر.')}
      </p>

      {destinations.isPending ? (
        <Skeleton className="mt-4 h-24 w-full rounded-[14px]" />
      ) : (
        <>
          {/* One short line that wraps inside its own box: the longer sentence
              ran to the card's edge and read as if it had been cut. */}
          {nothingSaved ? (
            <div className="mt-3 rounded-[12px] border border-dashed border-hairline-strong px-3.5 py-3">
              <p className="whitespace-normal break-words text-[12px] leading-relaxed text-fg-dim">
                {t('مفيش أرقام محفوظة لسه. اكتب رقم واحد على الأقل واحفظ.')}
              </p>
            </div>
          ) : null}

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

          {save.isError ? (
            <div className="mt-3">
              <Notice tone="warn" title={t('الأرقام لم تُحفظ')}>
                {' '}
                {(save.error as Error).message}{' '}
              </Notice>
            </div>
          ) : null}

          <div className="mt-3 flex justify-between">
            <Button variant="secondary" size="sm" onClick={addRow}>
              {t('إضافة رقم')}
            </Button>
            <Button onClick={() => save.mutate()} loading={save.isPending}>
              {t('حفظ أرقام الدفع')}
            </Button>
          </div>
        </>
      )}
    </Card>
  );
}
