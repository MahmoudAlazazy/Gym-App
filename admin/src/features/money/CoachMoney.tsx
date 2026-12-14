import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { supabase } from '../../lib/supabase';
import { useIdentity } from '../../app/identity';
import { formatCents, formatMonth } from '../../domain/money';
import { formatTimestamp } from '../../lib/format';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { StatCard, StatCardSkeleton } from '../../ui/StatCard';
import { Skeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

interface PaymentLine {
  id: string;
  amountCents: number;
  currency: string | null;
  status: string;
  createdAt: string;
}

/**
 * A coach's money, read from the payments attached to his own subscriptions.
 *
 * The admin screen uses the platform revenue view; that view is admin-only on
 * purpose, so a coach gets the same question answered from the rows he is
 * allowed to read instead of a blank screen with a warning on it.
 */
export default function CoachMoney() {
  const identity = useIdentity();
  const money = useQuery({
    queryKey: ['coach-money', identity.userId],
    queryFn: async () => {
      const { data: subs, error } = await supabase()
        .from('subscriptions')
        .select('id')
        .eq('coach_id', identity.userId);
      if (error) throw new Error(error.message);
      const ids = (subs ?? []).map((row) => row.id);
      if (ids.length === 0) return { payments: [] as PaymentLine[] };

      const { data, error: paidError } = await supabase()
        .from('payments')
        .select('id, amount_cents, currency, status, created_at')
        .in('subscription_id', ids)
        .order('created_at', { ascending: false })
        .limit(200);
      if (paidError) throw new Error(paidError.message);
      return {
        payments: (data ?? []).map((row) => ({
          id: row.id,
          amountCents: Number(row.amount_cents),
          currency: row.currency,
          status: row.status,
          createdAt: row.created_at,
        })),
      };
    },
  });

  const payments = money.data?.payments ?? [];
  const paid = payments.filter((row) => row.status === 'paid');
  const total = paid.reduce((sum, row) => sum + row.amountCents, 0);
  const currency = paid[0]?.currency ?? null;

  const byMonth = new Map<string, number>();
  for (const row of paid) {
    const key = `${row.createdAt.slice(0, 7)}-01`;
    byMonth.set(key, (byMonth.get(key) ?? 0) + row.amountCents);
  }
  const months = [...byMonth.entries()].sort((a, b) => (a[0] < b[0] ? 1 : -1));

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('المدفوعات')}
        title={t('فلوسك')}
        subtitle={t('المدفوعات على اشتراكاتك. لا توجد عمولة منصة هنا؛ نسبتها وإعداداتها عند الأدمن.')}
      />

      {money.isError ? (
        <EmptyState
          icon="alert"
          title={t('تعذّرت قراءة المدفوعات')}
          body={String(money.error)}
          action={
            <Button variant="secondary" onClick={() => void money.refetch()}>
              {' '}{t('أعد المحاولة')}{' '}</Button>
          }
        />
      ) : (
        <>
          <div className="grid gap-3 sm:grid-cols-3">
            {money.isPending ? (
              Array.from({ length: 3 }, (_, index) => <StatCardSkeleton key={index} />)
            ) : (
              <>
                <StatCard label={t('إجمالي المدفوع')} value={formatCents(total, currency)} hint={tt`${paid.length} دفعة مدفوعة`} />
                <StatCard label={t('عدد الدفعات')} value={payments.length} hint={t('كل الحالات، مدفوعة وغيرها')} />
                <StatCard
                  label={t('آخر دفعة')}
                  value={paid[0] ? formatCents(paid[0].amountCents, paid[0].currency) : t('لا يوجد')}
                  tone={paid[0] ? 'default' : 'muted'}
                  hint={paid[0] ? formatTimestamp(paid[0].createdAt) : t('لا توجد دفعة مسجّلة بعد')}
                />
              </>
            )}
          </div>

          <div className="grid gap-4 lg:grid-cols-[1fr_1.4fr]">
            <Card>
              <CardHeader label={t('بالإيراد بالشهر')} />
              <div className="px-5 pb-5 pt-3">
                {money.isPending ? (
                  <Skeleton className="h-32 w-full rounded-inner" />
                ) : months.length === 0 ? (
                  <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                    {' '}{t('لا توجد دفعات مدفوعة بعد، فلا شهر يُحسب.')}{' '}</p>
                ) : (
                  <ul className="space-y-2">
                    {months.map(([month, cents]) => (
                      <li key={month} className="flex items-baseline justify-between gap-3 border-b border-hairline pb-2 last:border-b-0">
                        <span className="text-[12.5px] text-fg-secondary">{formatMonth(month)}</span>
                        <span className="num text-[13px] font-semibold text-fg">{formatCents(cents, currency)}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
            </Card>

            <Card>
              <CardHeader label={t('الدفعات')} action={<span className="num text-[11px] text-fg-dim">{payments.length} {' '}{t('دفعة')}</span>} />
              <div className="px-5 pb-5 pt-3">
                {money.isPending ? (
                  <Skeleton className="h-40 w-full rounded-inner" />
                ) : payments.length === 0 ? (
                  <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                    {' '}{t('لا توجد دفعات على اشتراكاتك. إذا كان هناك عميل يدفع، فالمعاملة تُكتب من بوابة الدفع لا من هنا.')}{' '}</p>
                ) : (
                  <div className="table-frame">
                    <table className="data-table">
                      <thead>
                        <tr>
                          <th>{t('التاريخ')}</th>
                          <th>{t('القيمة')}</th>
                          <th>{t('الحالة')}</th>
                        </tr>
                      </thead>
                      <tbody>
                        {payments.map((row) => (
                          <tr key={row.id}>
                            <td className="whitespace-nowrap text-fg-secondary">{formatTimestamp(row.createdAt)}</td>
                            <td className="num whitespace-nowrap text-fg">{formatCents(row.amountCents, row.currency)}</td>
                            <td className="text-fg-secondary">{row.status}</td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </Card>
          </div>

          <p className="text-[11.5px] text-fg-dim">
            {' '}{t('تريد تفاصيل عميل معيّن؟')}{' '}<Link to="/clients" className="text-fg hover:text-red">{t('افتح قايمة عملائك')}</Link>.
          </p>
        </>
      )}
    </div>
  );
}
