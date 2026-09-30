const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const http = require('https');
const http2 = require('http');
const { captureMotion, dismissConsentBanner } = require('./lib/motion-capture');

const TARGET_URL = process.argv[2];

if (!TARGET_URL) {
    console.error("Erreur : fournir l'URL du site en argument.");
    console.error("Exemple : node extractor.js https://hellohello.is");
    process.exit(1);
}

// Options facultatives, a fournir ensemble : --out <dossier absolu> --prefix <slug>.
// Sans elles : sortie historique (<nom-site>/blueprint.md + images/img_*).
const optionValue = (name) => {
    const i = process.argv.indexOf(name, 3);
    return i === -1 ? null : (process.argv[i + 1] || null);
};
const OUT_DIR = optionValue('--out');
const PREFIX = optionValue('--prefix');
if ((OUT_DIR === null) !== (PREFIX === null) || (OUT_DIR !== null && !path.isAbsolute(OUT_DIR))) {
    console.error("Erreur : --out <dossier absolu> et --prefix <slug> vont ensemble.");
    process.exit(1);
}

function downloadImage(url, destPath) {
    return new Promise((resolve, reject) => {
        const protocol = url.startsWith('https') ? http : http2;
        protocol.get(url, (response) => {
            if (response.statusCode === 200) {
                const file = fs.createWriteStream(destPath);
                response.pipe(file);
                file.on('finish', () => { file.close(); resolve(); });
            } else {
                reject(new Error(`Status: ${response.statusCode}`));
            }
        }).on('error', (err) => reject(err));
    });
}

// Repris d'extract.js (outil retire) : getComputedStyle capte les variables
// generees (ex. theme Tailwind v4) que la lecture litterale des regles
// ":root" rate completement — c'est la difference entre ~35 et ~379
// variables capturees sur un meme site.
async function extractCssVariablesComputed(page) {
    return page.evaluate(() => {
        const styles = getComputedStyle(document.documentElement);
        const vars = {};
        for (const prop of styles) {
            if (prop.startsWith('--')) vars[prop] = styles.getPropertyValue(prop).trim();
        }
        return vars;
    });
}

