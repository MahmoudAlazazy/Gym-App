import { useEffect, useMemo, useRef, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import { readSettings, saveSettings } from '../../data/settings';
import { offerUndo } from '../../lib/undo';
import { earningsByCoach, revenueByMonth } from '../../data/money';
import type { CommissionBasis } from '../../lib/database.types';
import { commission, commissionReason, type CommissionConfig } from '../../domain/commission';
import { formatCents, formatMonth } from '../../domain/money';
import { formatTimestamp } from '../../lib/format';
import { Button } from '../../ui/Button';
import { Card } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { ConfirmDialog } from '../../ui/ConfirmDialog';
import { cn } from '../../lib/cn';
import { t, tt } from '../../lib/copy';
import { counted } from '../../lib/arabic';
import { PaymentDestinationsCard } from './PaymentDestinationsCard';

function parsePercent(value: string): number | null {
  const trimmed = value.trim();
  if (trimmed === '') return null;
  const parsed = Number(trimmed);
  return Number.isFinite(parsed) ? parsed : null;
}

/**
 * A field that is not empty and not a number between 0 and 100.
 *
 * "12أ" parses to null, which used to read as "no rate", so the save button
 * stayed enabled and pressing it wrote null: one wrong keystroke cleared the
 * commission. A value the box cannot read is now a refusal, not a deletion.
 */
function invalidPercent(value: string): boolean {
  const trimmed = value.trim();
  if (trimmed === '') return false;
  const parsed = parsePercent(value);
  return parsed === null || parsed < 0 || parsed > 100;
}

/** One tap on a stepper from an empty field has to land on a usable number. */
function step(value: string, delta: number): string {
  const parsed = parsePercent(value);
  if (parsed === null) return delta > 0 ? '1' : '';
  const next = Math.min(100, Math.max(0, parsed + delta));
  return String(Number(next.toFixed(1)));
}

const BASIS_OPTIONS: { value: CommissionBasis; label: string; line: string }[] = [
  { value: 'coach_subscription', get label() { return t('اشتراكات المدربين'); }, get line() { return t('نصيب من المبلغ الذي يدفعه العميل لخطة المدرب.'); } },
  { value: 'client_payment', get label() { return t('مدفوعات العملاء'); }, get line() { return t('نصيب من دفع العميل نفسه.'); } },
  { value: 'both', get label() { return t('الاتنين'); }, get line() { return t('نصيب من النوعين.'); } },
];

export default function SettingsPage() {
  const { userId } = useIdentity();
  const queryClient = useQueryClient();
  const settings = useQuery({ queryKey: ['settings'], queryFn: readSettings });
  const revenue = useQuery({ queryKey: ['revenue'], queryFn: revenueByMonth });
  const earnings = useQuery({ queryKey: ['earnings'], queryFn: earningsByCoach });

  const [coachPercent, setCoachPercent] = useState('');
  const [clientPercent, setClientPercent] = useState('');
  const [basis, setBasis] = useState<'' | CommissionBasis>('');
  const [saved, setSaved] = useState(false);
  const [editing, setEditing] = useState(false);
  const [confirming, setConfirming] = useState(false);

  const current = settings.data?.status === 'ok' ? settings.data.settings : null;

  useEffect(() => {
    if (!current) return;
    // What is stored right now, kept so the undo has something to put back.
    previous.current = {
      percentCoachSubscription: current.commissionPercentCoachSubscription,
      percentClientPayment: current.commissionPercentClientPayment,
      basis: current.commissionBasis ?? null,
    };
    setCoachPercent(current.commissionPercentCoachSubscription === null ? '' : String(current.commissionPercentCoachSubscription));
    setClientPercent(current.commissionPercentClientPayment === null ? '' : String(current.commissionPercentClientPayment));
    setBasis(current.commissionBasis ?? '');
  }, [current]);

    const previous = useRef<{ percentCoachSubscription: number | null; percentClientPayment: number | null; basis: CommissionBasis | null } | null>(null);

const save = useMutation({
    mutationFn: () =>
      saveSettings({
        percentCoachSubscription: parsePercent(coachPercent),
        percentClientPayment: parsePercent(clientPercent),
        basis: basis === '' ? null : basis,
        adminId: userId,
      }),
    onSuccess: async () => {
      setSaved(true);
      const before = previous.current;
      offerUndo({
        message: t('تم حفظ إعدادات العمولة'),
        onUndo: before
          ? async () => {
              await saveSettings({ ...before, adminId: userId });
              await queryClient.invalidateQueries({ queryKey: ['settings'] });
              await queryClient.invalidateQueries({ queryKey: ['overview'] });
            }
          : null,
        noUndoReason: t('القيم القديمة مش مقروءة، فمفيش رجوع من الشاشة دي.'),
      });
      await queryClient.invalidateQueries({ queryKey: ['settings'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
    },
  });

  // The money the two examples are worked out on, taken from what the Money
  // screen already reads: this month's client payments, and what has been
  // recorded against coaches.
  const clientMoney = useMemo(() => {
    const row = revenue.data?.rows[0] ?? null;
    if (!row) return null;
    return { cents: row.grossCents, currency: row.currency, month: row.month, payments: row.paymentCount };
  }, [revenue.data]);

  const coachMoney = useMemo(() => {
    const rows = earnings.data?.rows ?? [];
    if (rows.length === 0) return null;
    const byCurrency = new Map<string, { cents: number; payments: number }>();
    for (const row of rows) {
      const entry = byCurrency.get(row.currency) ?? { cents: 0, payments: 0 };
      entry.cents += row.grossCents;
      entry.payments += row.paymentCount;
      byCurrency.set(row.currency, entry);
    }
    const [currency, totals] = [...byCurrency.entries()].sort((a, b) => b[1].cents - a[1].cents)[0];
    return { cents: totals.cents, currency, payments: totals.payments };
  }, [earnings.data]);

  if (settings.isPending) {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow={t('الإعدادات')} title={t('إعدادات المنصة')} />
        <Skeleton className="h-64 w-full rounded-card" />
      </div>
    );
  }

  if (settings.isError) {
    return <EmptyState icon="alert" title={t('تعذّرت قراءة الإعدادات')} body={settings.error.message} />;
  }

  if (settings.data.status === 'denied') {
    return <EmptyState icon="alert" title={t('الإعدادات غير مقروءة')} body={settings.data.message} />;
  }

  if (settings.data.status === 'missing-table' || settings.data.status === 'no-row') {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow={t('الإعدادات')} title={t('إعدادات المنصة')} />
        <Notice
          tone="warn"
          title={settings.data.status === 'missing-table' ? t('جدول الإعدادات غير موجود') : t('صف الإعدادات ناقص')}
        >
          {settings.data.status === 'missing-table'
            ? t('قراءة الإعدادات لم ترجع. النسب محفوظة في الـAPI، فالمشكلة في القراءة لا في جدول ناقص.')
            : t('قراءة الإعدادات رجعت من غير صف العمولة.')}
        </Notice>
      </div>
    );
  }

  const settingsRow = settings.data.settings;
  const coachValue = parsePercent(coachPercent);
  const clientValue = parsePercent(clientPercent);
  const coachInvalid = invalidPercent(coachPercent);
  const clientInvalid = invalidPercent(clientPercent);
  const anyInvalid = coachInvalid || clientInvalid;

  const config: CommissionConfig = {
    percentCoachSubscription: coachValue,
    percentClientPayment: clientValue,
    basis: basis === '' ? null : basis,
  };

  const nothingSet =
    settingsRow.commissionPercentCoachSubscription === null &&
    settingsRow.commissionPercentClientPayment === null &&
    settingsRow.commissionBasis === null;
  const showEditor = !nothingSet || editing;

  function coachExample(): string {
    if (earnings.data?.unavailable) {
      return t('التي مسجّل على المدربين غير مقروء، فلا يوجد مثال نحسبه.');
    }
    if (!coachMoney) {
      return t('لا توجد مدفوعات مدربين مسجّلة بعد، فلا مبلغ نحسب عليه النسبة.');
    }
    const gross = formatCents(coachMoney.cents, coachMoney.currency);
    const count = counted(coachMoney.payments, 'payment');
    if (coachValue === null) {
      return tt`لا يوجد نسبة محددة، فلا يُخصم شيء. من ${gross} المسجّلة على المدربين على ${count}، تحتفظ المنصة بها كلها.`;
    }
    const split = commission(config, 'coach_subscription', coachMoney.cents);
    if (!split.ok) {
      return tt`بنسبة ${coachValue}% كان سيُخصم ${formatCents(Math.round((coachMoney.cents * coachValue) / 100), coachMoney.currency)} من ${gross} المسجّلة على المدربين، لكن ${commissionReason(
        split.reason,
        'coach_subscription',
      )}، فلا يُخصم شيء الآن.`;
    }
    return tt`من ${gross} المسجّلة على المدربين على ${count}، نسبة ${coachValue}% تخصم ${formatCents(
      split.amountCents,
      coachMoney.currency,
    )} وتترك للمدرب ${formatCents(split.netCents, coachMoney.currency)}.`;
  }

  function clientExample(): string {
    if (revenue.data?.unavailable) {
      return t('مدفوعات العملاء لهذا الشهر غير مقروءة، فلا يوجد مثال نحسبه.');
    }
    if (!clientMoney) {
      return t('لا توجد دفعة عميل مسجّلة بعد، فلا مبلغ نحسب عليه النسبة.');
    }
    const gross = formatCents(clientMoney.cents, clientMoney.currency);
    const month = formatMonth(clientMoney.month);
    if (clientValue === null) {
      return tt`لا يوجد نسبة محددة، فلا يُخصم شيء. من ${gross} مدفوعات العملاء في ${month}، تحتفظ المنصة بها كلها.`;
    }
    const split = commission(config, 'client_payment', clientMoney.cents);
    if (!split.ok) {
      return tt`بنسبة ${clientValue}% كان سيُخصم ${formatCents(Math.round((clientMoney.cents * clientValue) / 100), clientMoney.currency)} من ${gross} في ${month}، لكن ${commissionReason(
        split.reason,
        'client_payment',
      )}، فلا يُخصم شيء الآن.`;
    }
    return tt`من ${gross} مدفوعات العملاء في ${month}، نسبة ${clientValue}% تخصم ${formatCents(
      split.amountCents,
      clientMoney.currency,
    )} وتترك ${formatCents(split.netCents, clientMoney.currency)}.`;
  }

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الإعدادات')}
        title={t('إعدادات المنصة')}
        subtitle={t('نسبتان، واحدة لكل نوع من المدفوعات. تقرأهما شاشات المدفوعات من هنا.')}
      />

      {nothingSet && !editing ? (
        <Card className="px-6 py-8">
          <span className="monogram h-12 w-12">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden>
              <path d="M7 4.5a2.6 2.6 0 1 0 0 5.2 2.6 2.6 0 0 0 0-5.2ZM17 14.3a2.6 2.6 0 1 0 0 5.2 2.6 2.6 0 0 0 0-5.2ZM19 5 5 19" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
            </svg>
          </span>
          <p className="display-title mt-4 text-[26px] text-fg">{t('لا يوجد نسبة محددة')}</p>
          <p className="mt-2 max-w-xl text-[13px] leading-relaxed text-fg-secondary">
            {' '}{t('حتى تُحدَّد نسبة، لا تأخذ المنصة شيئًا وكل شاشة مبالغ تعرض الإجمالي فقط: عمودا العمولة والصافي يطبعان السبب بدلًا من رقم. ابدأ بنسبة اشتراك المدرب، لأنها المال الذي تجلبه خطط المدرب.')}{' '}</p>
          <div className="mt-5 flex flex-wrap items-center gap-3">
            <Button onClick={() => setEditing(true)}>{t('حدّد نسبة اشتراك المدرب')}</Button>
            <span className="text-[11px] text-fg-dim">{t('يمكنك تحدد النسبة التانية والأساس في نفس المرة.')}</span>
          </div>
        </Card>
      ) : null}

      {showEditor ? (
        <Card className="pb-5">
          <div className="flex items-center justify-between gap-3 px-5 pt-5">
            <span className="label text-fg-secondary">{t('العمولة')}</span>
            {nothingSet ? (
              <button type="button" onClick={() => setEditing(false)} className="text-[11px] font-semibold text-fg-dim hover:text-fg">
                {' '}{t('إلغاء')}{' '}</button>
            ) : null}
          </div>

          <div className="mt-5 space-y-6 px-5">
            <RateRow
              label={t('نسبة اشتراك المدرب')}
              source={t('تُخصم من المبلغ الذي يدفعه العميل لخطة المدرب.')}
              value={coachPercent}
              onChange={(next) => {
                setCoachPercent(next);
                setSaved(false);
              }}
              invalid={coachInvalid}
              example={coachExample()}
              exampleTone={coachValue === null ? 'dim' : 'default'}
            />

            <RateRow
              label={t('نسبة دفع العميل')}
              source={t('تُخصم من دفع العميل نفسه، لا من خطة المدرب.')}
              value={clientPercent}
              onChange={(next) => {
                setClientPercent(next);
                setSaved(false);
              }}
              invalid={clientInvalid}
              example={clientExample()}
              exampleTone={clientValue === null ? 'dim' : 'default'}
            />

            <div>
              <p className="label text-fg-secondary">{t('بتتطبق على')}</p>
              <p className="mt-1.5 text-[12.5px] leading-relaxed text-fg-dim">
                {' '}{t('من أي النوعين تأخذ المنصة نصيبها. لا يُخصم شيء حتى يُختار هذا.')}{' '}</p>
              <div className="mt-3 grid gap-2 sm:grid-cols-3">
                {BASIS_OPTIONS.map((option) => {
                  const active = basis === option.value;
                  return (
                    <button
                      key={option.value}
                      type="button"
                      aria-pressed={active}
                      onClick={() => {
                        setBasis(active ? '' : option.value);
                        setSaved(false);
                      }}
                      className={cn(
                        'rounded-inner border px-3.5 py-3 text-start transition-colors duration-200',
                        active
                          ? 'border-red/45 bg-red/[0.1]'
                          : 'border-hairline bg-white/[0.02] hover:border-hairline-strong hover:bg-white/[0.04]',
                      )}
                    >
                      <span className={cn('block text-[12.5px] font-semibold', active ? 'text-red' : 'text-fg')}>{option.label}</span>
                      <span className="mt-1 block text-[11px] leading-snug text-fg-dim">{option.line}</span>
                    </button>
                  );
                })}
              </div>
              {basis === '' ? (
                <p className="mt-2 text-[11px] text-fg-dim">{t('لا يوجد اختيار بعد: لا تُطبَّق عمولة على أي مبلغ.')}</p>
              ) : null}
            </div>
          </div>

          <div className="band mt-6 flex flex-wrap items-center gap-3 px-5 py-4">
            <Button loading={save.isPending} disabled={anyInvalid} onClick={() => setConfirming(true)}>
              {' '}{t('حفظ')}{' '}</Button>
            {saved ? <p className="text-xs text-green">{t('تم الحفظ.')}</p> : null}
            {anyInvalid ? <p className="text-xs text-red">{t('النسبة بين 0 و 100.')}</p> : null}
            {save.isError ? <p className="text-xs text-red">{save.error.message}</p> : null}
            <p className="ms-auto text-[11px] text-fg-dim">
              {settingsRow.updatedAt
                ? tt`آخر تغيير ${formatTimestamp(settingsRow.updatedAt)}${settingsRow.updatedBy === userId ? t(' بواسطتك') : settingsRow.updatedBy ? t(' بواسطة أدمن آخر') : ''}.`
                : t('لم تُحفظ نسبة من هنا بعد.')}
            </p>
          </div>
        </Card>
      ) : null}

      {/* Where the money is sent. It lived on the payments screen until the
          payments screen became money only; the numbers themselves did not
          change, only the page they are set on. */}
      <PaymentDestinationsCard />

      <ConfirmDialog
        open={confirming}
        title={t('تحفظ النسب دي؟')}
        body={t('النسبة بتحكم كل حساب عمولة في شاشات المال من اللحظة دي: اللي بيتخصم من اشتراكات المدربين ومدفوعات العملاء.')}
        facts={[
          { label: t('نسبة اشتراك المدرب'), value: coachValue === null ? t('بدون') : `${coachValue}%` },
          { label: t('نسبة دفع العميل'), value: clientValue === null ? t('بدون') : `${clientValue}%` },
          { label: t('بتتطبق على'), value: basis === '' ? t('لا يوجد اختيار') : (BASIS_OPTIONS.find((option) => option.value === basis)?.label ?? '') },
        ]}
        warning={t('الحفظ بيغيّر أرقام كل شاشة مال، ومفيش سجل تغييرات في الواجهة يرجّع النسبة القديمة.')}
        confirmLabel={t('أيوه، احفظ')}
        busy={save.isPending}
        onConfirm={() => {
          setConfirming(false);
          save.mutate();
        }}
        onClose={() => setConfirming(false)}
      />
    </div>
  );
}

/** One rate: what it is taken from, the number with its unit, and what it would take. */
function RateRow({
  label,
  source,
  value,
  onChange,
  invalid,
  example,
  exampleTone,
}: {
  label: string;
  source: string;
  value: string;
  onChange: (value: string) => void;
  invalid: boolean;
  example: string;
  exampleTone: 'default' | 'dim';
}) {
  return (
    <div className="grid gap-4 border-t border-hairline pt-5 first:border-0 first:pt-0 sm:grid-cols-[minmax(0,1fr)_19rem] sm:items-start">
      <div>
        <p className="label text-fg-secondary">{label}</p>
        <p className="mt-1.5 max-w-sm text-[12.5px] leading-relaxed text-fg-dim">{source}</p>
      </div>

      <div>
        <div className="flex items-center gap-1.5">
          <StepButton label={tt`أنقص ${label}`} onClick={() => onChange(step(value, -1))} disabled={value.trim() === ''}>
            −
          </StepButton>
          <div
            className={cn(
              'flex h-11 w-28 items-center gap-1.5 rounded-inner border bg-field px-3 transition-colors',
              invalid ? 'border-red/60' : 'border-hairline-strong focus-within:border-red/50',
            )}
          >
            <input
              value={value}
              onChange={(event) => onChange(event.target.value)}
              inputMode="decimal"
              aria-label={label}
              aria-invalid={invalid}
              placeholder="—"
              className="num no-spin w-full min-w-0 bg-transparent text-end text-[17px] font-semibold text-fg outline-none placeholder:text-fg-dim/70"
            />
            <span className="text-[13px] font-semibold text-fg-dim">%</span>
          </div>
          <StepButton label={tt`زوّد ${label}`} onClick={() => onChange(step(value, 1))}>
            +
          </StepButton>
        </div>
        <p
          className={cn(
            'mt-2 text-[11.5px] leading-relaxed',
            invalid ? 'text-red' : exampleTone === 'dim' ? 'text-fg-dim' : 'text-fg-secondary',
          )}
        >
          {invalid ? t('النسبة بين 0 و 100.') : example}
        </p>
      </div>
    </div>
  );
}

function StepButton({
  children,
  label,
  onClick,
  disabled = false,
}: {
  children: React.ReactNode;
  label: string;
  onClick: () => void;
  disabled?: boolean;
}) {
  return (
    <button
      type="button"
      aria-label={label}
      onClick={onClick}
      disabled={disabled}
      className="grid h-11 w-9 shrink-0 place-items-center rounded-inner border border-hairline bg-white/[0.02] text-[15px] font-semibold text-fg-secondary transition-colors hover:border-hairline-strong hover:text-fg disabled:opacity-40"
    >
      {children}
    </button>
  );
}
