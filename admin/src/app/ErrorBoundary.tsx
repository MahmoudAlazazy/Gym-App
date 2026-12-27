import { Component, type ErrorInfo, type ReactNode } from 'react';
import { Button } from '../ui/Button';
import { EmptyState } from '../ui/EmptyState';
import { ScreenHeader } from '../ui/ScreenHeader';
import { t } from '../lib/copy';

interface Props {
  children: ReactNode;
}

interface State {
  error: Error | null;
}

/**
 * What a screen shows when it throws.
 *
 * Without this, one exception in one screen unmounted the whole tree and left a
 * blank page with no message and no way back. The shell stays, the screen is
 * replaced by an apology that names what failed, and both ways out work: try
 * the screen again, or go to the overview.
 */
export class ErrorBoundary extends Component<Props, State> {
  state: State = { error: null };

  static getDerivedStateFromError(error: Error): State {
    return { error };
  }

  componentDidCatch(error: Error, info: ErrorInfo): void {
    // The console has no error service of its own; the browser's console keeps
    // the stack for whoever is looking, and the screen says the rest.
    console.error('A console screen failed to render', error, info.componentStack);
  }

  private reset = (): void => {
    this.setState({ error: null });
  };

  render(): ReactNode {
    const { error } = this.state;
    if (!error) return this.props.children;

    return (
      <div className="space-y-6">
        <ScreenHeader
          eyebrow={t('خطأ')}
          title={t('الشاشة دي وقعت')}
          subtitle={t('حصل خطأ أثناء رسم الشاشة، فمُنعت بقية الصفحة من الظهور حتى لا تعرض بيانات ناقصة.')}
        />
        <EmptyState
          icon="alert"
          title={t('تعذّر عرض الشاشة')}
          body={error.message || t('خطأ غير معروف.')}
          action={
            <div className="flex flex-wrap items-center justify-center gap-2">
              <Button onClick={this.reset}>{t('أعد المحاولة')}</Button>
              <Button
                variant="secondary"
                onClick={() => {
                  window.location.assign(`${import.meta.env.BASE_URL}overview`);
                }}
              >
                {t('رجوع للرئيسية')}
              </Button>
            </div>
          }
        />
      </div>
    );
  }
}
