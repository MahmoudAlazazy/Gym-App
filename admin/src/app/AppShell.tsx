import { NavLink, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from './AuthProvider';
import { useIdentity } from './identity';
import { BrandLockup } from '../ui/Brand';
import { Icon, type IconName } from '../ui/Icon';
import { cn } from '../lib/cn';
import { t } from '../lib/copy';
import { LanguageSwitch } from '../ui/LanguageSwitch';
import { useLocale } from '../lib/locale';
import { UndoHost } from '../lib/undo';

type NavItem = { to: string; label: string; icon: IconName; adminOnly?: boolean };

/**
 * The console's navigation, one list with a role on the items that need one.
 *
 * Hiding an item is convenience, not security: every screen behind an admin-only
 * item reads rows the database refuses to a coach, so a hand-typed URL shows a
 * coach nothing he is not entitled to.
 */
const NAV: NavItem[] = [
  { to: '/overview', get label() { return t('الرئيسية'); }, icon: 'home' },
  { to: '/coaches', get label() { return t('المدربون'); }, icon: 'dumbbell', adminOnly: true },
  { to: '/clients', get label() { return t('العملاء'); }, icon: 'users' },
  { to: '/subscriptions', get label() { return t('الاشتراكات'); }, icon: 'calendar' },
  { to: '/money', get label() { return t('المدفوعات'); }, icon: 'banknote' },
  { to: '/applications', get label() { return t('طلبات المدربين'); }, icon: 'check', adminOnly: true },
  { to: '/plans', get label() { return t('الخطط والعضويات'); }, icon: 'card', adminOnly: true },
  { to: '/receipts', get label() { return t('الإيصالات'); }, icon: 'receipt', adminOnly: true },
  { to: '/notifications', get label() { return t('الإشعارات'); }, icon: 'bell', adminOnly: true },
  { to: '/people', get label() { return t('الحسابات'); }, icon: 'id-card', adminOnly: true },
  { to: '/settings', get label() { return t('الإعدادات'); }, icon: 'alert', adminOnly: true },
  { to: '/pages', get label() { return t('الصفحات'); }, icon: 'id-card', adminOnly: true },
  { to: '/audit', get label() { return t('سجل الإجراءات'); }, icon: 'clipboard', adminOnly: true },
];

export function AppShell() {
  // Reading the language here is what repaints the navigation when it changes;
  // the screens themselves are re-rendered by LocalizedScreen.
  useLocale();
  const identity = useIdentity();
  const { signOut } = useAuth();
  const location = useLocation();
  const name = identity.fullName?.trim() || identity.email || t('حساب');
  const isAdmin = identity.role === 'admin';
  const items = NAV.filter((item) => isAdmin || !item.adminOnly);

  return (
    <div className="flex min-h-screen">
      <aside className="sticky top-0 hidden h-screen w-60 shrink-0 flex-col border-e border-hairline bg-gradient-to-b from-[#0d0d0d] to-[#060606] p-5 md:flex">
        <BrandLockup iconSize={36} caption />

        <div className="mt-5">
          <LanguageSwitch />
        </div>

        <nav className="mt-6 space-y-1">
          {items.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              className={({ isActive }) =>
                cn(
                  'group relative flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition-all duration-200',
                  isActive
                    ? 'row-selected text-fg'
                    : 'text-fg-secondary hover:bg-white/[0.03] hover:text-fg',
                )
              }
            >
              {({ isActive }) => (
                <>
                  <span
                    className={cn(
                      'absolute start-0 h-5 w-[2px] rounded-full bg-red transition-opacity duration-200',
                      isActive ? 'opacity-100' : 'opacity-0 group-hover:opacity-40',
                    )}
                  />
                  <Icon name={item.icon} size={17} />
                  {item.label}
                </>
              )}
            </NavLink>
          ))}
        </nav>

        <div className="mt-auto border-t border-hairline pt-4">
          <p className="truncate text-sm font-medium text-fg">{name}</p>
          <p className="truncate text-xs text-fg-dim">{identity.email}</p>
          <p className="mt-1 text-[11px] text-fg-dim">
            {isAdmin ? t('أدمن المنصة') : t('حساب مدرب')}
          </p>
          <button
            type="button"
            onClick={() => void signOut()}
            className="mt-3 flex items-center gap-2 text-xs font-medium text-fg-secondary transition-colors hover:text-fg"
          >
            <Icon name="logout" size={15} />
            {' '}{t('تسجيل الخروج')}{' '}</button>
        </div>
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex items-center justify-between gap-4 border-b border-hairline px-5 py-3 md:hidden">
          <div className="flex items-baseline gap-1.5">
            <span className="display-title text-xl text-red">FIT</span>
            <span className="display-title text-xl text-fg">CLUB</span>
          </div>
          <nav className="flex items-center gap-0.5 overflow-x-auto">
            {items.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  cn('rounded-lg px-2.5 py-2 text-[11px] font-semibold', isActive ? 'bg-white/[0.06] text-fg' : 'text-fg-secondary')
                }
              >
                {item.label}
              </NavLink>
            ))}
            <LanguageSwitch className="ms-1" />
            <button type="button" onClick={() => void signOut()} aria-label={t('تسجيل الخروج')} className="p-2 text-fg-secondary">
              <Icon name="logout" size={16} />
            </button>
          </nav>
        </header>

        <main className="mx-auto w-full max-w-6xl flex-1 px-5 py-8 md:px-8 md:py-10">
          {/* Keyed on the path so every route enters the same way, and nothing
              is left mid-animation when you move on. */}
          <div key={location.pathname} className="page-enter">
            <Outlet />
          </div>
        </main>
      </div>
      <UndoHost />
    </div>
  );
}
