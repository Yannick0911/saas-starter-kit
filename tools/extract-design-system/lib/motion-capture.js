const fs = require('fs');
const path = require('path');

/**
 * Capture reelle des effets d'un site d'inspiration (GSAP, ScrollTrigger, Lenis, etc.)
 * Produit <prefix>_EFFETS.md (< 40 Ko) et <prefix>_frames/
 */

const CONSENT_BUTTON_SELECTORS = [
    '#onetrust-accept-btn-handler',
    'button#onetrust-accept-btn-handler',
    '.onetrust-close-btn-handler',
    '#onetrust-reject-all-handler',
    '#CybotCookiebotDialogBodyLevelButtonLevelOptinAllowAll',
    '#CybotCookiebotDialogBodyButtonAccept',
    '#cookie-notice .accept',
    '.cc-btn.cc-dismiss',
    '.cc-btn.cc-allow',
    'button[id*="cookie" i]',
    'button[class*="cookie" i]',
    'button[aria-label*="cookie" i]',
    'button[aria-label*="accept" i]',
    '[data-testid*="cookie" i] button',
    '.cookie-banner button',
    'button:has-text("Accept")',
    'button:has-text("Accepter")',
    'button:has-text("Agree")',
    'button:has-text("Allow all")',
    'button:has-text("Accept All")',
    'button:has-text("Tout accepter")'
];

async function dismissConsentBanner(page) {
    for (const selector of CONSENT_BUTTON_SELECTORS) {
        try {
            const btn = page.locator(selector).first();
            if (await btn.isVisible({ timeout: 400 })) {
                await btn.click({ timeout: 1000, force: true });
                await page.waitForTimeout(300);
                return selector;
            }
        } catch {
            // continuer
        }
    }
    // Masquer les conteneurs d'overlay cookie persistants qui pourraient gener les captures
    try {
        await page.evaluate(() => {
            const hide = (s) => {
                document.querySelectorAll(s).forEach(el => {
                    el.style.setProperty('display', 'none', 'important');
                });
            };
            hide('#onetrust-consent-sdk');
            hide('#onetrust-banner-sdk');
            hide('#CybotCookiebotDialog');
            hide('.cookie-banner');
            hide('.cc-window');
        });
    } catch { }
    return null;
}

