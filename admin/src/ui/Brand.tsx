import { cn } from '../lib/cn';
import { t } from '../lib/copy';

/**
 * The app's own launcher icon, the file the Play and App Store art is built
 * from. Shipped at 256px and sized down in CSS, so it stays crisp on a retina
 * screen at every size the console uses (36 in the sidebar, 56 on the sign-in
 * panel, 32 on a phone).
 */
const ICON_URL = `${import.meta.env.BASE_URL}fit-club-icon.png`;

export function BrandIcon({ size, className }: { size: number; className?: string }) {
  return (
    <img
      src={ICON_URL}
      alt=""
      width={size}
      height={size}
      decoding="async"
      className={cn('shrink-0 rounded-[24%] border border-white/10 object-cover', className)}
      style={{ width: size, height: size }}
    />
  );
}

export function BrandWordmark({
  size = 'md',
  caption = false,
}: {
  size?: 'md' | 'lg';
  caption?: boolean;
}) {
  const text = size === 'lg' ? 'text-3xl' : 'text-2xl';
  return (
    <span className="flex flex-col">
      <span dir="ltr" className="flex items-baseline gap-1.5">
        <span className={cn('display-title text-red', text)}>FIT</span>
        <span className={cn('display-title text-fg', text)}>CLUB</span>
      </span>
      {caption ? <span className="eyebrow mt-0.5 text-[10px] text-fg-dim">{t(t('لوحة المنصة'))}</span> : null}
    </span>
  );
}

export function BrandLockup({
  iconSize = 36,
  size = 'md',
  caption = false,
  className,
}: {
  iconSize?: number;
  size?: 'md' | 'lg';
  caption?: boolean;
  className?: string;
}) {
  return (
    <span className={cn('flex items-center gap-2.5', className)}>
      <BrandIcon size={iconSize} />
      <BrandWordmark size={size} caption={caption} />
    </span>
  );
}
