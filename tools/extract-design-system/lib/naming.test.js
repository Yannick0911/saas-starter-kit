const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { slugFromUrl, resolveOutputDir } = require('./naming');

test('slugFromUrl : sous-domaine, protocole https et slash final', () => {
    assert.strictEqual(slugFromUrl('https://ui.aceternity.com/'), 'ui-aceternity-com');
});

test('slugFromUrl : retire www. et fusionne le chemin', () => {
    assert.strictEqual(slugFromUrl('https://www.bocuse.fr/fr/'), 'bocuse-fr-fr');
});

test('slugFromUrl : http et www. sans slash final', () => {
    assert.strictEqual(slugFromUrl('http://www.patheo.fr'), 'patheo-fr');
});

test('slugFromUrl : minuscules, sans ? = _', () => {
    const slug = slugFromUrl('https://Exemple.COM/Page_Deux/?x=1');
    assert.strictEqual(slug, 'exemple-com-pagedeux-x1');
    assert.match(slug, /^[a-z0-9-]+$/);
});

test('slugFromUrl : pas de tirets multiples ni en debut/fin', () => {
    assert.strictEqual(slugFromUrl('https://a..b//c/'), 'a-b-c');
});

test('resolveOutputDir : dossier libre, aucun suffixe et rien de cree', () => {
    const base = fs.mkdtempSync(path.join(os.tmpdir(), 'naming-'));
    try {
        const dir = resolveOutputDir(base, 'site-com', '2026-09-25');
        assert.strictEqual(dir, path.join(base, 'site-com_2026-09-25'));
        assert.deepStrictEqual(fs.readdirSync(base), []);
    } finally {
        fs.rmSync(base, { recursive: true });
    }
});

test('resolveOutputDir : dossier deja existant, suffixe -2', () => {
    const base = fs.mkdtempSync(path.join(os.tmpdir(), 'naming-'));
    try {
        fs.mkdirSync(path.join(base, 'site-com_2026-09-25'));
        assert.strictEqual(
            resolveOutputDir(base, 'site-com', '2026-09-25'),
            path.join(base, 'site-com_2026-09-25-2')
        );
    } finally {
        fs.rmSync(base, { recursive: true });
    }
});

test('resolveOutputDir : -2 existe aussi, suffixe -3', () => {
    const base = fs.mkdtempSync(path.join(os.tmpdir(), 'naming-'));
    try {
        fs.mkdirSync(path.join(base, 'site-com_2026-09-25'));
        fs.mkdirSync(path.join(base, 'site-com_2026-09-25-2'));
        assert.strictEqual(
            resolveOutputDir(base, 'site-com', '2026-09-25'),
            path.join(base, 'site-com_2026-09-25-3')
        );
    } finally {
        fs.rmSync(base, { recursive: true });
    }
});