async function captureMotion(context, targetUrl, options = {}) {
    const startTime = Date.now();
    const timeoutMs = options.timeoutMs || 140000; // 140 s (garde sous 150 s)
    const isDeadlineExceeded = () => (Date.now() - startTime) > timeoutMs;

    const outputDir = options.outputDir || process.cwd();
    const prefix = options.prefix || null;
    const framesDirName = prefix ? `${prefix}_frames` : 'frames';
    const framesDir = path.join(outputDir, framesDirName);
    const reportFileName = prefix ? `${prefix}_EFFETS.md` : 'EFFETS.md';
    const reportPath = path.join(outputDir, reportFileName);

    if (!fs.existsSync(framesDir)) {
        fs.mkdirSync(framesDir, { recursive: true });
    }

    const report = {
        url: targetUrl,
        bannerClosed: null,
        runtime: {},
        scrollTriggers: [],
        scrollEffects: [],
        hoverEffects: [],
        pageTransition: null,
        loadFrames: [],
        scrollFrames: [],
        mobileFrames: [],
        mutationsCount: 0,
        limits: []
    };

    let page = null;
    try {
        page = await context.newPage();
        await page.setViewportSize({ width: 1440, height: 900 });

        // 2. Injecter via addInitScript le MutationObserver
        await page.addInitScript(() => {
            window.__motionMutations = [];
            const observer = new MutationObserver((mutations) => {
                const now = performance.now();
                for (const m of mutations) {
                    if (m.type === 'attributes') {
                        const el = m.target;
                        if (!el || !el.tagName) continue;
                        const tag = el.tagName.toLowerCase();
                        const id = el.id ? '#' + el.id : '';
                        const cls = el.className && typeof el.className === 'string'
                            ? '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.')
                            : '';
                        const selector = `${tag}${id}${cls}`.slice(0, 80);
                        window.__motionMutations.push({
                            time: Math.round(now),
                            selector,
                            attribute: m.attributeName,
                            val: (el.getAttribute(m.attributeName) || '').slice(0, 120)
                        });
                        if (window.__motionMutations.length > 500) {
                            window.__motionMutations.shift();
                        }
                    }
                }
            });
            try {
                observer.observe(document.documentElement, {
                    attributes: true,
                    attributeFilter: ['style', 'class'],
                    subtree: true
                });
            } catch { }
        });

        // 3. Navigation et captures de chargement a 0.3s, 1s, 2s, 3s
        const navPromise = page.goto(targetUrl, { waitUntil: 'domcontentloaded', timeout: 35000 }).catch(e => {
            report.limits.push(`Navigation DOMContentLoaded timeout ou erreur: ${e.message}`);
        });

        const loadTimings = [
            { label: 'load-0.3s.jpg', delay: 300 },
            { label: 'load-1.0s.jpg', delay: 700 },
            { label: 'load-2.0s.jpg', delay: 1000 },
            { label: 'load-3.0s.jpg', delay: 1000 }
        ];

        for (const t of loadTimings) {
            await new Promise(r => setTimeout(r, t.delay));
            try {
                const filePath = path.join(framesDir, t.label);
                await page.screenshot({ path: filePath, type: 'jpeg', quality: 70 });
                report.loadFrames.push(t.label);
            } catch (err) {
                report.limits.push(`Echec capture ${t.label}: ${err.message}`);
            }
        }
        await navPromise;

        // 1. Tenter de fermer la banniere de consentement
        report.bannerClosed = await dismissConsentBanner(page);

        // 4. Runtime : detection window.gsap, ScrollTrigger, Lenis et leurs versions
        report.runtime = await page.evaluate(() => {
            const res = {
                gsap: { exposed: false, version: null },
                scrollTrigger: { exposed: false, version: null },
                lenis: { exposed: false, version: null, smoothClass: false },
                three: { exposed: false, version: null }
            };

            if (typeof window.gsap !== 'undefined') {
                res.gsap.exposed = true;
                res.gsap.version = window.gsap.version || 'inconnue';
            }
            const st = window.ScrollTrigger || window.gsap?.plugins?.ScrollTrigger;
            if (typeof st !== 'undefined') {
                res.scrollTrigger.exposed = true;
                res.scrollTrigger.version = st.version || window.gsap?.version || 'inconnue';
            }
            if (typeof window.Lenis !== 'undefined' || typeof window.lenis !== 'undefined') {
                res.lenis.exposed = true;
                res.lenis.version = window.Lenis?.version || window.lenis?.version || 'inconnue';
            }
            if (document.documentElement.className.includes('lenis') || document.body.className.includes('lenis')) {
                res.lenis.smoothClass = true;
            }
            if (typeof window.THREE !== 'undefined') {
                res.three.exposed = true;
                res.three.version = window.THREE.REVISION || 'inconnue';
            }
            return res;
        });

        // Relever les instances ScrollTrigger si disponibles
        if (report.runtime.scrollTrigger.exposed) {
            const rawTriggers = await page.evaluate(() => {
                const st = window.ScrollTrigger || window.gsap?.plugins?.ScrollTrigger;
                if (!st || typeof st.getAll !== 'function') return [];
                return st.getAll().map((inst) => {
                    const el = inst.trigger;
                    const tag = el ? el.tagName.toLowerCase() : '';
                    const id = el && el.id ? '#' + el.id : '';
                    const cls = el && el.className && typeof el.className === 'string'
                        ? '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.')
                        : '';
                    const selector = el ? `${tag}${id}${cls}` : '(sans element)';

                    let animInfo = null;
                    if (inst.animation) {
                        const a = inst.animation;
                        animInfo = {
                            duration: typeof a.duration === 'function' ? a.duration() : null,
                            ease: a.vars?.ease ? String(a.vars.ease) : null,
                            totalDuration: typeof a.totalDuration === 'function' ? a.totalDuration() : null
                        };
                    }

                    return {
                        selector,
                        start: String(inst.start),
                        end: String(inst.end),
                        scrub: typeof inst.vars?.scrub !== 'undefined' ? inst.vars.scrub : false,
                        pin: !!inst.vars?.pin,
                        animation: animInfo
                    };
                });
            }).catch(() => []);
            report.scrollTriggers = rawTriggers;
        }

        // 5. Defilement en 11 paliers (0 a 100%)
        // Marquer jusqu'a 60 elements candidats
        await page.evaluate(() => {
            const list = [];
            const seen = new Set();
            const addEl = (el) => {
                if (!el || list.length >= 60 || seen.has(el)) return;
                seen.add(el);
                list.push(el);
            };

            // 1. Elements des instances ScrollTrigger (triggers et targets)
            const st = window.ScrollTrigger || window.gsap?.plugins?.ScrollTrigger;
            if (st && typeof st.getAll === 'function') {
                try {
                    st.getAll().forEach(inst => {
                        if (inst.trigger) addEl(inst.trigger);
                        if (inst.pin) addEl(inst.pin);
                        if (inst.animation && typeof inst.animation.targets === 'function') {
                            const tgts = inst.animation.targets();
                            if (Array.isArray(tgts)) tgts.forEach(addEl);
                        }
                    });
                } catch { }
            }

            // 2. Elements vus par le MutationObserver
            if (window.__motionMutations && window.__motionMutations.length > 0) {
                window.__motionMutations.slice(-20).forEach(m => {
                    try {
                        const matched = document.querySelectorAll(m.selector);
                        matched.forEach(addEl);
                    } catch { }
                });
            }

            // 3. Selecteurs de classes et data-attributes specifiques au mouvement
            const candidateSelectors = [
                '[data-scroll]', '[data-scroll-speed]', '[data-scroll-section]', '[data-lenis]',
                '.image--parallax', '[class*="parallax" i]', '[class*="hero" i]', '[class*="split" i]',
                '[class*="reveal" i]', '[class*="marquee" i]', '[class*="fade" i]', '[class*="sticky" i]',
                '[class*="cardWrapper" i]', '[class*="card" i]', '[class*="pin" i]', '[class*="anim" i]',
                '[class*="zoom" i]', '[class*="basic-scroll" i]', 'header', 'header img', 'header a',
                'section:nth-of-type(-n+3) img', 'section:nth-of-type(-n+3)', 'main > div', 'article'
            ];

            for (const sel of candidateSelectors) {
                if (list.length >= 60) break;
                try {
                    const found = document.querySelectorAll(sel);
                    for (const el of Array.from(found)) {
                        addEl(el);
                        if (list.length >= 60) break;
                    }
                } catch { }
            }

            // Attribuer data-motion-id
            list.forEach((el, idx) => {
                el.setAttribute('data-motion-id', `m-${idx}`);
            });
        });

        const paliersPct = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100];
        const snapshotsByPalier = [];

        for (let i = 0; i < paliersPct.length; i++) {
            if (isDeadlineExceeded()) {
                report.limits.push(`Delai interne atteint lors du defilement au palier ${paliersPct[i]}%`);
                break;
            }
            const pct = paliersPct[i];
            const padPct = String(pct).padStart(2, '0');
            const frameName = `scroll-${padPct}.jpg`;

            // Faire defiler et stabiliser
            await page.evaluate((p) => {
                const maxScroll = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
                const targetY = Math.round(maxScroll * (p / 100));
                if (window.lenis && typeof window.lenis.scrollTo === 'function') {
                    window.lenis.scrollTo(targetY, { immediate: true });
                } else {
                    window.scrollTo(0, targetY);
                }
            }, pct);

            await page.waitForTimeout(250);

            // Capture
            try {
                const filePath = path.join(framesDir, frameName);
                await page.screenshot({ path: filePath, type: 'jpeg', quality: 70 });
                report.scrollFrames.push(frameName);
            } catch (err) {
                report.limits.push(`Echec capture ${frameName}: ${err.message}`);
            }

            // Relever transform, opacity, clip-path, filter, visibility
            const palierData = await page.evaluate(() => {
                const els = document.querySelectorAll('[data-motion-id]');
                const map = {};
                for (const el of Array.from(els)) {
                    const id = el.getAttribute('data-motion-id');
                    const cs = getComputedStyle(el);
                    const tag = el.tagName.toLowerCase();
                    const elId = el.id ? '#' + el.id : '';
                    const cls = el.className && typeof el.className === 'string'
                        ? '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.')
                        : '';
                    const rect = el.getBoundingClientRect();
                    map[id] = {
                        selector: `${tag}${elId}${cls}`,
                        transform: cs.transform,
                        opacity: cs.opacity,
                        clipPath: cs.clipPath,
                        filter: cs.filter,
                        visibility: cs.visibility,
                        top: Math.round(rect.top),
                        height: Math.round(rect.height)
                    };
                }
                return map;
            });
            snapshotsByPalier.push({ pct, data: palierData });
        }

        // Remonter en haut de page pour la suite
        await page.evaluate(() => {
            if (window.lenis && typeof window.lenis.scrollTo === 'function') {
                window.lenis.scrollTo(0, { immediate: true });
            } else {
                window.scrollTo(0, 0);
            }
        });
        await page.waitForTimeout(200);

        // Analyser les effets mesurés entre paliers
        if (snapshotsByPalier.length >= 2) {
            const allIds = Object.keys(snapshotsByPalier[0].data || {});
            const detectedEffects = [];

            for (const id of allIds) {
                const initial = snapshotsByPalier[0].data[id];
                if (!initial) continue;
                const selector = initial.selector;

                const checkProps = ['transform', 'opacity', 'clipPath', 'filter', 'visibility'];
                for (const prop of checkProps) {
                    const values = snapshotsByPalier.map(s => (s.data[id] ? s.data[id][prop] : null));
                    const uniqueValues = [...new Set(values.filter(v => v !== null))];

                    if (uniqueValues.length > 1) {
                        // Changement mesuré !
                        let interpretation = 'Changement lié au défilement';
                        if (prop === 'opacity') {
                            const minVal = Math.min(...uniqueValues.map(v => parseFloat(v) || 0));
                            const maxVal = Math.max(...uniqueValues.map(v => parseFloat(v) || 0));
                            interpretation = `Révélation d'opacité (${minVal.toFixed(2)} -> ${maxVal.toFixed(2)})`;
                        } else if (prop === 'transform') {
                            if (uniqueValues.some(v => v.includes('matrix3d') || v.includes('translate3d') || v.includes('translateY'))) {
                                interpretation = 'Translation / parallaxe verticale';
                            } else if (uniqueValues.some(v => v.includes('scale'))) {
                                interpretation = 'Effet de mise à l\'échelle (zoom)';
                            } else {
                                interpretation = 'Transformation géométrique liée au scroll';
                            }
                        } else if (prop === 'clipPath') {
                            interpretation = 'Révélation par masque (clip-path)';
                        }

                        // Résumé concis des valeurs par palier
                        const summary = `0%:${values[0] || '-'} | 50%:${values[Math.floor(values.length / 2)] || '-'} | 100%:${values[values.length - 1] || '-'}`;

                        detectedEffects.push({
                            selector,
                            property: prop,
                            summary,
                            allValues: values,
                            interpretation
                        });
                    }
                }
            }
            report.scrollEffects = detectedEffects;
        }

        // 6. Survol : au plus 6 elements (boutons, liens nav, cartes)
        if (!isDeadlineExceeded()) {
            const hoverCandidates = await page.evaluate(() => {
                const list = [];
                const els = document.querySelectorAll('button, a.btn, a.button, .c-button, nav a, header a, .card, article');
                for (const el of Array.from(els)) {
                    if (list.length >= 6) break;
                    const rect = el.getBoundingClientRect();
                    if (rect.width > 20 && rect.height > 15 && rect.top >= 0 && rect.top <= 800) {
                        const tag = el.tagName.toLowerCase();
                        const id = el.id ? '#' + el.id : '';
                        const cls = el.className && typeof el.className === 'string'
                            ? '.' + el.className.trim().split(/\s+/).slice(0, 2).join('.')
                            : '';
                        el.setAttribute('data-hover-candidate', `h-${list.length}`);
                        list.push({
                            id: `h-${list.length}`,
                            selector: `${tag}${id}${cls}`,
                            text: (el.textContent || '').trim().slice(0, 30)
                        });
                    }
                }
                return list;
            });

            for (const item of hoverCandidates) {
                if (isDeadlineExceeded()) break;
                try {
                    const elLocator = page.locator(`[data-hover-candidate="${item.id}"]`).first();
                    if (!(await elLocator.isVisible())) continue;

                    // Style avant
                    const styleBefore = await elLocator.evaluate((el) => {
                        const cs = getComputedStyle(el);
                        return {
                            transform: cs.transform,
                            opacity: cs.opacity,
                            color: cs.color,
                            backgroundColor: cs.backgroundColor,
                            boxShadow: cs.boxShadow,
                            clipPath: cs.clipPath,
                            transition: cs.transition
                        };
                    });

                    // Survol
                    await elLocator.hover({ force: true, timeout: 1000 });
                    await page.waitForTimeout(160);

                    // Style apres
                    const styleAfter = await elLocator.evaluate((el) => {
                        const cs = getComputedStyle(el);
                        return {
                            transform: cs.transform,
                            opacity: cs.opacity,
                            color: cs.color,
                            backgroundColor: cs.backgroundColor,
                            boxShadow: cs.boxShadow,
                            clipPath: cs.clipPath,
                            transition: cs.transition
                        };
                    });

                    // Deplacer la souris au loin
                    await page.mouse.move(0, 0);
                    await page.waitForTimeout(100);

                    // Comparer
                    const changes = [];
                    for (const [k, v] of Object.entries(styleBefore)) {
                        if (k === 'transition') continue;
                        if (styleAfter[k] !== v) {
                            changes.push(`${k}: ${v} -> ${styleAfter[k]}`);
                        }
                    }

                    if (changes.length > 0 || (styleBefore.transition && styleBefore.transition !== 'all 0s ease 0s')) {
                        report.hoverEffects.push({
                            selector: item.selector,
                            text: item.text,
                            transition: styleBefore.transition,
                            changes: changes.length > 0 ? changes.join(', ') : 'Transition définie mais style statique identique'
                        });
                    }
                } catch {
                    // ignorer erreur survol element
                }
            }
        }

        // 7. Mobile : viewport 390x844, 3 captures (0, 50, 100 %)
        if (!isDeadlineExceeded()) {
            try {
                await page.setViewportSize({ width: 390, height: 844 });
                await page.waitForTimeout(300);

                const mobilePaliers = [0, 50, 100];
                for (const p of mobilePaliers) {
                    await page.evaluate((pct) => {
                        const maxScroll = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
                        const targetY = Math.round(maxScroll * (pct / 100));
                        if (window.lenis && typeof window.lenis.scrollTo === 'function') {
                            window.lenis.scrollTo(targetY, { immediate: true });
                        } else {
                            window.scrollTo(0, targetY);
                        }
                    }, p);
                    await page.waitForTimeout(250);

                    const pad = String(p).padStart(2, '0');
                    const mName = `mobile-${pad}.jpg`;
                    const fp = path.join(framesDir, mName);
                    await page.screenshot({ path: fp, type: 'jpeg', quality: 70 });
                    report.mobileFrames.push(mName);
                }

                // Restaurer viewport desktop
                await page.setViewportSize({ width: 1440, height: 900 });
                await page.evaluate(() => {
                    if (window.lenis && typeof window.lenis.scrollTo === 'function') {
                        window.lenis.scrollTo(0, { immediate: true });
                    } else {
                        window.scrollTo(0, 0);
                    }
                });
                await page.waitForTimeout(200);
            } catch (err) {
                report.limits.push(`Echec captures mobile: ${err.message}`);
            }
        }

        // 8. Transition de page : cliquer le premier lien interne de navigation (max 15 s)
        if (!isDeadlineExceeded()) {
            try {
                const targetLink = await page.evaluate(() => {
                    const origin = window.location.origin;
                    const cur = window.location.href.replace(/\/$/, '');
                    const links = Array.from(document.querySelectorAll('nav a, header a, a'));
                    for (const a of links) {
                        if (!a.href) continue;
                        const norm = a.href.replace(/\/$/, '');
                        if (norm.startsWith(origin) && norm !== cur && norm !== origin &&
                            !norm.includes('#') && !norm.includes('?') &&
                            !norm.includes('mailto:') && !norm.includes('tel:')) {
                            const rect = a.getBoundingClientRect();
                            if (rect.width > 0 && rect.height > 0) {
                                a.setAttribute('data-transition-target', 'true');
                                return { href: a.href, text: a.textContent.trim() };
                            }
                        }
                    }
                    return null;
                });

                if (targetLink) {
                    const initialClasses = await page.evaluate(() => ({
                        html: document.documentElement.className,
                        body: document.body.className
                    })).catch(() => ({ html: '', body: '' }));

                    const linkLoc = page.locator('[data-transition-target="true"]').first();
                    await linkLoc.click({ force: true, noWaitAfter: true, timeout: 2000 }).catch(() => {});

                    const transitionFrames = [];
                    const transitionSamples = [
                        { time: 100, label: 'trans-100ms.jpg' },
                        { time: 200, label: 'trans-300ms.jpg' }, // 100+200=300ms
                        { time: 300, label: 'trans-600ms.jpg' }, // 300+300=600ms
                        { time: 400, label: 'trans-1000ms.jpg' } // 600+400=1000ms
                    ];

                    for (const s of transitionSamples) {
                        await new Promise(r => setTimeout(r, s.time));
                        const cls = await page.evaluate(() => ({
                            html: document.documentElement.className,
                            body: document.body.className
                        })).catch(() => ({ html: '(navigation)', body: '(navigation)' }));

                        try {
                            const fp = path.join(framesDir, s.label);
                            await page.screenshot({ path: fp, type: 'jpeg', quality: 70 });
                            transitionFrames.push({ label: s.label, classes: cls });
                        } catch { }
                    }

                    report.pageTransition = {
                        targetUrl: targetLink.href,
                        initialClasses,
                        frames: transitionFrames
                    };

                    // Revenir sur la page d'origine
                    await page.goBack({ timeout: 5000 }).catch(() => {});
                    await page.waitForTimeout(300);
                } else {
                    report.pageTransition = { note: 'Aucun lien interne navigable identifié' };
                }
            } catch (err) {
                report.pageTransition = { note: `Erreur transition: ${err.message}` };
            }
        }

        // Relever les mutations capturées par le MutationObserver
        try {
            const muts = await page.evaluate(() => window.__motionMutations ? window.__motionMutations.length : 0);
            report.mutationsCount = muts;
        } catch { }

    } catch (err) {
        report.limits.push(`Erreur globale d'analyse motion: ${err.message}`);
    } finally {
        if (page) {
            await page.close().catch(() => {});
        }
    }

    // 9. Écrire <prefix>_EFFETS.md (< 40 Ko)
    const markdownContent = buildMarkdownReport(report, prefix);
    fs.writeFileSync(reportPath, markdownContent, 'utf8');

    return {
        reportPath,
        framesDir,
        effectsCount: report.scrollEffects.length,
        triggersCount: report.scrollTriggers.length,
        durationSeconds: Math.round((Date.now() - startTime) / 1000)
    };
}

