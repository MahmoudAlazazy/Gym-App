import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { audienceSize, listRecipients, listSent, refusedReason, sendAnnouncement, SENT_PAGE_SIZE } from '../../data/announcements';
import {
  audienceLabel,
  MESSAGE_LIMIT,
  readLabel,
  type Audience,
  type Recipient,
  type RecipientRole,
} from '../../domain/announcement';
import { formatTimestamp } from '../../lib/format';
import { useDebounced } from '../../lib/useDebounced';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { Icon } from '../../ui/Icon';
import { Notice } from '../../ui/Notice';
import { Pagination } from '../../ui/Pagination';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { SearchInput } from '../../ui/SearchInput';
import { Skeleton } from '../../ui/Skeleton';
import { Textarea } from '../../ui/Field';
import { cn } from '../../lib/cn';
import { t, tt } from '../../lib/copy';

type Mode = RecipientRole | 'everyone';
type Step = 'edit' | 'confirm' | 'sent';

const MODES: { value: Mode; title: string; line: string }[] = [
  { value: 'coach', get title() { return t('مدرب'); }, get line() { return t('مدرب واحد، بالاسم.'); } },
  { value: 'client', get title() { return t('عميل'); }, get line() { return t('عميل واحد، بالاسم.'); } },
  { value: 'everyone', get title() { return t('الكل'); }, get line() { return t('كل حسابات المدربين والعملاء.'); } },
];

function initialsOf(name: string): string {
  const parts = name.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return '?';
  const first = parts[0][0] ?? '';
  const last = parts.length > 1 ? parts[parts.length - 1][0] ?? '' : '';
  return (first + last).toUpperCase();
}

/** The line under a name in the picker: the email is what tells two people apart. */
function recipientLine(recipient: Recipient): string {
  const role = recipient.role === 'coach' ? t('المدرب') : t('العميل');
  return recipient.email ? `${role} · ${recipient.email}` : `${role} · ${t('لا يوجد بريد على الحساب')}`;
}

/** "1 coach", "2 coaches": a count under a choice, in the language on screen. */
function countLabel(count: number, one: string, many: string): string {
  return `${count.toLocaleString('en-GB')} ${count === 1 ? one : many}`;
}