// Repris d'extract.js : window.gsap etc. ne suffit pas quand la lib est
// tree-shakee sans global expose — on scanne aussi le texte (jamais
// persiste) des scripts same-origin a la recherche de signatures dans des
// chunks au nom hashe.
async function scanScriptSignatures(page, scriptSrcs) {
    const signatures = {
        gsap: /\bgsap\b/i,
        scrollTrigger: /ScrollTrigger/,
        three: /\bTHREE\.(Scene|WebGLRenderer|PerspectiveCamera)\b/,
        framerMotion: /framer-motion|AnimatePresence|from"motion"|from ["']motion["']/,
        lenis: /\bLenis\b/,
    };
    const found = { gsap: false, scrollTrigger: false, three: false, framerMotion: false, lenis: false };
    const sameOrigin = scriptSrcs.filter((s) => {
        try {
            return new URL(s).origin === new URL(page.url()).origin;
        } catch {
            return false;
        }
    }).slice(0, 60);

    for (const src of sameOrigin) {
        const text = await page.evaluate(async (url) => {
            try {
                const res = await fetch(url);
                return (await res.text()).slice(0, 500_000);
            } catch {
                return '';
            }
        }, src);
        for (const [name, re] of Object.entries(signatures)) {
            if (!found[name] && re.test(text)) found[name] = true;
        }
    }
    return found;
}

async function detectLibraries(page) {
    const globals = await page.evaluate(() => ({
        gsap: typeof window.gsap !== 'undefined',
        scrollTrigger: typeof window.gsap?.plugins?.ScrollTrigger !== 'undefined' || typeof window.ScrollTrigger !== 'undefined',
        three: typeof window.THREE !== 'undefined',
        lenis: typeof window.Lenis !== 'undefined' || !!document.documentElement.className.match(/lenis/i),
    }));
    const scriptSrcs = await page.evaluate(() =>
        [...document.querySelectorAll('script[src]')].map((s) => s.src)
    );
    const bySignature = await scanScriptSignatures(page, scriptSrcs);
    return {
        gsap: globals.gsap || bySignature.gsap,
        scrollTrigger: globals.scrollTrigger || bySignature.scrollTrigger,
        three: globals.three || bySignature.three,
        lenis: globals.lenis || bySignature.lenis,
        framerMotion: bySignature.framerMotion,
    };
}

(async () => {
    const siteCleanName = TARGET_URL.replace(/https?:\/\/(www\.)?/, '').replace(/[^a-zA-Z0-9]/g, '_').toLowerCase();
    const outputDir = OUT_DIR || path.join(process.cwd(), siteCleanName);
    const imagesLabel = PREFIX ? `${PREFIX}_assets` : 'images';
    const imagesDir = path.join(outputDir, imagesLabel);

    if (!fs.existsSync(outputDir)) fs.mkdirSync(outputDir, { recursive: true });
    if (!fs.existsSync(imagesDir)) fs.mkdirSync(imagesDir, { recursive: true });

    console.log(`Dossier de sortie : ${outputDir}`);
    console.log(`Lancement du crawler et de l'extraction d'images...`);

    const browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });

    const normalizeUrl = (u) => u.replace(/\/$/, '') || u;
    const baseUrl = normalizeUrl(TARGET_URL);

    // Capture des effets de mouvement sur la page d'accueil (best-effort, max 150 s)
    console.log(`Lancement de l'analyse du mouvement et capture d'effets...`);
    try {
        await captureMotion(context, baseUrl, {
            outputDir,
            prefix: PREFIX,
            timeoutMs: 140000
        });
        console.log(`Analyse du mouvement terminee.`);
    } catch (err) {
        console.error(`Avertissement motion-capture : ${err.message}`);
    }

    let pagesAVisiter = [baseUrl];
    let pagesVisitees = new Set();
    let globalRootVariables = {};
    let globalKeyframes = new Set();
    let globalAnimationRules = new Set();
    let htmlBlocks = {};
    let listImagesTelechargees = new Set();
    const imageFiles = []; // {name, url} dans l'ordre de telechargement
    let librariesDetected = null;

    const MAX_PAGES = 4;

    while (pagesAVisiter.length > 0 && pagesVisitees.size < MAX_PAGES) {
        const urlActuelle = pagesAVisiter.shift();
        if (pagesVisitees.has(urlActuelle)) continue;

        console.log(`Scan (${pagesVisitees.size + 1}/${MAX_PAGES}) : ${urlActuelle}`);
        pagesVisitees.add(urlActuelle);

        let page;
        try {
            page = await context.newPage();
            await page.goto(urlActuelle, { waitUntil: 'domcontentloaded', timeout: 60000 });
            await page.waitForTimeout(3000);
            await dismissConsentBanner(page).catch(() => {});

            let scrollActuel = 0;
            const hauteurTotale = await page.evaluate(() => document.body.scrollHeight);
            while (scrollActuel < hauteurTotale) {
                scrollActuel += 250;
                await page.evaluate((y) => window.scrollTo(0, y), scrollActuel);
                await page.waitForTimeout(30);
            }
            await page.evaluate(() => window.scrollTo(0, 0));

            const srcImages = await page.evaluate(() => {
                const fromImgAndInline = Array.from(document.querySelectorAll('img, svg, [style*="background-image"]')).map(el => {
                    if (el.tagName === 'IMG') return el.src;
                    if (el.style.backgroundImage) {
                        const m = el.style.backgroundImage.match(/url\(['"]?([^'"]*)['"]?\)/);
                        return m ? m[1] : null;
                    }
                    return null;
                });
                const fromComputed = Array.from(document.querySelectorAll('*')).map(el => {
                    const bg = getComputedStyle(el).backgroundImage;
                    if (bg && bg !== 'none') {
                        const m = bg.match(/url\(['"]?([^'"]*)['"]?\)/);
                        return m ? m[1] : null;
                    }
                    return null;
                });
                return [...new Set([...fromImgAndInline, ...fromComputed])].filter(src => src && src.startsWith('http'));
            });

            for (const imgUrl of srcImages) {
                if (!listImagesTelechargees.has(imgUrl)) {
                    try {
                        const ext = path.extname(new URL(imgUrl).pathname) || '.webp';
                        const imgName = PREFIX
                            ? `${PREFIX}_${String(listImagesTelechargees.size + 1).padStart(3, '0')}${ext}`
                            : `img_${Date.now()}_${Math.floor(Math.random() * 1000)}${ext}`;
                        const imgDestPath = path.join(imagesDir, imgName);
                        await downloadImage(imgUrl, imgDestPath);
                        listImagesTelechargees.add(imgUrl);
                        imageFiles.push({ name: imgName, url: imgUrl });
                        console.log(`  Image sauvegardee : ./${imagesLabel}/${imgName}`);
                    } catch (e) { }
                }
            }

            if (pagesVisitees.size === 1) {
                const liens = await page.evaluate((baseUrl) => {
                    return Array.from(document.querySelectorAll('a'))
                        .map(a => a.href)
                        .filter(href => href.startsWith(baseUrl) && !href.includes('#') && !href.includes('?'));
                }, baseUrl);

                for (const lienBrut of liens) {
                    const lien = normalizeUrl(lienBrut);
                    if (!pagesVisitees.has(lien) && !pagesAVisiter.includes(lien)) {
                        pagesAVisiter.push(lien);
                    }
                }

                // Librairies detectees une seule fois (site-wide, pas
                // besoin de refaire un scan de scripts par route) —
                // couteux (jusqu'a 60 fetch de scripts), fait sur la
                // premiere page seulement.
                librariesDetected = await detectLibraries(page);
            }

            const computedRootVariables = await extractCssVariablesComputed(page);
            Object.assign(globalRootVariables, computedRootVariables);

            const data = await page.evaluate(() => {
                let keyframes = [];
                let animationRules = [];

                for (const sheet of Array.from(document.styleSheets)) {
                    try {
                        if (!sheet.cssRules) continue;
                        for (const rule of Array.from(sheet.cssRules)) {
                            if (rule.type === CSSRule.KEYFRAMES_RULE) {
                                keyframes.push(rule.cssText);
                            } else if (rule.cssText && (
                                rule.cssText.includes('transition:') ||
                                rule.cssText.includes('animation:') ||
                                rule.cssText.includes('cubic-bezier') ||
                                rule.cssText.includes('transform:')
                            )) {
                                animationRules.push(rule.cssText);
                            }
                        }
                    } catch (e) { }
                }

                const clone = document.documentElement.cloneNode(true);
                clone.querySelectorAll('script, style, noscript, iframe, link, meta').forEach(el => el.remove());
                const cleanHTML = clone.querySelector('body') ? clone.querySelector('body').innerHTML.trim() : '';

                return { keyframes, animationRules, cleanHTML };
            });

            data.keyframes.forEach(k => globalKeyframes.add(k));
            data.animationRules.slice(0, 40).forEach(r => globalAnimationRules.add(r));

            const routeName = urlActuelle.replace(baseUrl, '') || '/accueil';
            htmlBlocks[routeName] = data.cleanHTML.substring(0, 80000);

        } catch (err) {
            console.error(`Erreur lors du scan de ${urlActuelle} :`, err.message);
        } finally {
            if (page) await page.close().catch(() => {});
        }
    }

    let out = `# Blueprint visuel multi-pages : ${TARGET_URL}\n\n`;

    out += `## 1. Styles & palette globale (:root)\n\`\`\`css\n:root {\n`;
    for (const [key, val] of Object.entries(globalRootVariables)) {
        out += `  ${key}: ${val};\n`;
    }
    out += `}\n\`\`\`\n\n`;

    out += `## 2. Bibliotheques d'animation detectees\n`;
    out += `| Bibliotheque | Detecte |\n|---|---|\n`;
    const libs = librariesDetected || {};
    for (const [name, present] of Object.entries(libs)) {
        out += `| ${name} | ${present ? 'Oui' : 'Non'} |\n`;
    }
    out += `\n`;

    out += `## 3. Timelines d'animations centralisees (@keyframes)\n\`\`\`css\n`;
    out += Array.from(globalKeyframes).join('\n\n');
    out += `\n\`\`\`\n\n`;

    out += `## 4. Regles de transition & rendu UI\n\`\`\`css\n`;
    out += Array.from(globalAnimationRules).join('\n\n');
    out += `\n\`\`\`\n\n`;

    out += `## 5. Structures architecturales des pages\n`;
    for (const [route, html] of Object.entries(htmlBlocks)) {
        out += `### Route analysee : ${route}\n\`\`\`html\n${html}\n\`\`\`\n\n`;
    }

    // Sections 1-5 identiques au mode historique ; l'index des images n'existe
    // qu'en mode nominatif, pour que le blueprint pointe vers les fichiers.
    if (PREFIX) {
        out += `## 6. Images de reference\n| Fichier | Source |\n|---|---|\n`;
        for (const { name, url } of imageFiles) {
            out += `| ${imagesLabel}/${name} | ${url} |\n`;
        }
        out += `\n`;
    }

    const finalReportPath = path.join(outputDir, PREFIX ? `${PREFIX}_BLUEPRINT.md` : 'blueprint.md');
    fs.writeFileSync(finalReportPath, out);

    console.log(`\nExtraction terminee.`);
    console.log(`Rapport ecrit dans : ${finalReportPath}`);
    console.log(`Images de reference recuperees : ${listImagesTelechargees.size}`);

    await browser.close();
})();
