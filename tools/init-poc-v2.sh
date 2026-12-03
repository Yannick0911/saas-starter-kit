#!/usr/bin/env bash
# Deterministic Next 16.4 / React 19.3 / Tailwind v4 POC bootstrapper (0 LLM tokens).
# Usage: init-poc-v2.sh <slug> <port> <font_display> <font_body>
set -euo pipefail

if [ "$#" -lt 4 ]; then
  echo "Usage: $0 <slug> <port> <font_display> <font_body>" >&2
  echo "Available fonts in assets/fonts/:" >&2
  echo "  Boska, GeneralSans, Switzer, Satoshi, Zodiak, Ranade, ClashDisplay" >&2
  exit 1
fi

SLUG="$1"
PORT="$2"
FONT_DISPLAY_ARG="$3"
FONT_BODY_ARG="$4"

if ! [[ "$SLUG" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "Erreur : slug invalide ('$SLUG'). Minuscules, chiffres et tirets uniquement." >&2
  exit 1
fi

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 3000 ] || [ "$PORT" -gt 65535 ]; then
  echo "Erreur : port invalide ('$PORT')." >&2
  exit 1
fi

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  nvm use default >/dev/null 2>&1 || true
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATE_DIR="$KIT_DIR/templates/next16-poc"
FONTS_DIR="$KIT_DIR/assets/fonts"
PORTS_FILE="$HOME/dev/PORTS.md"
TARGET_DIR="$HOME/dev/$SLUG"

if [ -e "$TARGET_DIR" ]; then
  echo "Erreur : le dossier '$TARGET_DIR' existe déjà." >&2
  exit 1
fi

if ss -tuln | grep -qE ":${PORT}[[:space:]]"; then
  echo "Erreur : le port $PORT écoute déjà sur la machine (ss -tuln)." >&2
  exit 1
fi

if [ -f "$PORTS_FILE" ] && grep -qE "^\|[[:space:]]*${PORT}[[:space:]]*\|" "$PORTS_FILE"; then
  echo "Erreur : le port $PORT est déjà réservé dans $PORTS_FILE." >&2
  exit 1
fi

resolve_font() {
  local raw="$1"
  local candidate=""
  for try in \
    "$FONTS_DIR/${raw}" \
    "$FONTS_DIR/${raw}.woff2" \
    "$FONTS_DIR/${raw}-Variable.woff2"; do
    if [ -f "$try" ]; then
      candidate="$(basename "$try")"
      break
    fi
  done
  if [ -z "$candidate" ]; then
    # Case-insensitive fallback match
    candidate=$(find "$FONTS_DIR" -maxdepth 1 -iname "${raw}*.woff2" -printf "%f\n" | head -n 1 || true)
  fi
  if [ -z "$candidate" ]; then
    echo "Erreur : police introuvable pour '$raw' dans $FONTS_DIR" >&2
    ls -1 "$FONTS_DIR" >&2
    exit 1
  fi
  printf '%s' "$candidate"
}

FONT_DISPLAY_FILE="$(resolve_font "$FONT_DISPLAY_ARG")"
FONT_BODY_FILE="$(resolve_font "$FONT_BODY_ARG")"

echo "==> Bootstrap $SLUG (port $PORT) | Display: $FONT_DISPLAY_FILE | Body: $FONT_BODY_FILE"

mkdir -p "$TARGET_DIR/src/app/fonts" "$TARGET_DIR/public/images" "$TARGET_DIR/docs" "$TARGET_DIR/.agents"

# 1. Copy 11 active rules + template socle + fonts
cp -r "$KIT_DIR/.agents/rules" "$TARGET_DIR/.agents/rules"
cp -a "$TEMPLATE_DIR/." "$TARGET_DIR/"
cp "$FONTS_DIR/$FONT_DISPLAY_FILE" "$TARGET_DIR/src/app/fonts/$FONT_DISPLAY_FILE"
if [ "$FONT_BODY_FILE" != "$FONT_DISPLAY_FILE" ]; then
  cp "$FONTS_DIR/$FONT_BODY_FILE" "$TARGET_DIR/src/app/fonts/$FONT_BODY_FILE"
fi
cp "$KIT_DIR/.pre-commit-config.yaml" "$TARGET_DIR/.pre-commit-config.yaml"

# 2. Configure playwright port
sed -i "s/__PORT__/${PORT}/g" "$TARGET_DIR/playwright.config.ts"

# 3. Package manager selection (pnpm shared store preferred for disk efficiency)
PM="npm"
PM_INSTALL="npm install --no-audit --no-fund"
if command -v pnpm >/dev/null 2>&1; then
  PM="pnpm"
  PM_INSTALL="pnpm install"
fi

# 4. Write package.json (Next 16.4.6 / React 19.3.0 / Tailwind v4.3.3)
cat > "$TARGET_DIR/package.json" <<EOF
{
  "name": "$SLUG",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "next dev -H 127.0.0.1 -p $PORT",
    "build": "next build",
    "start": "next start -H 127.0.0.1 -p $PORT",
    "lint": "eslint",
    "typecheck": "tsc --noEmit",
    "test": "vitest run",
    "test:e2e": "playwright test"
  },
  "dependencies": {
    "gsap": "^3.15.1",
    "lenis": "^1.3.29",
    "lucide-react": "^1.82.0",
    "next": "16.4.6",
    "react": "19.3.0",
    "react-dom": "19.3.0"
  },
  "devDependencies": {
    "@playwright/test": "^1.65.1",
    "@tailwindcss/turbopack": "4.3.3",
    "@testing-library/jest-dom": "^8.0.0",
    "@testing-library/react": "^16.3.3",
    "@types/node": "^20",
    "@types/react": "^19",
    "@types/react-dom": "^19",
    "@vitejs/plugin-react": "^6.3.0",
    "eslint": "^9",
    "eslint-config-next": "16.4.6",
    "jsdom": "^31.0.1",
    "tailwindcss": "4.3.3",
    "typescript": "^5",
    "vite": "^8.4.0",
    "vitest": "^5.1.2"
  }
}
EOF

