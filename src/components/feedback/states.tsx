import type { LucideIcon } from "lucide-react";
import { CircleAlert } from "lucide-react";
import type { ReactNode } from "react";
import { Button } from "../ui/Button";

interface EmptyStateProps {
  icon?: LucideIcon;
  title: string;
  text?: string;
  action?: { label: string; onClick: () => void };
  children?: ReactNode;
}

export function EmptyState({ icon: Icon, title, text, action, children }: EmptyStateProps) {
  return (
    <div className="empty-state">
      {Icon ? (
        <span className="empty-state__icon">
          <Icon size={36} strokeWidth={1.5} />
        </span>
      ) : null}
      <p className="empty-state__title">{title}</p>
      {text ? <p className="empty-state__text">{text}</p> : null}
      {action ? (
        <Button autoWidth onClick={action.onClick}>
          {action.label}
        </Button>
      ) : null}
      {children}
    </div>
  );
}

/**
 * Small skeleton block for short IndexedDB loads — no fullscreen spinners.
 * The live region needs a real text node: an aria-label alone is not
 * announced reliably by VoiceOver/NVDA. Skeleton blocks stay aria-hidden.
 */
export function LoadingState({ rows = 3 }: { rows?: number }) {
  return (
    <div
      role="status"
      aria-live="polite"
      style={{ position: "relative", display: "flex", flexDirection: "column", gap: "var(--space-3)" }}
    >
      <span className="visually-hidden">Lädt …</span>
      {Array.from({ length: rows }, (_, i) => (
        <div key={i} className="skeleton" aria-hidden="true" style={{ height: 56 }} />
      ))}
    </div>
  );
}

interface ErrorStateProps {
  title?: string;
  text?: string;
  onRetry?: () => void;
}

/** Error with a plain-language title, a way out, and an announcement for screen readers. */
export function ErrorState({ title, text, onRetry }: ErrorStateProps) {
  return (
    <div role="alert">
      <EmptyState
        icon={CircleAlert}
        title={title ?? "Daten konnten nicht geladen werden."}
        text={text ?? "Bitte versuche es erneut."}
        action={onRetry ? { label: "Erneut versuchen", onClick: onRetry } : undefined}
      />
    </div>
  );
}
