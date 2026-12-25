import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import PlansPage from './PlansPage';
import {
  DURATION_MONTHS,
  createPlatformPlan,
  durationLabel,
  listPlatformPlans,
  readTrialDays,
  saveTrialDays,
  updatePlatformPlan,
  type PlatformPlan,
} from '../../data/platformPlans';
import { formatCents } from '../../domain/money';
import { Badge } from '../../ui/Badge';
import { Button } from '../../ui/Button';
import { Card } from '../../ui/Card';
import { EmptyState } from '../../ui/EmptyState';
import { Field, Input, Select } from '../../ui/Field';
import { Notice } from '../../ui/Notice';
import { ScreenHeader } from '../../ui/ScreenHeader';
import { Skeleton } from '../../ui/Skeleton';
import { t } from '../../lib/copy';

type Audience = 'client' | 'platform_coach';

const toCents = (value: string): number => {
  const parsed = Number(value.replace(/[^\d.]/g, ''));
  return Number.isFinite(parsed) ? Math.round(parsed * 100) : 0;
};

/**
 * Plans and memberships, and nothing about money.
 *
 * Three things live here: what a coach pays the platform, what a client with no
 * coach pays for his own plan, and the trial a client gets before he buys one.
 * Recording a payment is the payments page's job; reviewing a coach's own tiers
 * stays with the review queue at the bottom.
 */
export default function PlansMembershipsPage() {
  const queryClient = useQueryClient();
  const coachPlans = useQuery({ queryKey: ['platform-plans', 'platform_coach'], queryFn: () => listPlatformPlans('platform_coach') });
  const clientPlans = useQuery({ queryKey: ['platform-plans', 'client'], queryFn: () => listPlatformPlans('client') });
  const trial = useQuery({ queryKey: ['trial-days'], queryFn: readTrialDays });
  const [trialDraft, setTrialDraft] = useState<string>('');
  const [editing, setEditing] = useState<{ audience: Audience; plan: PlatformPlan | null } | null>(null);

  const saveTrial = useMutation({
    mutationFn: () => saveTrialDays(Number(trialDraft || trial.data || 14)),
    onSuccess: () => {
      setTrialDraft('');
      void queryClient.invalidateQueries({ queryKey: ['trial-days'] });
    },
  });

  return (
    <div className="space-y-6">
      <ScreenHeader
        eyebrow={t('الخطط والعضويات')}
        title={t('الخطط والعضويات')}
        subtitle={t('كل الخطط اللي المنصة بتبيعها، ومدة التجربة. الفلوس مكانها صفحة المدفوعات.')}
      />

      <Card className="p-5">
        <h2 className="section-heading">{t('مدة التجربة المجانية')}</h2>
        <p className="mt-1.5 text-[12.5px] text-fg-secondary">
          {t('العميل اللي من غير مدرب بيبدأ تجربة مرة واحدة بس. الرقم ده بيحدد طولها، والتجربة الشغالة دلوقتي مش بتتغير.')}
        </p>
        <div className="mt-4 flex items-end gap-3">
          <div className="w-40">
            <Field label={t('عدد الأيام')} htmlFor="trial-days">
              <Input
                id="trial-days"
                inputMode="numeric"
                dir="ltr"
                placeholder={String(trial.data ?? 14)}
                value={trialDraft}
                onChange={(event) => setTrialDraft(event.target.value)}
              />
            </Field>
          </div>
          <Button onClick={() => saveTrial.mutate()} loading={saveTrial.isPending} disabled={trialDraft.trim() === ''}>
            {t('حفظ')}
          </Button>
          <p className="pb-2.5 text-[11.5px] text-fg-dim">
            {trial.data === undefined ? '' : `${t('المحفوظ دلوقتي')} ${trial.data} ${t('يوم')}`}
          </p>
        </div>
        {saveTrial.isError ? (
          <div className="mt-3">
            <Notice tone="warn" title={t('الرقم لم يُحفظ')}> {(saveTrial.error as Error).message} </Notice>
          </div>
        ) : null}
      </Card>

      <PlanSection
        audience="platform_coach"
        title={t('خطط المنصة للمدربين')}
        hint={t('اللي المدرب بيدفعه عشان يبقى مقبول ويشتغل على المنصة. للمنصة بالكامل.')}
        query={coachPlans}
        onEdit={(plan) => setEditing({ audience: 'platform_coach', plan })}
        onCreate={() => setEditing({ audience: 'platform_coach', plan: null })}
      />

      <PlanSection
        audience="client"
        title={t('خطط العملاء')}
        hint={t('المدة والسعر اللي الأدمن بيحددهم، ودي اللي بتظهر في صفحة الاشتراكات للعميل اللي من غير مدرب.')}
        query={clientPlans}
        onEdit={(plan) => setEditing({ audience: 'client', plan })}
        onCreate={() => setEditing({ audience: 'client', plan: null })}
      />

      {editing ? (
        <PlanEditor
          audience={editing.audience}
          plan={editing.plan}
          onClose={() => setEditing(null)}
        />
      ) : null}

      <div>
        <h2 className="section-heading">{t('مراجعة باقات المدربين')}</h2>
        <p className="mb-3 mt-1.5 text-[12.5px] text-fg-secondary">
          {t('الباقات اللي المدرب بيسعرها لعملائه. مش جزء من خطط المنصة، وبتتراجع هنا.')}
        </p>
        <PlansPage embedded />
      </div>
    </div>
  );
}

