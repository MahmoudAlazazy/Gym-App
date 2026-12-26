import { formatCents } from '../../domain/money';
import { durationLabel } from '../../data/platformPlans';
import { t } from '../../lib/copy';

/**
 * One plan, drawn the way the client app draws a membership.
 *
 * The app's own card is the reference: the name, the price and the period it
 * covers on one side, the lines that say what is included on the other, and a
 * badge on the corner when the plan is the one chosen. Same radius, same
 * hairline, same order, so the console and the app read as one product.
 */
export function PlanCard({
  name,
  priceCents,
  intervalMonths,
  features,
  active,
  subscribers,
  onEdit,
  preview = false,
}: {
  name: string;
  priceCents: number;
  intervalMonths: number;
  features: string[];
  active: boolean;
  subscribers: number;
  onEdit?: () => void;
  /** A card shown only to show the shape: no actions, and it says so. */
  preview?: boolean;
}) {
  return (
    <div
      className={
        'relative rounded-[16px] border p-4 ' +
        (preview ? 'border-dashed border-hairline-strong bg-surface-alt/60' : 'border-hairline-strong bg-surface-card')
      }
    >
      {preview ? (
        <span className="absolute -top-2 start-3 rounded-full bg-surface-alt px-2.5 py-1 text-[10px] font-semibold text-fg-dim ring-1 ring-hairline-strong">
          {t('شكل الكارت — مثال')}
        </span>
      ) : (
        <span
          className={
            'absolute -top-2 start-3 rounded-full px-2.5 py-1 text-[10px] font-semibold ' +
            (active ? 'bg-red text-white' : 'bg-surface-alt text-fg-secondary ring-1 ring-hairline-strong')
          }
        >
          {active ? t('معروضة') : t('مخفية')}
        </span>
      )}

      <div className="flex gap-3 pt-2">
        <div className="w-[42%] min-w-0">
          <p className="truncate text-[14.5px] font-bold text-fg">{name}</p>
          <div className="mt-1.5 flex items-baseline gap-1.5">
            <span className="text-[15.5px] font-bold text-fg">{preview && priceCents === 0 ? '—' : formatCents(priceCents, 'EGP')}</span>
            <span className="text-[10.5px] text-fg-dim">/ {durationLabel(intervalMonths)}</span>
          </div>
          {preview ? null : (
            <p className="mt-2 text-[11px] text-fg-dim">
              {subscribers === 1 ? t('مشترك واحد') : `${subscribers} ${t('مشتركين')}`}
            </p>
          )}
          {preview || !onEdit ? null : (
            <button type="button" onClick={onEdit} className="mt-2 text-[11.5px] font-semibold text-red">
              {t('تعديل الخطة')}
            </button>
          )}
        </div>

        <div className="w-px shrink-0 self-stretch bg-hairline" />

        <ul className="min-w-0 flex-1 space-y-1.5">
          {features.length === 0 ? (
            <li className="text-[11px] text-fg-dim">{t('مفيش بنود مكتوبة على الخطة دي.')}</li>
          ) : (
            features.map((feature) => (
              <li key={feature} className="flex items-start gap-1.5 text-[11.5px] leading-snug text-fg-secondary">
                <span className="mt-[3px] text-[9px] text-fg-dim">◆</span>
                <span className="min-w-0">{feature}</span>
              </li>
            ))
          )}
        </ul>
      </div>
    </div>
  );
}
