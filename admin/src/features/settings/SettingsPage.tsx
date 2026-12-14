import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useIdentity } from '../../app/identity';
import { readSettings, saveSettings } from '../../data/settings';
import type { CommissionBasis } from '../../lib/database.types';
import { BASIS_LABELS } from '../../domain/commission';
import { formatTimestamp } from '../../lib/format';
import { Button } from '../../ui/Button';
import { Card, CardHeader } from '../../ui/Card';
import { Field, Input, Select } from '../../ui/Field';
import { EmptyState } from '../../ui/EmptyState';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';

function parsePercent(value: string): number | null {
  const trimmed = value.trim();
  if (trimmed === '') return null;
  return Number(trimmed);
}

function invalidPercent(value: string): boolean {
  const parsed = parsePercent(value);
  return parsed !== null && (!Number.isFinite(parsed) || parsed < 0 || parsed > 100);
}

export default function SettingsPage() {
  const { userId } = useIdentity();
  const queryClient = useQueryClient();
  const settings = useQuery({ queryKey: ['settings'], queryFn: readSettings });

  const [coachPercent, setCoachPercent] = useState('');
  const [clientPercent, setClientPercent] = useState('');
  const [basis, setBasis] = useState<'' | CommissionBasis>('');
  const [saved, setSaved] = useState(false);

  useEffect(() => {
    if (settings.data?.status !== 'ok') return;
    const current = settings.data.settings;
    setCoachPercent(
      current.commissionPercentCoachSubscription === null ? '' : String(current.commissionPercentCoachSubscription),
    );
    setClientPercent(
      current.commissionPercentClientPayment === null ? '' : String(current.commissionPercentClientPayment),
    );
    setBasis(current.commissionBasis ?? '');
  }, [settings.data]);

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
      await queryClient.invalidateQueries({ queryKey: ['settings'] });
      await queryClient.invalidateQueries({ queryKey: ['overview'] });
    },
  });

  if (settings.isPending) {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow="Settings" title="Settings" />
        <Skeleton className="h-64 w-full rounded-[20px]" />
      </div>
    );
  }

  if (settings.isError) {
    return <EmptyState title="Could not read the settings" body={settings.error.message} />;
  }

  if (settings.data.status === 'denied') {
    return <EmptyState title="The settings are not readable" body={settings.data.message} />;
  }

  if (settings.data.status === 'missing-table' || settings.data.status === 'no-row') {
    return (
      <div className="space-y-6">
        <ScreenHeader eyebrow="Settings" title="Settings" />
        <Notice
          tone="warn"
          title={settings.data.status === 'missing-table' ? 'The settings table is not there' : 'The settings row is missing'}
        >
          {settings.data.status === 'missing-table'
            ? 'Run supabase/19-admin-console.sql in the Supabase SQL editor. It creates platform_settings with one row and its admin policies, and changes nothing else.'
            : 'The platform_settings table exists but its single row is gone. Re-run supabase/19-admin-console.sql: it re-inserts the row and touches nothing else.'}
        </Notice>
      </div>
    );
  }

  const current = settings.data.settings;
  const coachInvalid = invalidPercent(coachPercent);
  const clientInvalid = invalidPercent(clientPercent);
  const anyInvalid = coachInvalid || clientInvalid;

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow="Settings"
        title="Platform settings"
        subtitle="Two rates, one per kind of money. The money screens read them from here, and the arithmetic lives in one function."
      />

      <Card className="pb-5">
        <CardHeader label="Commission" />
        <div className="grid gap-4 px-5 pt-4 sm:grid-cols-2">
          <Field
            label="Coach subscription rate"
            htmlFor="commission-coach"
            hint="Taken from what the client pays for a coach's plan."
          >
            <Input
              id="commission-coach"
              type="number"
              min={0}
              max={100}
              step={0.5}
              value={coachPercent}
              onChange={(event) => {
                setCoachPercent(event.target.value);
                setSaved(false);
              }}
              placeholder="Not set"
              aria-invalid={coachInvalid}
            />
          </Field>
          <Field label="Client payment rate" htmlFor="commission-client" hint="Taken from a client's own payment.">
            <Input
              id="commission-client"
              type="number"
              min={0}
              max={100}
              step={0.5}
              value={clientPercent}
              onChange={(event) => {
                setClientPercent(event.target.value);
                setSaved(false);
              }}
              placeholder="Not set"
              aria-invalid={clientInvalid}
            />
          </Field>
          <div className="sm:col-span-2">
            <Field label="Applies to" htmlFor="commission-basis" hint="Which of the two the platform takes a cut from.">
              <Select
                id="commission-basis"
                value={basis}
                onChange={(event) => {
                  setBasis(event.target.value as '' | CommissionBasis);
                  setSaved(false);
                }}
              >
                <option value="">Not set</option>
                {(Object.keys(BASIS_LABELS) as CommissionBasis[]).map((key) => (
                  <option key={key} value={key}>
                    {BASIS_LABELS[key]}
                  </option>
                ))}
              </Select>
            </Field>
          </div>
        </div>

        <div className="mt-5 flex flex-wrap items-center gap-3 px-5">
          <Button loading={save.isPending} disabled={anyInvalid} onClick={() => save.mutate()}>
            Save
          </Button>
          {saved ? <p className="text-xs text-green">Saved.</p> : null}
          {anyInvalid ? <p className="text-xs text-red">A percentage is between 0 and 100.</p> : null}
          {save.isError ? <p className="text-xs text-red">{save.error.message}</p> : null}
        </div>

        <p className="mt-4 px-5 text-[11px] text-fg-dim">
          Last change {formatTimestamp(current.updatedAt)}
          {current.updatedBy === userId ? ' by you' : current.updatedBy ? ' by another admin' : ''}.
        </p>
      </Card>

      <Notice title="How the rates are used">
        Each rate is read from this row, and the arithmetic lives in one function (
        <code className="rounded bg-white/5 px-1.5 py-0.5">domain/commission.ts</code>) that takes the kind of money. An empty rate, or a
        basis that does not cover the money on screen, prints the reason and no number. Nothing is charged or transferred from this
        console: it only reports.
      </Notice>
    </div>
  );
}
