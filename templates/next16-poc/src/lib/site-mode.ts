/** Demo mode active unless SITE_MODE === "production" (server-side check). */
export function isDemo(): boolean {
  return process.env.SITE_MODE !== "production";
}
