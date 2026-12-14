import { Icon } from './Icon';
import { t } from '../lib/copy';

interface SearchInputProps {
  value: string;
  onChange: (value: string) => void;
  placeholder?: string;
  label: string;
}

export function SearchInput({ value, onChange, placeholder, label }: SearchInputProps) {
  return (
    <div className="relative">
      <span className="pointer-events-none absolute start-3.5 top-1/2 -translate-y-1/2 text-fg-dim">
        <Icon name="search" size={16} />
      </span>
      <input
        type="search"
        value={value}
        aria-label={label}
        placeholder={placeholder}
        onChange={(event) => onChange(event.target.value)}
        className="h-11 w-full rounded-xl border border-hairline bg-field ps-10 pe-9 text-sm text-fg placeholder:text-fg-dim focus:border-hairline-strong focus:outline-none [&::-webkit-search-cancel-button]:appearance-none"
      />
      {value.length > 0 ? (
        <button
          type="button"
          onClick={() => onChange('')}
          aria-label={t(t('امسح البحث'))}
          className="absolute end-2.5 top-1/2 -translate-y-1/2 rounded-md p-1 text-fg-dim hover:text-fg"
        >
          <Icon name="close" size={14} />
        </button>
      ) : null}
    </div>
  );
}
