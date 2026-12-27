import type { SVGProps } from 'react';

export type IconName =
  | 'search'
  | 'chevron-left'
  | 'chevron-right'
  | 'chevron-down'
  | 'plus'
  | 'close'
  | 'check'
  | 'dumbbell'
  | 'calendar'
  | 'users'
  | 'clipboard'
  | 'logout'
  | 'alert'
  | 'bell'
  | 'home'
  | 'banknote'
  | 'receipt'
  | 'id-card'
  | 'coins'
  | 'card'
  | 'chart-line'
  | 'user-plus'
  | 'trophy';

const PATHS: Record<IconName, string> = {
  search: 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14Zm9 16-4.35-4.35',
  'chevron-left': 'M15 6l-6 6 6 6',
  'chevron-right': 'M9 6l6 6-6 6',
  'chevron-down': 'M6 9l6 6 6-6',
  plus: 'M12 5v14M5 12h14',
  close: 'M6 6l12 12M18 6L6 18',
  check: 'M4 12.5l5 5L20 6.5',
  dumbbell: 'M3 9v6M6 7v10M18 7v10M21 9v6M6 12h12',
  calendar: 'M4 7h16v13H4zM8 4v5M16 4v5M4 11h16',
  users: 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7Zm-7 9c0-3.3 3.1-6 7-6s7 2.7 7 6M17 11a3 3 0 1 0 0-6M18 20c0-2.5-1-4.5-2.5-5.6',
  clipboard: 'M9 4h6v3H9zM7 5H5v16h14V5h-2M9 11h6M9 15h4',
  logout: 'M15 12H4m4-4-4 4 4 4M14 5h5v14h-5',
  home: 'M4 11l8-7 8 7M6 10v10h12V10M10 20v-6h4v6',
  banknote: 'M3 7h18v10H3zM12 14.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5M6 10v0M18 14v0',
  receipt: 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6M9 16h3',
  'id-card': 'M3 6h18v12H3zM7.5 10.5a1.6 1.6 0 1 0 3.2 0 1.6 1.6 0 0 0-3.2 0M6 16c0-1.7 1.6-2.6 3.1-2.6S12.2 14.3 12.2 16M14.5 10.5H18M14.5 13.5h2.5',
  bell: 'M12 4a5 5 0 0 0-5 5v4.4L5 17h14l-2-3.6V9a5 5 0 0 0-5-5ZM10 20a2 2 0 0 0 4 0',
  alert: 'M12 8v5M12 16.5v.5M12 3l9 17H3z',
  coins: 'M4 6.5a6 2.5 0 1 1 12 0 6 2.5 0 1 1-12 0M4 6.5v5c0 1.4 2.7 2.5 6 2.5s6-1.1 6-2.5v-5M4 11.5v5c0 1.4 2.7 2.5 6 2.5s6-1.1 6-2.5v-5',
  card: 'M3 6h18v12H3zM3 10h18M7 14h3',
  'chart-line': 'M4 17l5-6 4 3 7-8M4 20h16',
  'user-plus': 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7M2 20c0-3.3 3.1-6 7-6s7 2.7 7 6M18 8v6M21 11h-6',
  trophy: 'M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM7 6H4v2a3 3 0 0 0 3 3M17 6h3v2a3 3 0 0 1-3 3',
};

interface IconProps extends SVGProps<SVGSVGElement> {
  name: IconName;
  size?: number;
}

export function Icon({ name, size = 18, ...rest }: IconProps) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      {...rest}
    >
      <path d={PATHS[name]} />
    </svg>
  );
}