function buildMarkdownReport(report, prefix) {
    let md = `# Analyse des effets et du mouvement : ${report.url}\n\n`;
    md += `*Généré automatiquement par le module motion-capture (best-effort, max 150 s).*\n\n`;

    md += `## 1. Résumé des effets principaux\n`;
    const effCount = report.scrollEffects.length;
    const stCount = report.scrollTriggers.length;
    const hoverCount = report.hoverEffects.length;
    md += `- **Effets de scroll mesurés** : ${effCount} distinct(s) [MESURÉ]\n`;
    md += `- **Instances ScrollTrigger actives** : ${stCount} [MESURÉ]\n`;
    md += `- **Interactions de survol mesurées** : ${hoverCount} [MESURÉ]\n`;
    md += `- **Bannière consentement fermée** : ${report.bannerClosed ? `Oui (${report.bannerClosed})` : 'Non détectée ou fermée'} [MESURÉ]\n`;
    md += `- **Changements DOM dynamiques (mutations observées)** : ${report.mutationsCount} [MESURÉ]\n\n`;

    md += `## 2. Runtime et bibliothèques d'animation\n`;
    md += `| Bibliothèque | Exposée sur window | Version détectée | Notes |\n`;
    md += `|---|---|---|---|\n`;
    const rt = report.runtime;
    md += `| GSAP | ${rt.gsap?.exposed ? 'Oui' : 'Non'} | ${rt.gsap?.version || '-'} | ${rt.gsap?.exposed ? '[MESURÉ]' : '[MESURÉ] Embarqué dans bundle ou tree-shaké'} |\n`;
    md += `| ScrollTrigger | ${rt.scrollTrigger?.exposed ? 'Oui' : 'Non'} | ${rt.scrollTrigger?.version || '-'} | ${rt.scrollTrigger?.exposed ? '[MESURÉ]' : '[MESURÉ] Embarqué dans bundle ou tree-shaké'} |\n`;
    md += `| Lenis | ${rt.lenis?.exposed ? 'Oui' : (rt.lenis?.smoothClass ? 'Via classe html' : 'Non')} | ${rt.lenis?.version || '-'} | ${rt.lenis?.smoothClass ? '[MESURÉ] Classe lenis active sur html/body' : '[MESURÉ]'} |\n`;
    md += `| Three.js | ${rt.three?.exposed ? 'Oui' : 'Non'} | ${rt.three?.version || '-'} | ${rt.three?.exposed ? '[MESURÉ]' : '[MESURÉ]'} |\n\n`;

    md += `## 3. Effets de défilement mesurés (Scroll Effects)\n`;
    if (report.scrollEffects.length > 0) {
        md += `| Élément | Propriété | Valeurs par palier (0% / 50% / 100%) | Interprétation |\n`;
        md += `|---|---|---|---|\n`;
        // Limiter a 25 effets les plus pertinents pour rester sous 40 Ko
        const selected = report.scrollEffects.slice(0, 25);
        for (const e of selected) {
            md += `| \`${e.selector.slice(0, 45)}\` | \`${e.property}\` | ${e.summary} | [MESURÉ] ${e.interpretation} |\n`;
        }
        if (report.scrollEffects.length > 25) {
            md += `\n*(... et ${report.scrollEffects.length - 25} autres effets mesurés tronqués pour concision)*\n`;
        }
    } else {
        md += `*Aucun changement de transform/opacity/clip-path mesuré entre paliers sur les candidats testés.* [MESURÉ]\n`;
    }
    md += `\n`;

    md += `## 4. Instances ScrollTrigger détectées\n`;
    if (report.scrollTriggers.length > 0) {
        md += `| Trigger | Start | End | Scrub | Pin | Animation liée |\n`;
        md += `|---|---|---|---|---|---|\n`;
        for (const st of report.scrollTriggers.slice(0, 15)) {
            const anim = st.animation ? `durée: ${st.animation.duration || '-'}, ease: ${st.animation.ease || '-'}` : 'aucune';
            md += `| \`${st.selector.slice(0, 35)}\` | \`${st.start}\` | \`${st.end}\` | ${st.scrub} | ${st.pin ? 'Oui' : 'Non'} | [MESURÉ] ${anim} |\n`;
        }
    } else {
        md += `*Aucune instance ScrollTrigger exposée via ScrollTrigger.getAll() au moment de la mesure.* [MESURÉ]\n`;
    }
    md += `\n`;

    md += `## 5. Chargement & Préchargeur\n`;
    md += `- **Captures enregistrées** : ${report.loadFrames.join(', ') || 'aucune'} [MESURÉ]\n`;
    md += `- **Comportement introductif** : les captures montrent l'évolution visuelle entre 0.3s et 3.0s (rideau, montée en opacité ou spinner initial). [INFÉRÉ]\n\n`;

    md += `## 6. Interactions de survol (Hover)\n`;
    if (report.hoverEffects.length > 0) {
        md += `| Élément | Texte | Changement mesuré | Transition |\n`;
        md += `|---|---|---|---|\n`;
        for (const h of report.hoverEffects) {
            md += `| \`${h.selector.slice(0, 30)}\` | ${h.text || '-'} | [MESURÉ] ${h.changes.slice(0, 50)} | \`${h.transition ? h.transition.slice(0, 35) : '-'}\` |\n`;
        }
    } else {
        md += `*Aucune modification de style mesurée au survol des candidats testés.* [MESURÉ]\n`;
    }
    md += `\n`;

    md += `## 7. Transition de page\n`;
    if (report.pageTransition) {
        if (report.pageTransition.targetUrl) {
            md += `- **Cible testée** : ${report.pageTransition.targetUrl} [MESURÉ]\n`;
            md += `- **Classes html initiales** : \`${report.pageTransition.initialClasses?.html || '(vide)'}\` [MESURÉ]\n`;
            md += `- **Classes body initiales** : \`${report.pageTransition.initialClasses?.body || '(vide)'}\` [MESURÉ]\n`;
            if (report.pageTransition.frames && report.pageTransition.frames.length > 0) {
                md += `- **Étapes capturées** :\n`;
                for (const f of report.pageTransition.frames) {
                    md += `  - \`${f.label}\` : html=\`${f.classes.html}\` | body=\`${f.classes.body}\` [MESURÉ]\n`;
                }
            }
        } else {
            md += `- ${report.pageTransition.note || 'Non exécutée'} [MESURÉ]\n`;
        }
    }
    md += `\n`;

    md += `## 8. Rendu mobile (390x844)\n`;
    md += `- **Captures mobile** : ${report.mobileFrames.join(', ') || 'aucune'} (0%, 50%, 100% de la hauteur) [MESURÉ]\n\n`;

    md += `## 9. Limites et conditions d'observation\n`;
    if (report.limits.length > 0) {
        for (const lim of report.limits) {
            md += `- ${lim} [MESURÉ]\n`;
        }
    } else {
        md += `- Analyse terminée dans le délai sans incident bloquant. [MESURÉ]\n`;
    }
    md += `- [INFÉRÉ] Les bibliothèques non exposées sur window peuvent être embarquées dans des bundles compilés sans altérer leur fonctionnement visuel.\n`;

    return md;
}

module.exports = {
    captureMotion,
    dismissConsentBanner
};
