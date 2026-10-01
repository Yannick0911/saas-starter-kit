#!/usr/bin/env bash
# tools/porte1-check.sh — Contrôle technique objectif de Porte 1 (Build, Qualité, Sécurité, Rendu Navigateur).
# Exécuté à la racine d'un projet client. Sortie dans .porte1/report.json et .porte1/verdict.txt.
set -euo pipefail

# 0. Environnement Node & PATH
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  nvm use default >/dev/null 2>&1 || true
fi
export PATH="$HOME/.local/bin:$PATH"

PROJECT_DIR="$(pwd)"
if [ ! -f "$PROJECT_DIR/package.json" ]; then
  echo "ERREUR: package.json introuvable dans $PROJECT_DIR" >&2
  exit 1
fi

PORTE1_DIR="$PROJECT_DIR/.porte1"
mkdir -p "$PORTE1_DIR"
rm -f "$PORTE1_DIR/verdict.txt" "$PORTE1_DIR/report.json" "$PORTE1_DIR/server.log"

# Ajouter .porte1/ au .gitignore si non présent
if [ -f "$PROJECT_DIR/.gitignore" ] && ! grep -q "^\.porte1" "$PROJECT_DIR/.gitignore"; then
  echo -e "\n.porte1/" >> "$PROJECT_DIR/.gitignore"
fi

REPORT_TMP="$PORTE1_DIR/checks.json"
echo "[]" > "$REPORT_TMP"

add_check() {
  local id="$1" name="$2" status="$3" details="$4" duration_ms="${5:-0}"
  node - "$REPORT_TMP" "$id" "$name" "$status" "$details" "$duration_ms" << 'EOF'
  const fs = require("fs");
  const file = process.argv[2];
  const list = JSON.parse(fs.readFileSync(file, "utf8"));
  list.push({
    id: process.argv[3],
    name: process.argv[4],
    status: process.argv[5],
    details: process.argv[6],
    duration_ms: Number(process.argv[7]) || 0
  });
  fs.writeFileSync(file, JSON.stringify(list, null, 2));
EOF
}

echo "========================================================"
echo "  PORTE 1 : CONTRÔLE TECHNIQUE OBJECTIF DU PROJET"
echo "  Projet : $PROJECT_DIR"
echo "========================================================"

# --- SECTION 1 : VÉRIFICATION STATIQUE & SECRETS (GITLEAKS) ---
echo "==> [Porte 1] 1/7 Détection de secrets (gitleaks)..."
t0=$(date +%s%3N)
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks_flags=(--no-banner --source "$PROJECT_DIR")
  [[ ! -d "$PROJECT_DIR/.git" ]] && gitleaks_flags+=(--no-git)
  if gitleaks detect "${gitleaks_flags[@]}" > "$PORTE1_DIR/gitleaks.log" 2>&1; then
    t1=$(date +%s%3N)
    add_check "gitleaks" "Détection de secrets gitleaks" "PASS" "Aucun secret détecté" "$((t1 - t0))"
  else
    t1=$(date +%s%3N)
    add_check "gitleaks" "Détection de secrets gitleaks" "FAIL" "Secret potentiel détecté par gitleaks (voir .porte1/gitleaks.log)" "$((t1 - t0))"
  fi
else
  t1=$(date +%s%3N)
  add_check "gitleaks" "Détection de secrets gitleaks" "WARN" "Binaire gitleaks non installé" "$((t1 - t0))"
fi

# --- SECTION 2 : LINTING (ESLINT) ---
echo "==> [Porte 1] 2/7 Linting (eslint)..."
t0=$(date +%s%3N)
if pnpm lint > "$PORTE1_DIR/lint.log" 2>&1; then
  t1=$(date +%s%3N)
  add_check "lint" "Vérification ESLint" "PASS" "Zéro erreur de lint" "$((t1 - t0))"
else
  t1=$(date +%s%3N)
  add_check "lint" "Vérification ESLint" "FAIL" "Échec eslint (voir .porte1/lint.log)" "$((t1 - t0))"
fi