export default function NotificationsPage() {
  const [body, setBody] = useState('');
  const [mode, setMode] = useState<Mode | null>(null);
  const [search, setSearch] = useState('');
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [step, setStep] = useState<Step>('edit');
  const [page, setPage] = useState(0);
  const [sentSummary, setSentSummary] = useState<{ count: number; names: string[]; at: string } | null>(null);
  const queryClient = useQueryClient();

  const debouncedSearch = useDebounced(search, 250);

  // One page of the search, from the server: the picker no longer walks every
  // account twenty requests deep before it can show a name.
  const recipients = useQuery({
    queryKey: ['recipients', mode, debouncedSearch],
    queryFn: () => listRecipients({ role: mode === 'client' ? 'client' : 'coach', search: debouncedSearch }),
    enabled: mode === 'coach' || mode === 'client',
  });

  // The counts on the three choices, from two one-row reads rather than a list
  // of everyone the console had to hold in memory in order to count it.
  const size = useQuery({ queryKey: ['audience-size'], queryFn: audienceSize });

  const sent = useQuery({
    queryKey: ['sent', page],
    queryFn: () => listSent(page),
    placeholderData: keepPreviousData,
  });

  const coaches = size.data?.coaches ?? 0;
  const clients = size.data?.clients ?? 0;
  const everyone = coaches + clients;

  const pool = recipients.data?.rows ?? [];
  const poolTotal = recipients.data?.total ?? 0;
  const selected = pool.find((row) => row.id === selectedId) ?? null;

  const audience: Audience | null =
    mode === 'everyone' ? { kind: 'everyone' } : selected ? { kind: 'one', recipient: selected } : null;

  const trimmed = body.trim();
  const canSend = trimmed.length > 0 && trimmed.length <= MESSAGE_LIMIT && audience !== null;

  const send = useMutation({
    mutationFn: () => {
      if (!audience) throw new Error('No audience was chosen.');
      return sendAnnouncement(trimmed, audience);
    },
    onSuccess: async (count) => {
      setSentSummary({
        count,
        names: audience?.kind === 'one' ? [audience.recipient.name] : [],
        at: new Date().toISOString(),
      });
      setStep('sent');
      setPage(0);
      await queryClient.invalidateQueries({ queryKey: ['sent'] });
    },
  });

  function chooseMode(next: Mode) {
    setMode(next);
    setSelectedId(null);
    setSearch('');
    setStep('edit');
    send.reset();
  }

  function startOver() {
    setBody('');
    setMode(null);
    setSelectedId(null);
    setSearch('');
    setStep('edit');
    setSentSummary(null);
    send.reset();
  }

  const sentRows = sent.data?.rows ?? [];
  const sentTotal = sent.data?.total ?? 0;

  const reason =
    trimmed.length === 0
      ? t('اكتب الرسالة الأول.')
      : trimmed.length > MESSAGE_LIMIT
        ? t('الرسالة عدّت الحد.')
        : audience === null
          ? t('اختر من سيستلمها.')
          : null;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الرسالة')}
        title={t('الإشعارات')}
        subtitle={t('رسالة واحدة تُكتب هنا، وتظهر في قائمة الشخص وجرسه في التطبيق. لا تتحرك أي مبالغ.')}
      />

      <Card>
        <CardHeader
          label={t('الرسالة')}
          action={
            <span className={cn('num text-[11px]', trimmed.length > MESSAGE_LIMIT ? 'text-red' : 'text-fg-dim')}>
              {body.length.toLocaleString('en-GB')} / {MESSAGE_LIMIT.toLocaleString('en-GB')}
            </span>
          }
        />

        <div className="space-y-6 px-5 py-5">
          <div>
            <Textarea
              value={body}
              onChange={(event) => {
                setBody(event.target.value);
                if (step !== 'edit') setStep('edit');
              }}
              rows={6}
              maxLength={MESSAGE_LIMIT}
              aria-label={t('الرسالة')}
              placeholder={t('اكتب الرسالة كما هتقولها. بتوصل في التطبيق كما كتبتها بالضبط، بأي لغة.')}
              className="min-h-36 text-[14px]"
              disabled={step === 'sent'}
            />
            <p className="mt-2 text-[11px] leading-relaxed text-fg-dim">
              {' '}{t('لا يحتاج عنوانًا: التطبيق يعرض الرسالة نفسها. هذه رسالة، لا دفعة.')}{' '}</p>
          </div>

          <div>
            <p className="label">{t('من سيستلمها')}</p>
            <div className="mt-2.5 grid gap-2 sm:grid-cols-3">
              {MODES.map((option) => {
                const active = mode === option.value;
                const count =
                  option.value === 'coach'
                    ? countLabel(coaches, t('مدرب'), t('مدربين'))
                    : option.value === 'client'
                      ? countLabel(clients, t('عميل'), t('عملاء'))
                      : countLabel(everyone, t('حساب'), t('حسابات'));
                return (
                  <button
                    key={option.value}
                    type="button"
                    onClick={() => chooseMode(option.value)}
                    aria-pressed={active}
                    disabled={step === 'sent'}
                    className={cn(
                      'rounded-inner border px-3.5 py-3 text-start transition-colors disabled:opacity-60',
                      active
                        ? 'border-red/60 bg-red/[0.07]'
                        : 'border-hairline bg-surface-alt hover:border-hairline-strong',
                    )}
                  >
                    <span className="flex items-center justify-between gap-2">
                      <span className={cn('text-[13px] font-semibold', active ? 'text-red' : 'text-fg')}>
                        {option.title}
                      </span>
                      <span className="num text-[10.5px] text-fg-dim">{count}</span>
                    </span>
                    <span className="mt-1 block text-[11.5px] leading-relaxed text-fg-dim">{option.line}</span>
                  </button>
                );
              })}
            </div>
          </div>

          {(mode === 'coach' || mode === 'client') && step !== 'sent' ? (
            <div className="space-y-2.5">
              <SearchInput
                value={search}
                onChange={setSearch}
                label={`Search ${mode === 'coach' ? 'coaches' : 'clients'}`}
                placeholder={mode === 'coach' ? t('ابحث باسم المدرب أو بريده') : t('ابحث باسم العميل أو بريده')}
              />
              {recipients.isPending ? (
                <div className="space-y-1.5">
                  {Array.from({ length: 3 }, (_, index) => (
                    <Skeleton key={index} className="h-14 w-full rounded-inner" />
                  ))}
                </div>
              ) : recipients.error ? (
                <Notice tone="error" title={t('تعذّرت قراءة الحسابات')}>
                  {String(recipients.error)}
                </Notice>
              ) : pool.length === 0 ? (
                <p className="rounded-inner border border-hairline px-4 py-6 text-center text-[12.5px] text-fg-dim">
                  {debouncedSearch.trim() === ''
                    ? mode === 'coach'
                      ? t('لا يوجد حساب مدرب بعد، فلا أحد يُرسل إليه.')
                      : t('لا يوجد حساب عميل بعد، فلا أحد يُرسل إليه.')
                    : tt`لا يوجد ${mode === 'coach' ? t('مدرب') : t('عميل')} يطابق «${debouncedSearch.trim()}».`}
                </p>
              ) : (
                <div className="max-h-72 overflow-y-auto rounded-inner border border-hairline">
                  {pool.map((recipient, index) => {
                    const active = recipient.id === selectedId;
                    return (
                      <button
                        key={recipient.id}
                        type="button"
                        onClick={() => {
                          setSelectedId(recipient.id);
                          setStep('edit');
                        }}
                        aria-pressed={active}
                        className={cn(
                          'flex w-full items-center gap-3 px-3.5 py-2.5 text-start transition-colors',
                          index > 0 ? 'border-t border-hairline' : '',
                          active ? 'row-selected' : 'hover:bg-white/[0.03]',
                        )}
                      >
                        <span aria-hidden className="monogram h-9 w-9 text-[12px]">
                          {initialsOf(recipient.name)}
                        </span>
                        <span className="min-w-0 flex-1">
                          <span className="flex flex-wrap items-center gap-2">
                            <span className={cn('truncate text-[13px] font-semibold', active ? 'text-fg' : 'text-fg-secondary')}>
                              {recipient.name}
                            </span>
                            {recipient.suspended ? <Badge tone="red">{t('موقوف')}</Badge> : null}
                          </span>
                          <span className="mt-0.5 block truncate text-[11px] text-fg-dim">{recipientLine(recipient)}</span>
                        </span>
                        {active ? (
                          <span className="text-red">
                            <Icon name="check" size={15} />
                          </span>
                        ) : null}
                      </button>
                    );
                  })}
                </div>
              )}
              {poolTotal > pool.length ? (
                <p className="text-[11px] leading-relaxed text-fg-dim">
                  {tt`تظهر أول ${pool.length.toLocaleString('en-GB')} من ${poolTotal.toLocaleString('en-GB')}. اكتب حرفًا من الاسم أو البريد لتضيّق البحث.`}
                </p>
              ) : null}
            </div>
          ) : null}

          {audience ? (
            <div className="band rounded-inner px-4 py-3.5">
              <p className="label text-fg-secondary">
                {' '}{t('على وشك إرسال إشعار إلى')}{' '}{audience.kind === 'everyone' ? (
                  <span className="num ms-2 text-fg-dim">{countLabel(everyone, t('حساب'), t('حسابات'))}</span>
                ) : null}
              </p>

              {audience.kind === 'one' ? (
                <div className="mt-2.5 flex items-center gap-3">
                  <span aria-hidden className="monogram h-9 w-9 text-[12px]">
                    {initialsOf(audience.recipient.name)}
                  </span>
                  <div className="min-w-0">
                    <p className="truncate text-[13px] font-semibold text-fg">{audience.recipient.name}</p>
                    <p className="mt-0.5 truncate text-[11px] text-fg-dim">{recipientLine(audience.recipient)}</p>
                  </div>
                  {audience.recipient.suspended ? <Badge tone="red">{t('موقوف')}</Badge> : null}
                </div>
              ) : everyone === 0 ? (
                <p className="mt-2 text-[12.5px] text-fg-dim">
                  {' '}{t('لا يوجد حساب مدرب أو عميل بعد، فلا أحد يُرسل إليه إشعار.')}{' '}</p>
              ) : (
                <p className="mt-2 text-[12.5px] leading-relaxed text-fg-secondary">
                  {tt`كل حساب للمدربين والعملاء: ${countLabel(everyone, t('حساب'), t('حسابات'))} (${countLabel(coaches, t('مدرب'), t('مدربين'))} و${countLabel(clients, t('عميل'), t('عملاء'))}). الإرسال يتم على الخادم لكل حساب نشط، دون سقف.`}
                </p>
              )}
            </div>
          ) : null}

          {step === 'sent' && sentSummary ? (
            <div className="rounded-inner border border-green/30 bg-green/[0.06] px-4 py-3.5">
              <p className="flex items-center gap-2 text-[13px] font-semibold text-green">
                <Icon name="check" size={15} />
                {' '}{t('أُرسلت إلى')}{' '}
                {sentSummary.count === 1 ? sentSummary.names[0] : countLabel(sentSummary.count, t('حساب'), t('حسابات'))} {' '}
                {t('في')}{' '}{formatTimestamp(sentSummary.at)}
              </p>
              <p className="mt-1 text-[12px] leading-relaxed text-fg-secondary">
                {' '}{t('وهي في قائمة كل واحد منهم في التطبيق الآن، والصف أدناه يسجّلها. لم يُخصم من أحد شيء.')}{' '}</p>
              <div className="mt-3 flex flex-wrap gap-2">
                <Button size="sm" variant="secondary" onClick={startOver}>
                  {' '}{t('اكتب رسالة أخرى')}{' '}</Button>
              </div>
            </div>
          ) : step === 'confirm' && audience ? (
            <div className="rounded-inner border border-red/40 bg-red/[0.05] px-4 py-3.5">
              <p className="label text-red">{t('راجع قبل ما تتبعت')}</p>
              <p className="mt-2 text-[13px] text-fg">
                {audience.kind === 'one'
                  ? tt`تذهب إلى ${audience.recipient.name} وحده، في قائمته في التطبيق.`
                  : tt`تذهب إلى كل حسابات المدربين والعملاء مرة واحدة: ${countLabel(everyone, t('حساب'), t('حسابات'))}.`}
              </p>
              <p className="quote mt-2.5 whitespace-pre-wrap text-[13px] leading-relaxed text-fg-secondary">{trimmed}</p>
              {send.error ? (
                <div className="mt-2.5">
                  <p className="text-[12.5px] leading-relaxed text-red">{t('لم تُرسل:')}{' '}{String(send.error)}</p>
                  {refusedReason(String(send.error)) ? (
                    <p className="mt-1 text-[11.5px] leading-relaxed text-fg-dim">{refusedReason(String(send.error))}</p>
                  ) : null}
                </div>
              ) : null}
              <div className="mt-3.5 flex flex-wrap items-center gap-2">
                <Button size="sm" loading={send.isPending} onClick={() => send.mutate()}>
                  {audience.kind === 'one'
                    ? tt`أرسل إلى ${audience.recipient.name}`
                    : tt`أرسل إلى ${countLabel(everyone, t('حساب'), t('حسابات'))}`}
                </Button>
                <Button size="sm" variant="secondary" onClick={() => setStep('edit')} disabled={send.isPending}>
                  {' '}{t('رجوع')}{' '}</Button>
                <span className="text-[11px] text-fg-dim">{t('لا رجوع: الرسالة المرسلة تبقى في القائمة.')}</span>
              </div>
            </div>
          ) : (
            <div className="flex flex-wrap items-center gap-3">
              <Button onClick={() => setStep('confirm')} disabled={!canSend}>
                {' '}{t('راجع وأرسل')}{' '}</Button>
              <span className="text-[11.5px] text-fg-dim">{reason ?? t('سترى بالضبط من سيستلمها قبل ما تتبعت.')}</span>
            </div>
          )}
        </div>
      </Card>

      <Card>
        <CardHeader
          label={t('اتبعتت')}
          action={sentTotal > 0 ? <span className="num text-[11px] text-fg-dim">{sentTotal} {' '}{t('مُرسلة')}</span> : undefined}
        />

        <p className="px-5 pt-2 text-[11.5px] leading-relaxed text-fg-dim">
          {' '}{t('القرارات التي تتخذها في الطلبات والإيصالات تصل إلى قوائم الناس أيضًا. وهي مسجّلة في تلك الشاشات، لا هنا.')}{' '}</p>

        <div className="px-5 pb-5 pt-3">
          {sent.isPending ? (
            <div className="space-y-1.5">
              {Array.from({ length: 3 }, (_, index) => (
                <Skeleton key={index} className="h-14 w-full rounded-inner" />
              ))}
            </div>
          ) : sent.error ? (
            <Notice tone="error" title={t('تعذّرت قراءة قايمة المرسل')}>
              {String(sent.error)}
            </Notice>
          ) : sentRows.length === 0 ? (
            <div className="rounded-inner border border-hairline px-4 py-9 text-center">
              <p className="text-[13px] font-semibold text-fg-secondary">{t('لا توجد رسالة أُرسلت بعد')}</p>
              <p className="mx-auto mt-1.5 max-w-sm text-[11.5px] leading-relaxed text-fg-dim">
                {' '}{t('أول رسالة ترسلها تظهر هنا بوقتها، ولمن ذهبت، وهل فتحها صاحبها.')}{' '}</p>
            </div>
          ) : (
            <div className="table-frame">
              <table className="data-table">
                <thead>
                  <tr>
                    <th className="w-44">{t('التاريخ')}</th>
                    <th className="w-56">{t('لمين')}</th>
                    <th>{t('الرسالة')}</th>
                    <th className="w-40">{t('فُتحت')}</th>
                  </tr>
                </thead>
                <tbody>
                  {sentRows.map((row) => (
                    <tr key={row.batchId}>
                      <td className="num whitespace-nowrap text-fg-secondary">{formatTimestamp(row.sentAt)}</td>
                      <td className="text-fg-secondary">{audienceLabel(row)}</td>
                      <td>
                        <p className="line-clamp-2 max-w-xl text-fg-secondary">{row.body}</p>
                      </td>
                      <td className="whitespace-nowrap">
                        <span className={row.readCount !== null && row.readCount > 0 ? 'text-fg-secondary' : 'text-fg-dim'}>
                          {readLabel(row)}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}

          {sentTotal > SENT_PAGE_SIZE ? (
            <div className="pt-3">
              <Pagination page={page} pageSize={SENT_PAGE_SIZE} total={sentTotal} onPage={setPage} kind="message" />
            </div>
          ) : null}
        </div>
      </Card>
    </div>
  );
}
