const fs = require('fs');
const path = require('path');

function slugFromUrl(url) {
    return url
        .toLowerCase()
        .replace(/^https?:\/\//, '')
        .replace(/^www\./, '')
        .replace(/\/$/, '')
        .replace(/[./]/g, '-')
        .replace(/[^a-z0-9-]/g, '')
        .replace(/-+/g, '-')
        .replace(/^-|-$/g, '');
}

// Ne cree ni ne supprime rien : renvoie seulement le premier chemin libre.
function resolveOutputDir(baseDir, slug, dateStr) {
    const first = path.join(baseDir, `${slug}_${dateStr}`);
    let candidate = first;
    for (let n = 2; fs.existsSync(candidate); n++) candidate = `${first}-${n}`;
    return candidate;
}

module.exports = { slugFromUrl, resolveOutputDir };