# --- SECTION 3 : CONTRÔLE TYPESCRIPT (TSC) ---
echo "==> [Porte 1] 3/7 Contrôle TypeScript (tsc --noEmit)..."
t0=$(date +%s%3N)
if pnpm tsc --noEmit > "$PORTE1_DIR/tsc.log" 2>&1; then
  t1=$(date +%s%3N)
  add_check "tsc" "Compilation TypeScript" "PASS" "Zéro erreur de typage" "$((t1 - t0))"
else
  t1=$(date +%s%3N)
  add_check "tsc" "Compilation TypeScript" "FAIL" "Erreur de typage TypeScript (voir .porte1/tsc.log)" "$((t1 - t0))"
fi

# --- SECTION 4 : TESTS AUTOMATISÉS (TESTS UNITAIRES) ---
echo "==> [Porte 1] 4/7 Tests unitaires..."
t0=$(date +%s%3N)
if grep -q '"test":' "$PROJECT_DIR/package.json"; then
  if pnpm test > "$PORTE1_DIR/test.log" 2>&1; then
    t1=$(date +%s%3N)
    add_check "tests" "Tests unitaires vitest/jest" "PASS" "Tous les tests passent" "$((t1 - t0))"
  else
    t1=$(date +%s%3N)
    add_check "tests" "Tests unitaires vitest/jest" "FAIL" "Échec des tests unitaires (voir .porte1/test.log)" "$((t1 - t0))"
  fi
else
  t1=$(date +%s%3N)
  add_check "tests" "Tests unitaires" "SKIPPED" "Aucun script test défini dans package.json" "$((t1 - t0))"
fi

# --- SECTION 5 : BUILD DE PRODUCTION (NEXT BUILD) ---
echo "==> [Porte 1] 5/7 Build de production (next build)..."
t0=$(date +%s%3N)
if pnpm build > "$PORTE1_DIR/build.log" 2>&1; then
  t1=$(date +%s%3N)
  add_check "build" "Compilation Next.js production" "PASS" "Toutes les pages compilées" "$((t1 - t0))"
else
  t1=$(date +%s%3N)
  add_check "build" "Compilation Next.js production" "FAIL" "Échec pnpm build (voir .porte1/build.log)" "$((t1 - t0))"
fi

# --- SECTION 6 : AUDIT IMPECCABLE ---
echo "==> [Porte 1] 6/7 Audit Impeccable (detect)..."
t0=$(date +%s%3N)
IMPECCABLE_BIN="$HOME/.impeccable/bin/impeccable"
if [[ -x "$IMPECCABLE_BIN" ]]; then
  if "$IMPECCABLE_BIN" detect --json > "$PORTE1_DIR/impeccable.json" 2>&1; then
    t1=$(date +%s%3N)
    add_check "impeccable" "Audit Impeccable" "PASS" "Aucun problème majeur relevé par impeccable detect" "$((t1 - t0))"
  else
    t1=$(date +%s%3N)
    add_check "impeccable" "Audit Impeccable" "WARN" "Constats signalés dans .porte1/impeccable.json" "$((t1 - t0))"
  fi
else
  t1=$(date +%s%3N)
  add_check "impeccable" "Audit Impeccable" "SKIPPED" "Binaire impeccable absent de $IMPECCABLE_BIN" "$((t1 - t0))"
fi

# --- SECTION 7 : SERVEUR LOCAL & AUDIT NAVIGATEUR PLAYWRIGHT ---
echo "==> [Porte 1] 7/7 Audit navigateur Playwright (Console, Hydratation, WebGL Mobile, Débordement 390px, Perf)..."