# 5. Core config files (tsconfig, eslint, postcss, gitignore, env)
cat > "$TARGET_DIR/tsconfig.json" <<'EOF'
{
  "compilerOptions": {
    "target": "ES2017",
    "lib": ["dom", "dom.iterable", "esnext"],
    "allowJs": true,
    "skipLibCheck": true,
    "strict": true,
    "noEmit": true,
    "esModuleInterop": true,
    "module": "esnext",
    "moduleResolution": "bundler",
    "resolveJsonModule": true,
    "isolatedModules": true,
    "jsx": "react-jsx",
    "incremental": true,
    "plugins": [{ "name": "next" }],
    "paths": {
      "@/*": ["./src/*"]
    }
  },
  "include": ["next-env.d.ts", "**/*.ts", "**/*.tsx", ".next/types/**/*.ts"],
  "exclude": ["node_modules"]
}
EOF

cat > "$TARGET_DIR/eslint.config.mjs" <<'EOF'
import { dirname } from "path";
import { fileURLToPath } from "url";
import { FlatCompat } from "@eslint/eslintrc";

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const compat = new FlatCompat({ baseDirectory: __dirname });

const eslintConfig = [
  ...compat.extends("next/core-web-vitals", "next/typescript"),
  {
    ignores: [".next/**", "out/**", "build/**", "next-env.d.ts", "qa-screenshots/**", "videos/**"],
  },
];

export default eslintConfig;
EOF

cat > "$TARGET_DIR/postcss.config.mjs" <<'EOF'
const config = {
  plugins: {
    "@tailwindcss/postcss": {},
  },
};

export default config;
EOF

cat > "$TARGET_DIR/.gitignore" <<'EOF'
node_modules/
.pnpm-store/
.next/
out/
build/
dist/
.vite/
.turbo/
coverage/
qa-screenshots/
videos/
.env
.env.local
.env.*.local
*.log
.DS_Store
*.pem
*.key
EOF

cat > "$TARGET_DIR/.env.example" <<EOF
SITE_MODE=demo
NEXT_PUBLIC_SITE_URL=http://127.0.0.1:$PORT
EOF
cp "$TARGET_DIR/.env.example" "$TARGET_DIR/.env.local"

# 6. App Router baseline (SSR-safe hydration + local fonts + robots + 404)
cat > "$TARGET_DIR/src/app/globals.css" <<'EOF'
@import "tailwindcss";

@theme inline {
  --font-display: var(--font-display), ui-sans-serif, system-ui, sans-serif;
  --font-body: var(--font-body), ui-sans-serif, system-ui, sans-serif;
  --font-sans: var(--font-body), ui-sans-serif, system-ui, sans-serif;
}

html {
  scroll-behavior: smooth;
}

body {
  font-family: var(--font-body), system-ui, -apple-system, sans-serif;
  overflow-x: clip;
  text-rendering: optimizeLegibility;
}

@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
    scroll-behavior: auto !important;
  }
}
EOF

cat > "$TARGET_DIR/src/app/layout.tsx" <<EOF
import type { Metadata } from "next";
import localFont from "next/font/local";
import { DemoNotice } from "@/components/DemoNotice";
import { isDemo } from "@/lib/site-mode";
import "./globals.css";

const displayFont = localFont({
  src: "./fonts/$FONT_DISPLAY_FILE",
  variable: "--font-display",
  weight: "100 900",
  display: "swap",
});

