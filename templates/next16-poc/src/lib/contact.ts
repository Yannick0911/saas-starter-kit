const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function normalizeDigits(phone: string | null | undefined): string | null {
  const cleaned = (phone ?? "").trim().replace(/[\s.\-()]/g, "").replace(/^\+/, "");
  return /^\d{8,15}$/.test(cleaned) ? cleaned : null;
}

/** Builds a WhatsApp link or returns null if phone is missing/invalid. */
export function waHref(phone: string | null | undefined, text?: string): string | null {
  const digits = normalizeDigits(phone);
  if (!digits) return null;
  return text ? `https://wa.me/${digits}?text=${encodeURIComponent(text)}` : `https://wa.me/${digits}`;
}

/** Builds a tel: link or returns null if phone is missing/invalid. */
export function telHref(phone: string | null | undefined): string | null {
  const digits = normalizeDigits(phone);
  return digits ? `tel:+${digits}` : null;
}

/** Builds a mailto: link or returns null if email is missing/invalid. */
export function mailtoHref(
  email: string | null | undefined,
  subject?: string,
  body?: string,
): string | null {
  const address = (email ?? "").trim();
  if (!EMAIL_REGEX.test(address)) return null;
  const params = [
    subject ? `subject=${encodeURIComponent(subject)}` : null,
    body ? `body=${encodeURIComponent(body)}` : null,
  ].filter(Boolean);
  return params.length ? `mailto:${address}?${params.join("&")}` : `mailto:${address}`;
}
