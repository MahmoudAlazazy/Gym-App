import { useQuery } from '@tanstack/react-query';
import { Navigate, Outlet } from 'react-router-dom';
import { fetchIdentity } from '../data/auth';
import { BootScreen } from './BootScreen';
import { IdentityProvider } from './identity';
import { useAuth } from './AuthProvider';
import { Button } from '../ui/Button';

/**
 * The only door into the console.
 *
 * It refuses anyone whose `profiles.role` is not admin: no route below it mounts
 * for a client or a coach, and the refusal screen offers a sign-out rather than
 * leaving a non-admin session sitting in a console that can read every payment.
 */
export function RequireAdmin() {
  const { status, email, signOut } = useAuth();

  const identity = useQuery({
    queryKey: ['identity'],
    queryFn: fetchIdentity,
    enabled: status === 'signedIn',
    staleTime: 5 * 60_000,
  });

  if (status === 'loading') return <BootScreen />;
  if (status === 'signedOut') return <Navigate to="/signin" replace />;
  if (identity.isPending) return <BootScreen />;

  if (identity.isError) {
    return (
      <Refusal
        title="CANNOT CHECK"
        body={`The console could not read this account's profile: ${identity.error.message}`}
        email={email}
        onSignOut={signOut}
      />
    );
  }

  if (identity.data.role !== 'admin') {
    return (
      <Refusal
        title="ADMINS ONLY"
        body={
          identity.data.role === null
            ? 'This account has no profile row, so it has no role. Nothing in the app can make an account admin: the owner promotes it with one SQL statement, once.'
            : `This account is signed in as a ${identity.data.role}. The platform console only opens for admin accounts.`
        }
        email={email}
        onSignOut={signOut}
      />
    );
  }

  return (
    <IdentityProvider identity={identity.data}>
      <Outlet />
    </IdentityProvider>
  );
}

function Refusal(props: { title: string; body: string; email: string | null; onSignOut: () => Promise<void> }) {
  return (
    <div className="flex min-h-screen items-center justify-center px-6">
      <div className="w-full max-w-md rounded-[20px] border border-hairline bg-surface p-8">
        <p className="eyebrow text-red">Access</p>
        <h1 className="display-title mt-2 text-4xl">{props.title}</h1>
        <p className="mt-4 text-sm leading-relaxed text-fg-secondary">{props.body}</p>
        {props.email ? <p className="mt-4 text-xs text-fg-dim">Signed in as {props.email}</p> : null}
        <Button className="mt-6 w-full" variant="secondary" onClick={() => void props.onSignOut()}>
          Sign out
        </Button>
      </div>
    </div>
  );
}