function PlanSection({
  audience,
  title,
  hint,
  query,
  onEdit,
  onCreate,
}: {
  audience: Audience;
  title: string;
  hint: string;
  query: { data?: PlatformPlan[]; isPending: boolean; isError: boolean; error: unknown };
  onEdit: (plan: PlatformPlan) => void;
  onCreate: () => void;
}) {
  return (
    <Card className="p-5">
      <div className="flex items-start justify-between gap-4">
        <div>
          <h2 className="section-heading">{title}</h2>
          <p className="mt-1.5 text-[12.5px] text-fg-secondary">{hint}</p>
        </div>
        <Button variant="secondary" size="sm" onClick={onCreate}>
          {audience === 'client' ? t('إضافة خطة عميل') : t('إضافة خطة مدرب')}
        </Button>
      </div>

      {query.isPending ? (
        <Skeleton className="mt-4 h-24 w-full rounded-[16px]" />
      ) : query.isError ? (
        <div className="mt-4">
          <EmptyState title={t('تعذّرت قراءة الخطط')} body={(query.error as Error)?.message ?? ''} />
        </div>
      ) : (query.data ?? []).length === 0 ? (
        <p className="mt-4 text-[12.5px] text-fg-dim">{t('مفيش خطط لسه — اضغط إضافة خطة عشان تضيف أول واحدة.')}</p>
      ) : (
        <div className="table-frame mt-4">
          <table className="data-table">
            <thead>
              <tr>
                <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الاسم')}</th>
                <th className="px-4 py-3 font-semibold text-fg-secondary">{t('المدة')}</th>
                <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('السعر')}</th>
                <th className="px-4 py-3 font-semibold text-fg-secondary">{t('الحالة')}</th>
                <th className="num px-4 py-3 text-end font-semibold text-fg-secondary">{t('مشتركين')}</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {(query.data ?? []).map((plan) => (
                <tr key={plan.id} className="border-b border-hairline last:border-b-0">
                  <td className="px-4 py-3 text-fg">{plan.nameAr || plan.name}</td>
                  <td className="px-4 py-3 text-fg-secondary">{durationLabel(plan.intervalMonths)}</td>
                  <td className="num px-4 py-3 text-end text-fg">{formatCents(plan.priceCents, 'EGP')}</td>
                  <td className="px-4 py-3">
                    <Badge tone={plan.isActive ? 'green' : 'neutral'}>{plan.isActive ? t('معروضة') : t('مخفية')}</Badge>
                  </td>
                  <td className="num px-4 py-3 text-end text-fg-secondary">{plan.subscribers}</td>
                  <td className="num px-4 py-3 text-end">
                    <Button variant="ghost" size="sm" onClick={() => onEdit(plan)}>
                      {t('تعديل')}
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </Card>
  );
}

function PlanEditor({ audience, plan, onClose }: { audience: Audience; plan: PlatformPlan | null; onClose: () => void }) {
  const queryClient = useQueryClient();
  const [name, setName] = useState(plan?.nameAr ?? plan?.name ?? '');
  const [months, setMonths] = useState(plan?.intervalMonths ?? 1);
  const [price, setPrice] = useState(plan ? (plan.priceCents / 100).toFixed(2) : '');
  const [features, setFeatures] = useState((plan?.featuresAr ?? []).join('، '));
  const [active, setActive] = useState(plan?.isActive ?? true);

  const save = useMutation({
    mutationFn: async () => {
      const input = {
        audience,
        name,
        nameAr: name,
        priceCents: toCents(price),
        intervalMonths: months,
        features: [],
        featuresAr: features
          .split('،')
          .map((line) => line.trim())
          .filter((line) => line !== ''),
        isActive: active,
      };
      if (plan) await updatePlatformPlan(plan.id, input);
      else await createPlatformPlan(input);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['platform-plans', audience] });
      onClose();
    },
  });

  return (
    <Card className="p-5">
      <h2 className="section-heading">{plan ? t('تعديل خطة') : t('خطة جديدة')}</h2>
      <div className="mt-4 grid gap-3 sm:grid-cols-2">
        <Field label={t('الاسم')} htmlFor="plan-name">
          <Input id="plan-name" value={name} onChange={(event) => setName(event.target.value)} />
        </Field>
        <Field label={t('المدة')} htmlFor="plan-months">
          <Select id="plan-months" value={months} onChange={(event) => setMonths(Number(event.target.value))}>
            {DURATION_MONTHS.map((value) => (
              <option key={value} value={value}>
                {durationLabel(value)}
              </option>
            ))}
          </Select>
        </Field>
        <Field label={t('السعر (جنيه)')} htmlFor="plan-price">
          <Input id="plan-price" inputMode="decimal" dir="ltr" value={price} onChange={(event) => setPrice(event.target.value)} />
        </Field>
        <Field label={t('الحالة')} htmlFor="plan-active">
          <Select id="plan-active" value={active ? '1' : '0'} onChange={(event) => setActive(event.target.value === '1')}>
            <option value="1">{t('معروضة')}</option>
            <option value="0">{t('مخفية')}</option>
          </Select>
        </Field>
      </div>
      <div className="mt-3">
        <Field label={t('اللي داخل الخطة')} hint={t('كل بند في سطر، مفصولين بفاصلة عربية')} htmlFor="plan-features">
          <Input id="plan-features" value={features} onChange={(event) => setFeatures(event.target.value)} />
        </Field>
      </div>

      {save.isError ? (
        <div className="mt-3">
          <Notice tone="warn" title={t('الخطة لم تُحفظ')}> {(save.error as Error).message} </Notice>
        </div>
      ) : null}

      <div className="mt-4 flex justify-end gap-2">
        <Button variant="secondary" onClick={onClose}>
          {t('إلغاء')}
        </Button>
        <Button onClick={() => save.mutate()} loading={save.isPending} disabled={name.trim() === '' || toCents(price) <= 0}>
          {t('حفظ الخطة')}
        </Button>
      </div>
    </Card>
  );
}
