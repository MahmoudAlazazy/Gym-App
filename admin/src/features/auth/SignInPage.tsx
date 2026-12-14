import { useState, type FormEvent } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../app/AuthProvider';
import { signIn } from '../../data/auth';
import { Button } from '../../ui/Button';
import { Field, Input } from '../../ui/Field';

export default function SignInPage() {
  const { status } = useAuth();
  const location = useLocation();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (status === 'signedIn') {
    const from = (location.state as { from?: string } | null)?.from;
    return <Navigate to={from ?? '/clients'} replace />;
  }

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      await signIn(email, password);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'Sign in failed.');
      setBusy(false);
    }
  }

  return (
    <div className="grid min-h-screen lg:grid-cols-[1.1fr_1fr]">
      <div className="relative hidden flex-col justify-between border-r border-hairline bg-ink-raised p-10 lg:flex">
        <div className="flex items-baseline gap-2">
          <span className="display-title text-3xl text-red">FIT</span>
          <span className="display-title text-3xl text-fg">CLUB</span>
        </div>
        <div>
          <p className="eyebrow text-red">Platform admin</p>
          <h1 className="display-title mt-3 text-[76px] leading-[0.85] text-fg">
            RUN
            <br />
            THE PLATFORM
          </h1>
          <p className="mt-5 max-w-sm text-sm leading-relaxed text-fg-secondary">
            Every coach, every client, every subscription and every payment recorded on the platform. Straight from the same project the app runs on.
          </p>
        </div>
        <p className="text-xs text-fg-dim">Admin accounts only.</p>
      </div>

      <div className="flex items-center justify-center px-6 py-14">
        <form onSubmit={onSubmit} className="w-full max-w-sm">
          <div className="mb-8 flex items-baseline gap-2 lg:hidden">
            <span className="display-title text-2xl text-red">FIT</span>
            <span className="display-title text-2xl text-fg">CLUB</span>
          </div>
          <p className="eyebrow text-red">Sign in</p>
          <h2 className="display-title mt-2 text-4xl text-fg">ADMIN ACCESS</h2>

          <div className="mt-8 space-y-4">
            <Field label="Email" htmlFor="email">
              <Input
                id="email"
                type="email"
                autoComplete="email"
                required
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                placeholder="you@example.com"
              />
            </Field>
            <Field label="Password" htmlFor="password">
              <Input
                id="password"
                type="password"
                autoComplete="current-password"
                required
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                placeholder="••••••••"
              />
            </Field>
          </div>

          {error ? (
            <p role="alert" className="mt-4 rounded-xl border border-red/40 bg-red/10 px-3.5 py-2.5 text-[13px] text-red">
              {error}
            </p>
          ) : null}

          <Button type="submit" className="mt-6 w-full" loading={busy} disabled={email.length === 0 || password.length === 0}>
            Sign in
          </Button>

          <p className="mt-6 text-xs leading-relaxed text-fg-dim">
            A client or coach account is refused here. The console reads payments and every account on the platform, so only an admin account opens it.
          </p>
        </form>
      </div>
    </div>
  );
}
