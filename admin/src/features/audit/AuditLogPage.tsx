import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { AUDIT_PAGE_SIZE, actionLabel, listAudit } from '../../data/audit';
import { formatTimestamp } from '../../lib/format';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { t, tt } from '../../lib/copy';

/**
 * The audit trail the API has been writing all along.
 *
 * Every decision this console makes is recorded server-side with who made it and
 * when; nothing showed it, so the record existed and no one could read it. This
 * screen is read-only on purpose: an audit log you can edit is not an audit log.
 */
export default function AuditLogPage() {
  const [page, setPage] = useState(0);
  const audit = useQuery({
    queryKey: ['audit', page],
    queryFn: () => listAudit(page),
    placeholderData: keepPreviousData,
  });

  const rows = audit.data?.rows ?? [];
  const total = audit.data?.total ?? 0;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('السجل')}
        title={t('سجل الإجراءات')}
        subtitle={t('كل قرار اتخذ من الكونسول: مين، وعمل إيه، وعلى أي صف، وإمتى. السجل بيتكتب على الخادم ومفيش طريقة تعدله من هنا.')}
      />

      <Card className="p-0">
        <CardHeader
          label={t('أحدث الإجراءات')}
          action={total > 0 ? <span className="num text-[11px] text-fg-dim">{total.toLocaleString('en-GB')}</span> : undefined}
        />

        <div className="px-5 pb-5 pt-3">
          {audit.isPending ? (
            <div className="space-y-1.5">
              {Array.from({ length: 6 }, (_, index) => (
                <Skeleton key={index} className="h-11 w-full rounded-inner" />
              ))}
            </div>
          ) : audit.isError ? (
            <EmptyState
              icon="alert"
              title={t('تعذّرت قراءة السجل')}
              body={audit.error.message}
              action={
                <Button variant="secondary" onClick={() => void audit.refetch()}>
                  {t('أعد المحاولة')}
                </Button>
              }
            />
          ) : rows.length === 0 ? (
            <div className="rounded-inner border border-hairline px-4 py-9 text-center">
              <p className="text-[13px] font-semibold text-fg-secondary">{t('لا يوجد إجراء مسجّل بعد')}</p>
              <p className="mx-auto mt-1.5 max-w-sm text-[11.5px] leading-relaxed text-fg-dim">
                {t('أول قرار تتخذه في الطلبات أو الإيصالات أو الباقات يظهر هنا بوقته وباسم من اتخذه.')}
              </p>
            </div>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th className="w-44">{t('الوقت')}</th>
                    <th className="w-56">{t('الحساب')}</th>
                    <th>{t('الإجراء')}</th>
                    <th className="w-40">{t('الصف')}</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((row) => (
                    <tr key={row.id}>
                      <td className="num whitespace-nowrap text-fg-secondary">{formatTimestamp(row.at)}</td>
                      <td className="text-fg-secondary">
                        {row.actorEmail ?? t('حساب غير مقروء')}
                        {row.ip ? <span className="block text-[11px] text-fg-dim">{row.ip}</span> : null}
                      </td>
                      <td>
                        <p className="text-fg">{t(actionLabel(row.action))}</p>
                        {row.details && Object.keys(row.details).length > 0 ? (
                          <p className="mt-0.5 line-clamp-1 text-[11px] text-fg-dim">
                            {Object.entries(row.details)
                              .map(([key, value]) => `${key}: ${typeof value === 'string' ? value : JSON.stringify(value)}`)
                              .join(' · ')}
                          </p>
                        ) : null}
                      </td>
                      <td className="text-fg-dim">
                        {row.entity ? (
                          <span>
                            {row.entity}
                            {row.entityId ? <span className="block truncate text-[11px]">{row.entityId}</span> : null}
                          </span>
                        ) : (
                          '—'
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}

          {total > AUDIT_PAGE_SIZE ? (
            <div className="pt-3">
              <Pagination page={page} pageSize={AUDIT_PAGE_SIZE} total={total} onPage={setPage} kind="message" />
            </div>
          ) : null}

          {rows.length > 0 ? (
            <p className="pt-2 text-[11px] leading-relaxed text-fg-dim">
              {tt`${rows.length} إجراء في الصفحة دي، من ${total}.`}
            </p>
          ) : null}
        </div>
      </Card>
    </div>
  );
}
