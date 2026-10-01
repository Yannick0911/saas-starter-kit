#!/usr/bin/env bash
# tools/visual-check.sh — Démarre le serveur local, capture des captures d'écran
# (scroll + mobile) avec Playwright vers .visual-check/ et vérifie erreurs console / hydratation.
set -euo pipefail

# Bootstrap de Node.js via nvm pour garantir Node >= 20 (requis par Playwright)
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  nvm use default >/dev/null 2>&1 || true
fi

PROJECT_DIR="$(pwd)"
if [ ! -f "$PROJECT_DIR/package.json" ]; then
  echo "ERREUR: package.json introuvable dans $PROJECT_DIR" >&2
  exit 1
fi

# 1. Ignorer .visual-check/ dans .gitignore si présent
if [ -f "$PROJECT_DIR/.gitignore" ] && ! grep -q "^\.visual-check" "$PROJECT_DIR/.gitignore"; then
  echo -e "\n.visual-check/" >> "$PROJECT_DIR/.gitignore"
fi

VISUAL_DIR="$PROJECT_DIR/.visual-check"
mkdir -p "$VISUAL_DIR"
rm -f "$VISUAL_DIR"/*.jpg "$VISUAL_DIR"/*.log

# 2. Lire le port depuis package.json (scripts.dev) ou repli sur PORT / 3000
PORT=$(node -e '
  try {
    const pkg = require("./package.json");
    const dev = pkg.scripts?.dev || "";
    const m = dev.match(/(?:-p|--port)\s+([0-9]+)/);
    if (m) console.log(m[1]);
    else console.log(process.env.PORT || "3000");
  } catch(e) {
    console.log(process.env.PORT || "3000");
  }
')

# 3. Démarrer pnpm dev dans son propre groupe de processus avec nettoyage garanti
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill -TERM -"$SERVER_PID" 2>/dev/null || kill -TERM "$SERVER_PID" 2>/dev/null || true
    # Attente bornée (au plus 4s) avant repli SIGKILL
    for _ in {1..8}; do
      if ! kill -0 "$SERVER_PID" 2>/dev/null; then break; fi
      sleep 0.5
    done
    kill -KILL -"$SERVER_PID" 2>/dev/null || kill -KILL "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

# Vérification préventive : le port doit être libre avant de lancer notre propre serveur
if curl -s --max-time 2 "http://127.0.0.1:$PORT" >/dev/null 2>&1; then
  echo "AVERTISSEMENT: Un service écoute déjà sur http://127.0.0.1:$PORT. Tentative de poursuite..." >&2
fi

echo "==> [visual-check] Démarrage du serveur sur le port $PORT..."
if command -v setsid >/dev/null 2>&1; then
  setsid pnpm dev -p "$PORT" > "$VISUAL_DIR/server.log" 2>&1 &
  SERVER_PID=$!
else
  pnpm dev -p "$PORT" > "$VISUAL_DIR/server.log" 2>&1 &
  SERVER_PID=$!
fi

# 4. Attente de réponse du serveur (au plus 60 secondes)
WAIT_MAX=60
waited=0
BASE_URL="http://127.0.0.1:$PORT"
echo "==> [visual-check] En attente de $BASE_URL (max ${WAIT_MAX}s)..."

while (( waited < WAIT_MAX )); do
  status=$(curl -s --max-time 5 -o /dev/null -w "%{http_code}" "$BASE_URL" 2>/dev/null || echo "000")
  if [[ "$status" =~ ^[23] ]]; then
    echo "==> [visual-check] Serveur prêt (HTTP $status après ${waited}s)"
    break
  fi
  sleep 1
  waited=$((waited + 1))
done

if (( waited >= WAIT_MAX )); then
  echo "ERREUR: Le serveur n'a pas répondu dans les ${WAIT_MAX} secondes sur $BASE_URL" >&2
  tail -n 30 "$VISUAL_DIR/server.log" >&2 || true
  exit 2
fi

# 5. Script Playwright autonome pour captures et audit console via heredoc protégé
node - "$BASE_URL" "$VISUAL_DIR" << 'EOF'
const fs = require("fs");
const path = require("path");

// Résolution de Playwright (local ou depuis saas-starter-kit)
let playwright;
try {
  playwright = require("playwright");
} catch (e) {
  try {
    playwright = require("/home/sycy0911/dev/saas-starter-kit/tools/extract-design-system/node_modules/playwright");
  } catch (e2) {
    console.error("ERREUR: Playwright introuvable: " + e2.message);
    process.exit(1);
  }
}

const { chromium } = playwright;
const baseUrl = process.argv[2];
const outDir = process.argv[3];

// Découverte des routes du projet (accueil + au plus 3 routes)
function discoverRoutes() {
  const routes = ["/"];
  const searchDirs = [
    path.join(process.cwd(), "src", "app"),
    path.join(process.cwd(), "app"),
    path.join(process.cwd(), "pages")
  ];

  for (const dir of searchDirs) {
    if (!fs.existsSync(dir)) continue;
    try {
      const entries = fs.readdirSync(dir, { withFileTypes: true });
      for (const entry of entries) {
        if (entry.isDirectory()) {
          const name = entry.name;
          if (name.startsWith("(") || name.startsWith("_") || name.startsWith("api") || name === "fonts") continue;
          const p1 = path.join(dir, name, "page.tsx");
          const p2 = path.join(dir, name, "page.jsx");
          const p3 = path.join(dir, name, "page.js");
          if (fs.existsSync(p1) || fs.existsSync(p2) || fs.existsSync(p3)) {
            routes.push("/" + name);
            if (routes.length >= 4) break;
          }
        }
      }
    } catch (e) {}
    if (routes.length >= 4) break;
  }
  return routes;
}

(async () => {
  const browser = await chromium.launch({
    headless: true,
    chromiumSandbox: false,
    args: [
      "--no-sandbox",
      "--disable-setuid-sandbox",
      "--disable-gpu",
      "--disable-dev-shm-usage"
    ]
  });

  const routes = discoverRoutes();
  console.log("==> [visual-check] Routes vérifiées :", routes.join(", "));

  const consoleErrors = [];
  const hydrationWarnings = [];
  let totalScreenshots = 0;

  for (const route of routes) {
    const slug = route === "/" ? "home" : route.replace(/^\//, "").replace(/\//g, "-");
    const routeUrl = baseUrl + (route === "/" ? "" : route);
    console.log(`==> [visual-check] Capture de la route ${route} (${routeUrl})...`);

    // --- Version Desktop (1440x900) ---
    const context = await browser.newContext({
      viewport: { width: 1440, height: 900 }
    });
    const page = await context.newPage();

    page.on("console", msg => {
      const text = msg.text();
      const type = msg.type();
      if (type === "error" && !text.includes("/_next/hmr")) {
        consoleErrors.push(`[${route}] Console Error: ${text}`);
      }
      if (/hydration|hydrated|did not match|react-dom/i.test(text)) {
        hydrationWarnings.push(`[${route}] Hydration Warning: ${text}`);
      }
    });

    page.on("pageerror", err => {
      consoleErrors.push(`[${route}] Uncaught Page Error: ${err.message}`);
    });

    try {
      await page.goto(routeUrl, { waitUntil: "load", timeout: 20000 });
      await page.waitForTimeout(1000);
    } catch (e) {
      console.warn(`[visual-check] Avertissement navigation sur ${route}: ${e.message}`);
    }

    // 11 paliers de défilement (0% à 100%)
    const maxScroll = await page.evaluate(() => Math.max(0, document.documentElement.scrollHeight - window.innerHeight));

    for (let p = 0; p <= 10; p++) {
      const pct = p * 10;
      const pctStr = pct.toString().padStart(2, "0");
      const targetY = maxScroll > 0 ? (maxScroll * p) / 10 : 0;

      await page.evaluate(y => window.scrollTo(0, y), targetY);
      await page.waitForTimeout(150);

      const filePath = path.join(outDir, `${slug}_scroll-${pctStr}.jpg`);
      await page.screenshot({ path: filePath, type: "jpeg", quality: 70 });
      totalScreenshots++;
    }

    await context.close();

    // --- Version Mobile (390x844) ---
    const mobileContext = await browser.newContext({
      viewport: { width: 390, height: 844 },
      isMobile: true
    });
    const mobilePage = await mobileContext.newPage();

    mobilePage.on("console", msg => {
      if (msg.type() === "error") {
        const text = msg.text();
        if (!text.includes("favicon") && !text.includes("websocket") && !text.includes("hmr")) {
          consoleErrors.push(`[mobile][${route}] ${text}`);
        }
      }
    });

    mobilePage.on("pageerror", err => {
      consoleErrors.push(`[mobile][PAGEERROR][${route}] ${err.message}`);
    });

    try {
      await mobilePage.goto(routeUrl, { waitUntil: "load", timeout: 15000 });
      await mobilePage.waitForTimeout(500);

      const mobileMaxScroll = await mobilePage.evaluate(() => Math.max(0, document.documentElement.scrollHeight - window.innerHeight));
      const mobilePaliers = [0, 50, 100];

      for (const pct of mobilePaliers) {
        const pctStr = pct.toString().padStart(2, "0");
        const targetY = mobileMaxScroll > 0 ? (mobileMaxScroll * pct) / 100 : 0;

        await mobilePage.evaluate(y => window.scrollTo(0, y), targetY);
        await mobilePage.waitForTimeout(150);

        const filePath = path.join(outDir, `${slug}_mobile-${pctStr}.jpg`);
        await mobilePage.screenshot({ path: filePath, type: "jpeg", quality: 70 });
        totalScreenshots++;
      }
    } catch (e) {
      console.warn(`[visual-check] Avertissement mobile sur ${route}: ${e.message}`);
    }

    await mobileContext.close();
  }

  await browser.close();

  // Rapport de synthèse
  console.log("\n==========================================");
  console.log(`==> [visual-check] Synthèse terminée : ${totalScreenshots} captures créées dans .visual-check/`);
  console.log("==========================================");

  if (consoleErrors.length > 0) {
    console.log(`\n[!] ${consoleErrors.length} ERREUR(S) CONSOLE DÉTECTÉE(S) :`);
    consoleErrors.slice(0, 10).forEach(err => console.log("  - " + err));
    if (consoleErrors.length > 10) console.log(`  ... et ${consoleErrors.length - 10} autres`);
  } else {
    console.log("==> [visual-check] Aucune erreur console détectée.");
  }

  if (hydrationWarnings.length > 0) {
    console.log(`\n[!] ${hydrationWarnings.length} AVERTISSEMENT(S) D'HYDRATATION :`);
    hydrationWarnings.slice(0, 10).forEach(warn => console.log("  - " + warn));
    if (hydrationWarnings.length > 10) console.log(`  ... et ${hydrationWarnings.length - 10} autres`);
  } else {
    console.log("==> [visual-check] Aucun avertissement d'hydratation.");
  }

  const reportPath = path.join(outDir, "VISUAL_CHECK_REPORT.json");
  fs.writeFileSync(reportPath, JSON.stringify({
    routes,
    totalScreenshots,
    consoleErrorsCount: consoleErrors.length,
    consoleErrors: consoleErrors.slice(0, 20),
    hydrationWarningsCount: hydrationWarnings.length,
    hydrationWarnings: hydrationWarnings.slice(0, 20),
    timestamp: new Date().toISOString()
  }, null, 2));

})().catch(err => {
  console.error("ERREUR FATALE [visual-check] Playwright:", err);
  process.exit(1);
});
EOF

echo "==> [visual-check] Vérification visuelle terminée avec succès."