# Choix d'un port libre dédié
PORT=$(node -e '
  const net = require("net");
  const srv = net.createServer();
  srv.listen(0, () => {
    const p = srv.address().port;
    srv.close(() => console.log(p));
  });
')

SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill -TERM -"$SERVER_PID" 2>/dev/null || kill -TERM "$SERVER_PID" 2>/dev/null || true
    for _ in {1..8}; do
      if ! kill -0 "$SERVER_PID" 2>/dev/null; then break; fi
      sleep 0.5
    done
    kill -KILL -"$SERVER_PID" 2>/dev/null || kill -KILL "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

# Démarrage du serveur (next start si dispo, sinon dev)
if grep -q '"start":' "$PROJECT_DIR/package.json" && [[ -d "$PROJECT_DIR/.next" ]]; then
  setsid pnpm start -p "$PORT" > "$PORTE1_DIR/server.log" 2>&1 &
  SERVER_PID=$!
else
  setsid pnpm dev -p "$PORT" > "$PORTE1_DIR/server.log" 2>&1 &
  SERVER_PID=$!
fi

BASE_URL="http://127.0.0.1:$PORT"
WAIT_MAX=45
waited=0
while (( waited < WAIT_MAX )); do
  status=$(curl -s --max-time 3 -o /dev/null -w "%{http_code}" "$BASE_URL" 2>/dev/null || echo "000")
  if [[ "$status" =~ ^[23] ]]; then
    break
  fi
  sleep 1
  waited=$((waited + 1))
done

if (( waited >= WAIT_MAX )); then
  add_check "browser_server" "Démarrage serveur pour audit navigateur" "FAIL" "Le serveur n'a pas répondu après ${WAIT_MAX}s sur $BASE_URL" "0"
else
  # Exécution du script Playwright d'audit objectif
  node - "$BASE_URL" "$PORTE1_DIR" "$REPORT_TMP" << 'EOF'
  const fs = require("fs");
  const path = require("path");

  let playwright;
  try {
    playwright = require("playwright");
  } catch (e) {
    try {
      playwright = require("/home/sycy0911/dev/saas-starter-kit/tools/extract-design-system/node_modules/playwright");
    } catch (e2) {
      console.error("Playwright introuvable : " + e2.message);
      process.exit(1);
    }
  }

  const { chromium } = playwright;
  const baseUrl = process.argv[2];
  const outDir = process.argv[3];
  const reportTmp = process.argv[4];

  function addResult(id, name, status, details, duration_ms = 0) {
    const list = JSON.parse(fs.readFileSync(reportTmp, "utf8"));
    list.push({ id, name, status, details, duration_ms });
    fs.writeFileSync(reportTmp, JSON.stringify(list, null, 2));
  }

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
            routes.push("/" + name);
          }
        }
      } catch (e) {}
    }
    return Array.from(new Set(routes));
  }

  (async () => {
    let browser;
    try {
      browser = await chromium.launch({
        headless: true,
        chromiumSandbox: false,
        args: ["--no-sandbox", "--disable-setuid-sandbox", "--disable-gpu", "--disable-dev-shm-usage"]
      });
    } catch (e) {
      addResult("playwright_launch", "Lancement navigateur Playwright", "FAIL", "Impossible de lancer Chromium : " + e.message);
      return;
    }

    const routes = discoverRoutes();
    let consoleErrors = [];
    let pageErrors = [];
    let hydrationWarnings = [];
    let failedRequests = [];
    let mobileOverflowRoutes = [];
    let mobileThreeChunks = [];
    let reducedMotionThreeChunks = [];
    let noWebGLThreeChunks = [];
    let longTasksTotal = 0;
    let maxLcp = 0;
    let maxCls = 0;
    let smallTouchTargets = [];

    for (const route of routes) {
      const isDynamic = route.includes("[");
      if (isDynamic) {
        addResult(`route_${route}`, `Route dynamique ${route}`, "SKIPPED", "Route dynamique non testable sans paramètre");
        continue;
      }

      const routeUrl = baseUrl + (route === "/" ? "" : route);

      // --- 1. Audit Desktop 1440x900 ---
      const contextDesktop = await browser.newContext({ viewport: { width: 1440, height: 900 } });
      const pageDesktop = await contextDesktop.newPage();

      pageDesktop.on("console", msg => {
        const text = msg.text();
        const type = msg.type();
        if (type === "error" && !text.includes("/_next/hmr") && !text.includes("data-lt-installed")) {
          consoleErrors.push(`[${route} Desktop] ${text}`);
        }
        if (/hydration|hydrated|did not match|react-dom/i.test(text) && !text.includes("data-lt-installed")) {
          hydrationWarnings.push(`[${route} Desktop] ${text}`);
        }
      });
      pageDesktop.on("pageerror", err => pageErrors.push(`[${route} Desktop] ${err.message}`));
      pageDesktop.on("requestfailed", req => {
        const errText = req.failure()?.errorText || "";
        if (!req.url().includes("favicon") && errText !== "net::ERR_ABORTED") {
          failedRequests.push(`[${route} Desktop] ${req.url()} (${errText || "failed"})`);
        }
      });

      try {
        await pageDesktop.goto(routeUrl, { waitUntil: "load", timeout: 20000 });
        await pageDesktop.waitForTimeout(1000);

        // Mesure LCP & CLS Desktop
        const metrics = await pageDesktop.evaluate(() => {
          return new Promise(resolve => {
            let lcp = 0;
            let cls = 0;
            let longTasks = 0;

            const poLcp = new PerformanceObserver(entryList => {
              for (const entry of entryList.getEntries()) {
                lcp = Math.max(lcp, entry.startTime);
              }
            });
            try { poLcp.observe({ type: "largest-contentful-paint", buffered: true }); } catch(e) {}

            const poCls = new PerformanceObserver(entryList => {
              for (const entry of entryList.getEntries()) {
                if (!entry.hadRecentInput) cls += entry.value;
              }
            });
            try { poCls.observe({ type: "layout-shift", buffered: true }); } catch(e) {}

            const poLt = new PerformanceObserver(entryList => {
              for (const entry of entryList.getEntries()) {
                if (entry.duration > 50) longTasks++;
              }
            });
            try { poLt.observe({ type: "longtask", buffered: true }); } catch(e) {}

            setTimeout(() => {
              poLcp.disconnect();
              poCls.disconnect();
              poLt.disconnect();
              resolve({ lcp, cls, longTasks });
            }, 600);
          });
        });

        if (metrics.lcp > maxLcp) maxLcp = metrics.lcp;
        if (metrics.cls > maxCls) maxCls = metrics.cls;
        longTasksTotal += metrics.longTasks;

      } catch (e) {
        pageErrors.push(`[${route} Desktop] Erreur de chargement : ${e.message}`);
      }
      await contextDesktop.close();

      // --- 2. Audit Mobile 390x844 (Viewport, WebGL Chunk, Overflow, Touch Targets) ---
      const contextMobile = await browser.newContext({
        viewport: { width: 390, height: 844 },
        userAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
      });
      const pageMobile = await contextMobile.newPage();

      pageMobile.on("response", async res => {
        const url = res.url();
        if (url.includes(".js") && !url.includes("chunks/main") && !url.includes("chunks/framework")) {
          try {
            const body = await res.text();
            if (body.includes("WebGLRenderer") || body.includes("THREE.WebGLRenderer")) {
              mobileThreeChunks.push(`[${route} Mobile] Chunk WebGLRenderer chargé : ${url.split("/").pop()}`);
            }
          } catch(e) {}
        }
      });

      pageMobile.on("console", msg => {
        const text = msg.text();
        if (msg.type() === "error" && !text.includes("/_next/hmr") && !text.includes("data-lt-installed")) {
          consoleErrors.push(`[${route} Mobile] ${text}`);
        }
        if (/hydration|hydrated|did not match|react-dom/i.test(text) && !text.includes("data-lt-installed")) {
          hydrationWarnings.push(`[${route} Mobile] ${text}`);
        }
      });
      pageMobile.on("pageerror", err => pageErrors.push(`[${route} Mobile] ${err.message}`));

      try {
        await pageMobile.goto(routeUrl, { waitUntil: "load", timeout: 20000 });
        await pageMobile.waitForTimeout(1000);

        // Débordement horizontal à 390px
        const overflow = await pageMobile.evaluate(() => {
          return document.documentElement.scrollWidth > window.innerWidth;
        });
        if (overflow) {
          mobileOverflowRoutes.push(route);
        }

        // Cibles tactiles < 44px
        const smallTargets = await pageMobile.evaluate(() => {
          const els = Array.from(document.querySelectorAll("button, a, input, select"));
          const small = [];
          for (const el of els) {
            const rect = el.getBoundingClientRect();
            if (rect.width > 0 && rect.height > 0 && (rect.width < 44 || rect.height < 44)) {
              small.push(`${el.tagName.toLowerCase()}${el.id ? "#" + el.id : ""} (${Math.round(rect.width)}x${Math.round(rect.height)}px)`);
              if (small.length >= 3) break;
            }
          }
          return small;
        });
        if (smallTargets.length > 0) {
          smallTouchTargets.push(`[${route}] ${smallTargets.join(", ")}`);
        }

      } catch (e) {
        pageErrors.push(`[${route} Mobile] Erreur navigation : ${e.message}`);
      }
      // --- 3. Audit Reduced Motion (WebGL Chunk) ---
      const contextReduced = await browser.newContext({
        viewport: { width: 1440, height: 900 },
        reducedMotion: "reduce"
      });
      const pageReduced = await contextReduced.newPage();
      pageReduced.on("response", async res => {
        const url = res.url();
        if (url.includes(".js") && !url.includes("chunks/main") && !url.includes("chunks/framework")) {
          try {
            const body = await res.text();
            if (body.includes("WebGLRenderer") || body.includes("THREE.WebGLRenderer")) {
              reducedMotionThreeChunks.push(`[${route} Reduced-Motion] Chunk WebGLRenderer chargé : ${url.split("/").pop()}`);
            }
          } catch(e) {}
        }
      });
      try {
        await pageReduced.goto(routeUrl, { waitUntil: "load", timeout: 15000 });
        await pageReduced.waitForTimeout(500);
      } catch (e) {}
      await contextReduced.close();

      // --- 4. Audit No WebGL (getContext null) ---
      const contextNoWebGL = await browser.newContext({
        viewport: { width: 1440, height: 900 }
      });
      await contextNoWebGL.addInitScript(() => {
        const orig = HTMLCanvasElement.prototype.getContext;
        HTMLCanvasElement.prototype.getContext = function(type, ...args) {
          if (typeof type === "string" && (type === "webgl" || type === "webgl2" || type === "experimental-webgl")) {
            return null;
          }
          return orig.apply(this, [type, ...args]);
        };
      });
      const pageNoWebGL = await contextNoWebGL.newPage();
      pageNoWebGL.on("response", async res => {
        const url = res.url();
        if (url.includes(".js") && !url.includes("chunks/main") && !url.includes("chunks/framework")) {
          try {
            const body = await res.text();
            if (body.includes("WebGLRenderer") || body.includes("THREE.WebGLRenderer")) {
              noWebGLThreeChunks.push(`[${route} No-WebGL] Chunk WebGLRenderer chargé : ${url.split("/").pop()}`);
            }
          } catch(e) {}
        }
      });
      try {
        await pageNoWebGL.goto(routeUrl, { waitUntil: "load", timeout: 15000 });
        await pageNoWebGL.waitForTimeout(500);
      } catch (e) {}
      await contextNoWebGL.close();
    }

    await browser.close();

    // Consolidation des résultats navigateur
    if (consoleErrors.length > 0) {
      addResult("browser_console_errors", "Erreurs console navigateur", "FAIL", consoleErrors.slice(0, 5).join(" | "));
    } else {
      addResult("browser_console_errors", "Erreurs console navigateur", "PASS", "Zéro erreur console");
    }

    if (pageErrors.length > 0) {
      addResult("browser_page_errors", "Erreurs non capturées (pageerror)", "FAIL", pageErrors.slice(0, 5).join(" | "));
    } else {
      addResult("browser_page_errors", "Erreurs non capturées (pageerror)", "PASS", "Zéro exception non gérée");
    }

    if (hydrationWarnings.length > 0) {
      addResult("browser_hydration", "Avertissements d'hydratation React", "FAIL", hydrationWarnings.slice(0, 5).join(" | "));
    } else {
      addResult("browser_hydration", "Avertissements d'hydratation React", "PASS", "Zéro mismatch d'hydratation");
    }

    if (failedRequests.length > 0) {
      addResult("browser_failed_requests", "Requêtes réseau échouées", "FAIL", failedRequests.slice(0, 5).join(" | "));
    } else {
      addResult("browser_failed_requests", "Requêtes réseau échouées", "PASS", "Toutes les requêtes ont réussi");
    }

    if (mobileOverflowRoutes.length > 0) {
      addResult("browser_mobile_overflow", "Débordement horizontal à 390px", "FAIL", "Débordement sur : " + mobileOverflowRoutes.join(", "));
    } else {
      addResult("browser_mobile_overflow", "Débordement horizontal à 390px", "PASS", "Aucun débordement horizontal à 390px");
    }

    const allForbiddenThreeChunks = [...mobileThreeChunks, ...reducedMotionThreeChunks, ...noWebGLThreeChunks];
    if (allForbiddenThreeChunks.length > 0) {
      addResult("browser_three_forbidden", "Chunk WebGLRenderer sur mobile / reduced-motion / sans WebGL", "FAIL", allForbiddenThreeChunks.slice(0, 5).join(" | "));
    } else {
      addResult("browser_three_forbidden", "Chunk WebGLRenderer sur mobile / reduced-motion / sans WebGL", "PASS", "Aucun chunk WebGLRenderer chargé indûment");
    }

    // Avertissements de performance (WARN)
    if (maxLcp > 2500) {
      addResult("browser_perf_lcp", "Largest Contentful Paint (LCP ≤ 2,5s)", "WARN", `LCP mesuré à ${(maxLcp / 1000).toFixed(2)}s`);
    } else {
      addResult("browser_perf_lcp", "Largest Contentful Paint (LCP ≤ 2,5s)", "PASS", `LCP mesuré à ${(maxLcp / 1000).toFixed(2)}s`);
    }

    if (maxCls > 0.1) {
      addResult("browser_perf_cls", "Cumulative Layout Shift (CLS ≤ 0,1)", "WARN", `CLS mesuré à ${maxCls.toFixed(3)}`);
    } else {
      addResult("browser_perf_cls", "Cumulative Layout Shift (CLS ≤ 0,1)", "PASS", `CLS mesuré à ${maxCls.toFixed(3)}`);
    }

    if (longTasksTotal > 5) {
      addResult("browser_perf_longtasks", "Tâches longues (>50ms) sur défilement", "WARN", `${longTasksTotal} tâches longues détectées (> 5 max)`);
    } else {
      addResult("browser_perf_longtasks", "Tâches longues (>50ms) sur défilement", "PASS", `${longTasksTotal} tâches longues détectées`);
    }

    if (smallTouchTargets.length > 0) {
      addResult("browser_touch_targets", "Cibles tactiles interactives (≥ 44px)", "WARN", smallTouchTargets.slice(0, 3).join(" | "));
    } else {
      addResult("browser_touch_targets", "Cibles tactiles interactives (≥ 44px)", "PASS", "Toutes les cibles mesurées sont ≥ 44px");
    }

  })().catch(e => {
    addResult("browser_script_crash", "Script Playwright d audit", "FAIL", "Crash non géré : " + e.message);
  });
