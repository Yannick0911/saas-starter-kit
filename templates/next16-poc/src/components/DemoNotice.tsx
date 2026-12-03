"use client";

export const MENTION_DEMO = "Maquette de démonstration. Contenus et visuels illustratifs.";

export function DemoNotice({
  visible = true,
  className = "",
}: {
  visible?: boolean;
  className?: string;
}) {
  if (!visible) return null;

  return (
    <p
      data-testid="demo-notice"
      className={`pointer-events-none fixed bottom-3 right-3 z-40 rounded-full border border-neutral-800/15 bg-neutral-950/90 px-3 py-1.5 text-[11px] font-medium tracking-wide text-neutral-100 shadow-sm ${className}`}
    >
      Maquette de démonstration
    </p>
  );
}
