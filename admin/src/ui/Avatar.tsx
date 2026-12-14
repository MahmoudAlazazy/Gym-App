import { cn } from '../lib/cn';

interface AvatarProps {
  name: string;
  src?: string | null;
  size?: number;
}

export function Avatar({ name, src, size = 40 }: AvatarProps) {
  const initial = name.trim().slice(0, 1).toUpperCase() || '?';
  return (
    <span
      className={cn('inline-flex shrink-0 items-center justify-center overflow-hidden rounded-full border border-hairline bg-surface-alt text-sm font-semibold text-fg-secondary')}
      style={{ width: size, height: size }}
    >
      {src ? <img src={src} alt="" className="size-full object-cover" loading="lazy" /> : initial}
    </span>
  );
}
