// Outil DISTINCT de extractor.js. extractor.js capture le design d'un
// site d'INSPIRATION (palette, animations, structure HTML) — jamais son
// contenu. Celui-ci fait l'inverse : capture le CONTENU REEL du site deja
// existant d'un PROSPECT (texte, navigation, services, coordonnees,
// images contextualisees) pour construire une proposition en
// feature-parity. Ne capture jamais de donnee de design (variables CSS,
// keyframes, regles d'animation, bibliotheques) — c'est hors perimetre,
// voir README.md du dossier pour les limites legales d'usage.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const http = require('https');
const http2 = require('http');

const TARGET_URL = process.argv[2];

if (!TARGET_URL) {
    console.error("Erreur : fournir l'URL du site en argument.");
    console.error("Exemple : node extract-client-content.js https://restaurant-prospect.com");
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

function sanitizeFilename(text) {
    return (text || '')
        .toLowerCase()
        .normalize('NFD').replace(/[̀-ͯ]/g, '')
        .replace(/[^a-z0-9]+/g, '_')
        .replace(/^_+|_+$/g, '')
        .slice(0, 60);
}

// Heuristiques regex best-effort — pas une extraction NLP garantie
// exhaustive, juste de quoi recouper rapidement avec ce que Spark a deja
// trouve. A verifier manuellement avant usage dans une proposition.
const COORD_PATTERNS = {
    email: /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g,
    // (?<![\d.]) / (?![\d.]) : evite de matcher un fragment a l'interieur
    // d'une plus longue chaine numerique pointee (ex. un ID Google
    // Analytics comme "1.2040634621.1789876960" dans le texte visible
    // d'une banniere cookies) — faux positif observe en test reel.
    telephone: /(?<![\d.])(?:\+\d{1,3}[\s.-]?)?(?:\(0\)|0)?[1-9](?:[\s.-]?\d{2}){4}(?![\d.])/g,
    adresse: /\d{1,4}[^\n,]{0,50}(?:rue|avenue|boulevard|all[ée]e|place|chemin|route|rte|bd|impasse|quai)[^\n]{0,60}(?:\d{5})?[^\n]{0,30}/gi,
    horaires: /(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)[^\n]{0,80}\d{1,2}\s*[:h]\s*\d{0,2}[^\n]{0,40}/gi,
};

(async () => {
    const siteCleanName = TARGET_URL.replace(/https?:\/\/(www\.)?/, '').replace(/[^a-zA-Z0-9]/g, '_').toLowerCase();
    const outputDir = path.join(process.cwd(), `contenu_${siteCleanName}`);
    const imagesDir = path.join(outputDir, 'images');
    const framesDir = path.join(outputDir, 'frames');

    if (!fs.existsSync(outputDir)) fs.mkdirSync(outputDir, { recursive: true });
    if (!fs.existsSync(imagesDir)) fs.mkdirSync(imagesDir, { recursive: true });
    if (!fs.existsSync(framesDir)) fs.mkdirSync(framesDir, { recursive: true });

    console.log(`Dossier de sortie : ${outputDir}`);
    console.log(`Lancement du crawler d'inventaire de contenu...`);

    const browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });

    const normalizeUrl = (u) => u.replace(/\/$/, '') || u;
    const baseUrl = normalizeUrl(TARGET_URL);

    let pagesAVisiter = [baseUrl];
    let pagesVisitees = new Set();
    let navigationStructure = null;
    let pagesContent = {};
    let servicesTrouves = [];
    let coordonnees = { email: new Set(), telephone: new Set(), adresse: new Set(), horaires: new Set() };
    let imagesInventaire = [];
    let listImagesTelechargees = new Set();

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

            if (pagesVisitees.size === 1) {
                // Captures de chargement a 0.3s, 1s, 2s, 3s sur la page d'accueil
                const loadTimings = [
                    { label: 'load-0.3s.jpg', delay: 300 },
                    { label: 'load-1.0s.jpg', delay: 700 },
                    { label: 'load-2.0s.jpg', delay: 1000 },
                    { label: 'load-3.0s.jpg', delay: 1000 }
                ];
                for (const t of loadTimings) {
                    await new Promise(r => setTimeout(r, t.delay));
                    try {
                        await page.screenshot({ path: path.join(framesDir, t.label), type: 'jpeg', quality: 70 });
                    } catch { }
                }

                // Captures de paliers de defilement (0, 50, 100%)
                try {
                    const scrollPaliers = [
                        { pct: 0, name: 'scroll-00.jpg' },
                        { pct: 50, name: 'scroll-50.jpg' },
                        { pct: 100, name: 'scroll-100.jpg' }
                    ];
                    for (const sp of scrollPaliers) {
                        await page.evaluate((p) => {
                            const max = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
                            window.scrollTo(0, Math.round(max * (p / 100)));
                        }, sp.pct);
                        await page.waitForTimeout(150);
                        await page.screenshot({ path: path.join(framesDir, sp.name), type: 'jpeg', quality: 70 });
                    }
                    await page.evaluate(() => window.scrollTo(0, 0));
                } catch { }
            } else {
                await page.waitForTimeout(3000);
            }

            let scrollActuel = 0;
            const hauteurTotale = await page.evaluate(() => document.body.scrollHeight);
            while (scrollActuel < hauteurTotale) {
                scrollActuel += 250;
                await page.evaluate((y) => window.scrollTo(0, y), scrollActuel);
                await page.waitForTimeout(30);
            }
            await page.evaluate(() => window.scrollTo(0, 0));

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

                // Structure de navigation : site-wide, capturee une seule
                // fois sur la premiere page (menu principal identique sur
                // toutes les pages dans l'immense majorite des sites).
                navigationStructure = await page.evaluate(() => {
                    const navEl = document.querySelector('nav') || document.querySelector('header');
                    if (!navEl) return [];
                    const topLinks = Array.from(navEl.querySelectorAll(':scope > * a, :scope > * > * a'));
                    const seen = new Set();
                    const items = [];
                    for (const a of topLinks) {
                        const label = a.textContent.trim();
                        const href = a.href;
                        if (!label || seen.has(label + href)) continue;
                        seen.add(label + href);
                        const parentLi = a.closest('li');
                        const childLinks = parentLi
                            ? Array.from(parentLi.querySelectorAll('ul a, ul li a')).map(c => c.textContent.trim()).filter(Boolean)
                            : [];
                        items.push({ label, href, children: childLinks });
                    }
                    return items;
                });
            }

            const data = await page.evaluate(() => {
                const title = document.title;

                const clone = document.documentElement.cloneNode(true);
                clone.querySelectorAll('script, style, noscript, iframe, svg').forEach(el => el.remove());
                const bodyClone = clone.querySelector('body');
                const fullText = bodyClone
                    ? bodyClone.innerText.replace(/\n{3,}/g, '\n\n').trim()
                    : '';

                // Sections services/produits : recherche de titres evocateurs
                // hors nav/header/footer, capture des elements-listes qui suivent.
                const excludedAncestors = (el) => !!el.closest('nav, header, footer');
                const serviceHeadingRe = /service|prestation|carte|menu|produit|offre/i;
                const services = [];
                const headings = Array.from(document.querySelectorAll('h1, h2, h3'));
                for (const h of headings) {
                    if (excludedAncestors(h)) continue;
                    if (!serviceHeadingRe.test(h.textContent)) continue;
                    const section = h.closest('section') || h.parentElement;
                    if (!section) continue;
                    const items = Array.from(section.querySelectorAll('li, h3, h4, .card, article'))
                        .map(el => el.textContent.trim().replace(/\s{2,}/g, ' '))
                        .filter(t => t && t.length < 300)
                        .slice(0, 30);
                    if (items.length > 0) {
                        services.push({ heading: h.textContent.trim(), items: [...new Set(items)] });
                    }
                }

                // Images avec contexte : alt en priorite, sinon titre/figcaption
                // le plus proche dans le DOM, sinon fallback generique.
                const images = [];
                const imgEls = Array.from(document.querySelectorAll('img'));
                for (const img of imgEls) {
                    if (!img.src || !img.src.startsWith('http')) continue;
                    let context = img.alt && img.alt.trim() && !/^image$|^photo$/i.test(img.alt.trim())
                        ? img.alt.trim()
                        : '';
                    if (!context) {
                        const figure = img.closest('figure');
                        const figcaption = figure ? figure.querySelector('figcaption') : null;
                        if (figcaption && figcaption.textContent.trim()) {
                            context = figcaption.textContent.trim();
                        }
                    }
                    if (!context) {
                        const section = img.closest('section, article, div');
                        const heading = section ? section.querySelector('h1, h2, h3, h4') : null;
                        if (heading && heading.textContent.trim()) {
                            context = heading.textContent.trim();
                        }
                    }
                    images.push({ src: img.src, context: context || 'image_sans_contexte_identifie' });
                }

                return { title, fullText, services, images };
            });

            pagesContent[urlActuelle] = { title: data.title, text: data.fullText };
            servicesTrouves.push(...data.services);

            for (const key of Object.keys(coordonnees)) {
                const matches = data.fullText.match(COORD_PATTERNS[key]) || [];
                matches.forEach(m => coordonnees[key].add(m.trim().replace(/\s{2,}/g, ' ')));
            }

            for (const img of data.images) {
                if (listImagesTelechargees.has(img.src)) continue;
                try {
                    const ext = path.extname(new URL(img.src).pathname) || '.jpg';
                    const baseName = sanitizeFilename(img.context) || 'image';
                    let imgName = `${baseName}${ext}`;
                    let counter = 1;
                    while (imagesInventaire.some(i => i.filename === imgName)) {
                        imgName = `${baseName}_${counter}${ext}`;
                        counter++;
                    }
                    const imgDestPath = path.join(imagesDir, imgName);
                    await downloadImage(img.src, imgDestPath);
                    listImagesTelechargees.add(img.src);
                    imagesInventaire.push({ filename: imgName, context: img.context });
                    console.log(`  Image sauvegardee : ./images/${imgName} (${img.context})`);
                } catch (e) { }
            }

        } catch (err) {
            console.error(`Erreur lors du scan de ${urlActuelle} :`, err.message);
        } finally {
            if (page) await page.close().catch(() => {});
        }
    }

    let out = `# Inventaire de contenu : ${TARGET_URL}\n\n`;

    out += `## Structure de navigation\n`;
    if (navigationStructure && navigationStructure.length > 0) {
        for (const item of navigationStructure) {
            out += `- ${item.label} (${item.href})\n`;
            for (const child of item.children) {
                out += `  - ${child}\n`;
            }
        }
    } else {
        out += `(aucun menu de navigation identifie)\n`;
    }
    out += `\n`;

    out += `## Contenu par page\n\n`;
    for (const [url, page] of Object.entries(pagesContent)) {
        out += `### ${page.title || url}\n`;
        out += `Route analysee : ${url}\n\n`;
        out += `${page.text}\n\n`;
    }

    out += `## Services/produits identifies\n\n`;
    if (servicesTrouves.length > 0) {
        for (const s of servicesTrouves) {
            out += `### ${s.heading}\n`;
            s.items.forEach(item => out += `- ${item}\n`);
            out += `\n`;
        }
    } else {
        out += `(aucune section services/produits identifiee automatiquement — verifier manuellement)\n\n`;
    }

    out += `## Coordonnees trouvees\n\n`;
    out += `(recherche heuristique par regex sur le texte extrait — a verifier manuellement, pas garanti exhaustif)\n\n`;
    for (const [key, set] of Object.entries(coordonnees)) {
        out += `**${key}** :\n`;
        if (set.size > 0) {
            [...set].forEach(v => out += `- ${v}\n`);
        } else {
            out += `- (aucun trouve)\n`;
        }
        out += `\n`;
    }

    out += `## Inventaire des images\n\n`;
    if (imagesInventaire.length > 0) {
        imagesInventaire.forEach(img => out += `- \`${img.filename}\` -> ${img.context}\n`);
    } else {
        out += `(aucune image telechargee)\n`;
    }

    const finalReportPath = path.join(outputDir, `CONTENU_${siteCleanName}.md`);
    fs.writeFileSync(finalReportPath, out);

    console.log(`\nExtraction de contenu terminee.`);
    console.log(`Rapport ecrit dans : ${finalReportPath}`);
    console.log(`Images de reference recuperees : ${listImagesTelechargees.size}`);

    await browser.close();
})();
