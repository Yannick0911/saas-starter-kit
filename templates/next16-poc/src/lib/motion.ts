import { useSyncExternalStore } from "react";

export const REDUCED_MOTION = "(prefers-reduced-motion: reduce)";
export const MOTION_OK = "(prefers-reduced-motion: no-preference)";
export const MOTION_OK_DESKTOP = "(prefers-reduced-motion: no-preference) and (min-width: 900px)";
export const MOTION_OK_MOBILE = "(prefers-reduced-motion: no-preference) and (max-width: 899px)";
export const FINE_POINTER = "(prefers-reduced-motion: no-preference) and (pointer: fine)";

/** Returns true when the user prefers reduced motion (false during SSR). */
export function prefersReducedMotion(): boolean {
  if (typeof window === "undefined" || typeof window.matchMedia !== "function") return false;
  return window.matchMedia(REDUCED_MOTION).matches;
}

function subscribeReducedMotion(onChange: () => void): () => void {
  if (typeof window === "undefined" || typeof window.matchMedia !== "function") return () => {};
  const mq = window.matchMedia(REDUCED_MOTION);
  mq.addEventListener("change", onChange);
  return () => mq.removeEventListener("change", onChange);
}

/** Reactive reduced-motion hook safe for Next.js SSR hydration. */
export function useReducedMotion(): boolean {
  return useSyncExternalStore(subscribeReducedMotion, prefersReducedMotion, () => false);
}

/** True on desktop fine-pointer devices when motion is enabled (used for pinReparent). */
export function scrollSkewEnabled(): boolean {
  if (typeof window === "undefined" || typeof window.matchMedia !== "function") return false;
  return (
    window.innerWidth >= 768 &&
    !window.matchMedia("(pointer: coarse)").matches &&
    !prefersReducedMotion()
  );
}