const bodyFont = localFont({
  src: "./fonts/$FONT_BODY_FILE",
  variable: "--font-body",
  weight: "100 900",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_SITE_URL ?? "http://127.0.0.1:$PORT"),
  title: "$SLUG — Vitrine POC",
  description: "Maquette de démonstration interactive.",
  robots: isDemo() ? { index: false, follow: false } : { index: true, follow: true },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="fr"
      suppressHydrationWarning
      className={\`\${displayFont.variable} \${bodyFont.variable} h-full antialiased\`}
    >
      <body suppressHydrationWarning className="min-h-full bg-white text-neutral-950">
        {children}
        <DemoNotice visible={isDemo()} />
      </body>
    </html>
  );
}
EOF

cat > "$TARGET_DIR/src/app/robots.ts" <<'EOF'
import type { MetadataRoute } from "next";
import { isDemo } from "@/lib/site-mode";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: isDemo() ? { userAgent: "*", disallow: "/" } : { userAgent: "*", allow: "/" },
  };
}
EOF

cat > "$TARGET_DIR/src/app/not-found.tsx" <<'EOF'
import type { Metadata } from "next";
import Link from "next/link";

export const metadata: Metadata = {
  title: "Page introuvable",
  robots: { index: false, follow: false },
};

export default function NotFound() {
  return (
    <main className="flex min-h-screen flex-col items-center justify-center px-6 text-center">
      <p className="text-xs uppercase tracking-[0.25em] text-neutral-500">Erreur 404</p>
      <h1 className="mt-3 font-display text-4xl font-semibold tracking-tight text-neutral-950">
        Page introuvable
      </h1>
      <p className="mt-4 max-w-md text-sm text-neutral-600">
        Cette page n&apos;existe pas ou a été déplacée.
      </p>
      <Link
        href="/"
        className="mt-8 inline-flex min-h-11 items-center border border-neutral-900 px-6 text-xs font-medium uppercase tracking-[0.2em] text-neutral-950 hover:bg-neutral-950 hover:text-white"
      >
        Retour à l&apos;accueil
      </Link>
    </main>
  );
}
EOF

cat > "$TARGET_DIR/src/app/page.tsx" <<EOF
import { AbidjanClock } from "@/components/AbidjanClock";

export default function HomePage() {
  return (
    <main className="mx-auto flex min-h-screen max-w-[1440px] flex-col justify-between px-6 py-12">
      <header className="flex items-center justify-between border-b border-neutral-200 pb-6">
        <span className="font-display text-lg font-semibold uppercase tracking-[0.18em]">
          $SLUG
        </span>
        <AbidjanClock className="text-xs uppercase tracking-[0.18em] text-neutral-600" />
      </header>

      <section className="py-16">
        <h1 className="font-display text-4xl font-semibold tracking-tight md:text-6xl">
          Socle Next.js 16.4 prêt
        </h1>
        <p className="mt-4 max-w-xl text-base text-neutral-600">
          Polices locales $FONT_DISPLAY_FILE &amp; $FONT_BODY_FILE, hydratation stricte et QA 3 captures configurées.
        </p>
        <button
          type="button"
          data-testid="interactive-trigger"
          className="mt-8 inline-flex min-h-11 items-center border border-neutral-900 px-6 text-xs font-medium uppercase tracking-[0.2em]"
        >
          Action interactive
        </button>
      </section>

      <footer className="border-t border-neutral-200 pt-6 text-xs text-neutral-500">
        Maquette de démonstration · Abidjan
      </footer>
    </main>
  );
}
EOF

cat > "$TARGET_DIR/PROJECT_STATUS.md" <<EOF
# PROJECT_STATUS.md — $SLUG

Type de projet : vitrine premium (POC commercial).

## Stack et décisions clés
- Next.js 16.4.6 (App Router), React 19.3.0, Tailwind CSS 4.3.3, GSAP 3.15, Lenis 1.3, Vitest 5.1, Playwright 1.65 ($PM).
- Polices locales (\`next/font/local\`) : \`$FONT_DISPLAY_FILE\` (display) + \`$FONT_BODY_FILE\` (body), titres 100 % droits (\`font-style: normal\`).
- Port local : \`$PORT\` (\`http://127.0.0.1:$PORT\`, consigné dans \`~/dev/PORTS.md\`).

## État actuel
- Socle Next 16.4 initialisé via \`init-poc-v2.sh\`, prêt pour l'implémentation du \`BRIEF.md\`.

## En cours
- Aucun.

## Bloquant / en attente d'une décision utilisateur
- Aucun.

## Dernière session
- Bootstrap déterministe sans LLM (\`init-poc-v2.sh\`).
EOF

# 7. Install dependencies
cd "$TARGET_DIR"
$PM_INSTALL

# 8. Update ~/dev/PORTS.md
if [ -f "$PORTS_FILE" ]; then
  printf '| %s | %s | Next.js dev server | Process local (`%s run dev`), fixé dans package.json (`next dev -H 127.0.0.1 -p %s`) |\n' \
    "$PORT" "$SLUG" "$PM" "$PORT" >> "$PORTS_FILE"
fi

# 9. Git init on main
git init -q -b main
if command -v pre-commit >/dev/null 2>&1; then
  pre-commit install >/dev/null 2>&1 || true
fi
git add -A
git commit -q -m "chore($SLUG): bootstrap next 16.4 poc workspace from starter-kit v2"

echo "✓ Projet $SLUG prêt dans $TARGET_DIR (port $PORT, $PM)"
