"use client";

import { useEffect, useState } from "react";

function readAbidjanTime(): string {
  try {
    const parts = new Intl.DateTimeFormat("fr-CI", {
      timeZone: "Africa/Abidjan",
      hour: "2-digit",
      minute: "2-digit",
      hour12: false,
    }).formatToParts(new Date());
    const hh = parts.find((p) => p.type === "hour")?.value ?? "--";
    const mm = parts.find((p) => p.type === "minute")?.value ?? "--";
    return `${hh}:${mm} GMT`;
  } catch {
    return "GMT+0";
  }
}

export function AbidjanClock({ className = "" }: { className?: string }) {
  const [timeText, setTimeText] = useState<string>("--:-- GMT");

  useEffect(() => {
    const refresh = () => setTimeText(readAbidjanTime());
    refresh();
    const timer = window.setInterval(refresh, 30_000);
    return () => window.clearInterval(timer);
  }, []);

  return (
    <span data-testid="abidjan-clock" className={`tabular-nums ${className}`}>
      {timeText}
    </span>
  );
}
