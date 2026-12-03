/**
 * Deterministic FCFA formatter using standard ASCII spaces.
 * Avoids Intl NBSP/NNBSP discrepancies between Node SSR and browsers.
 */
export function formatFcfa(amount: number): string {
  if (!Number.isFinite(amount)) {
    return "0 FCFA";
  }
  const rounded = Math.round(amount);
  const sign = rounded < 0 ? "-" : "";
  const digits = Math.abs(rounded).toString();
  const grouped = digits.replace(/\B(?=(\d{3})+(?!\d))/g, " ");
  return `${sign}${grouped} FCFA`;
}
