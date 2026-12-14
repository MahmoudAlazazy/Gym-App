import { NavLink, Outlet } from 'react-router-dom';
import { useAuth } from './AuthProvider';
import { useIdentity } from './identity';
import { Icon, type IconName } from '../ui/Icon';
import { cn } from '../lib/cn';

const NAV: { to: string; label: string; icon: IconName }[] = [
  { to: '/overview', label: 'Overview', icon: 'users' },
  { to: '/coaches', label: 'Coaches', icon: 'dumbbell' },
  { to: '/clients', label: 'Clients', icon: 'users' },
  { to: '/money', label: 'Money', icon: 'clipboard' },
  { to: '/applications', label: 'Applications', icon: 'check' },
  { to: '/receipts', label: 'Receipts', icon: 'clipboard' },
  { to: '/settings', label: 'Settings', icon: 'alert' },
];

export function AppShell() {
  const identity = useIdentity();
  const { signOut } = useAuth();
  const name = identity.fullName?.trim() || identity.email || 'Admin';

  return (
    <div className="flex min-h-screen">
      <aside className="sticky top-0 hidden h-screen w-60 shrink-0 flex-col border-r border-hairline bg-ink-raised p-5 md:flex">
        <div className="flex items-baseline gap-1.5">
          <span className="display-title text-2xl text-red">FIT</span>
          <span className="display-title text-2xl text-fg">CLUB</span>
        </div>
        <p className="eyebrow mt-1 text-[10px] text-fg-dim">Platform admin</p>

        <nav className="mt-8 space-y-1">
          {NAV.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              className={({ isActive }) =>
                cn(
                  'flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition-colors',
                  isActive ? 'bg-white/[0.06] text-fg' : 'text-fg-secondary hover:bg-white/[0.03] hover:text-fg',
                )
              }
            >
              <Icon name={item.icon} size={17} />
              {item.label}
            </NavLink>
          ))}
        </nav>

        <div className="mt-auto border-t border-hairline pt-4">
          <p className="truncate text-sm font-medium text-fg">{name}</p>
          <p className="truncate text-xs text-fg-dim">{identity.email}</p>
          <button
            type="button"
            onClick={() => void signOut()}
            className="mt-3 flex items-center gap-2 text-xs font-medium text-fg-secondary transition-colors hover:text-fg"
          >
            <Icon name="logout" size={15} />
            Sign out
          </button>
        </div>
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex items-center justify-between gap-4 border-b border-hairline px-5 py-3 md:hidden">
          <div className="flex items-baseline gap-1.5">
            <span className="display-title text-xl text-red">FIT</span>
            <span className="display-title text-xl text-fg">CLUB</span>
          </div>
          <nav className="flex items-center gap-0.5 overflow-x-auto">
            {NAV.map((item) => (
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
            <button type="button" onClick={() => void signOut()} aria-label="Sign out" className="p-2 text-fg-secondary">
              <Icon name="logout" size={16} />
            </button>
          </nav>
        </header>

        <main className="mx-auto w-full max-w-6xl flex-1 px-5 py-8 md:px-8 md:py-10">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