EOF
fi

# --- SECTION 8 : SYNTHÈSE DU RAPPORT & VERDICT FINAL ---
node - "$REPORT_TMP" "$PORTE1_DIR/report.json" "$PORTE1_DIR/verdict.txt" << 'EOF'
const fs = require("fs");
const checks = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const reportFile = process.argv[3];
const verdictFile = process.argv[4];

let fails = 0;
let warns = 0;
let passes = 0;
let skipped = 0;

for (const c of checks) {
  if (c.status === "FAIL") fails++;
  else if (c.status === "WARN") warns++;
  else if (c.status === "PASS") passes++;
  else if (c.status === "SKIPPED") skipped++;
}

const verdict = fails === 0 ? "VALIDEE" : "ECHEC";
fs.writeFileSync(verdictFile, verdict + "\n");

const finalReport = {
  timestamp: new Date().toISOString(),
  verdict,
  stats: { total: checks.length, passes, warns, fails, skipped },
  checks
};

fs.writeFileSync(reportFile, JSON.stringify(finalReport, null, 2));

console.log("\n========================================================");
console.log(`  VERDICT FINAL PORTE 1 : [ ${verdict} ]`);
console.log(`  Bilan : PASS=${passes} | WARN=${warns} | FAIL=${fails} | SKIPPED=${skipped}`);
console.log("========================================================");
for (const c of checks) {
  const icon = c.status === "PASS" ? "✅" : (c.status === "FAIL" ? "❌" : (c.status === "WARN" ? "⚠️" : "⏭️"));
  console.log(`${icon} [${c.status}] ${c.name} : ${c.details}`);
}
EOF

if grep -q "VALIDEE" "$PORTE1_DIR/verdict.txt"; then
  exit 0
else
  exit 1
fi
