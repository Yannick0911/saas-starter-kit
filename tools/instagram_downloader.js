const fs = require('fs');
const path = require('path');
const https = require('https');

const args = process.argv;
const PROFILE_URL = args[2];

if (!PROFILE_URL || !PROFILE_URL.includes('instagram.com')) {
    console.error("Erreur : fournir un lien de profil Instagram valide.");
    console.error("Exemple : node instagram_downloader.js https://instagram.com/nomducompte");
    process.exit(1);
}

// Bug corrige : la regex cherchait le caractere litteral '$' (\/\$/)
// au lieu de la fin de chaine (\/$/).
const urlParts = PROFILE_URL.replace(/\/$/, '').split('/');
const username = urlParts[urlParts.length - 1].split('?')[0];

function httpGetJson(url) {
    return new Promise((resolve, reject) => {
        https.get(url, { headers: { 'User-Agent': 'Mozilla/5.0' } }, (res) => {
            if (res.statusCode !== 200) {
                reject(new Error(`HTTP_STATUS_${res.statusCode}`));
                return;
            }
            let data = '';
            res.on('data', (chunk) => data += chunk);
            res.on('end', () => {
                try {
                    resolve(JSON.parse(data));
                } catch (e) {
                    reject(new Error('REPONSE_NON_JSON'));
                }
            });
        }).on('error', (e) => reject(new Error(`RESEAU_${e.message}`)));
    });
}

function downloadAsset(url, destPath) {
    return new Promise((resolve, reject) => {
        https.get(url, (response) => {
            if (response.statusCode === 200) {
                const file = fs.createWriteStream(destPath);
                response.pipe(file);
                file.on('finish', () => { file.close(); resolve(); });
            } else {
                reject(new Error(`Statut HTTP : ${response.statusCode}`));
            }
        }).on('error', reject);
    });
}

async function fetchMediaLinks(user) {
    // Bug corrige : il manquait le '$' devant {encodeURIComponent(...)}
    // (aucune interpolation n'avait lieu), le format /get?url= d'AllOrigins,
    // et le '/' entre le domaine miroir et le nom d'utilisateur.
    const targetUrl = `https://igram.world/${user}`;
    const proxyUrl = `https://api.allorigins.win/get?url=${encodeURIComponent(targetUrl)}`;

    const wrapper = await httpGetJson(proxyUrl);
    if (!wrapper || typeof wrapper.contents !== 'string') {
        throw new Error('FORMAT_PROXY_INATTENDU');
    }
    try {
        return JSON.parse(wrapper.contents);
    } catch (e) {
        throw new Error('MIROIR_REPONSE_NON_JSON');
    }
}

// Messages clairs par type d'echec — objectif : quand ca casse dans
// quelques mois (le miroir tiers change/ferme, chose attendue et
// acceptee), le diagnostic est immediat au lieu d'un plantage muet.
function explainFailure(err, username) {
    const msg = err.message || String(err);
    console.error(`\nExtraction Instagram echouee pour @${username}.`);
    if (msg.startsWith('RESEAU_')) {
        console.error("Cause probable : pas de connexion, ou le service allorigins.win est down.");
    } else if (msg.startsWith('HTTP_STATUS_')) {
        console.error(`Cause probable : le proxy ou le miroir a repondu ${msg.replace('HTTP_STATUS_', '')} — le service tiers a peut-etre change son URL ou son format.`);
    } else if (msg === 'FORMAT_PROXY_INATTENDU' || msg === 'MIROIR_REPONSE_NON_JSON' || msg === 'REPONSE_NON_JSON') {
        console.error("Cause probable : le miroir igram.world (non officiel) a change de format ou n'existe plus sous ce nom.");
    } else {
        console.error(`Detail : ${msg}`);
    }
    console.error("Ce script depend d'un miroir tiers non officiel, donc une casse periodique est normale, pas un bug a chercher longtemps.");
    console.error("Solution de secours fiable si ca persiste : l'API Instagram Graph officielle (compte Business/Creator du client, autorisation via Meta for Developers) — plus robuste mais demande une configuration cote client.");
    console.error("Alternative immediate : demander les photos/videos directement au client (WeTransfer, Drive), toujours plus rapide qu'un debug de miroir tiers.");
}

(async () => {
    const folderName = `image-insta-${username}`;
    const outputDir = path.join(process.cwd(), folderName);
    if (!fs.existsSync(outputDir)) fs.mkdirSync(outputDir, { recursive: true });

    console.log(`\nDossier cible : ${outputDir}`);
    console.log(`Extraction pour le compte public de @${username}...`);

    try {
        const result = await fetchMediaLinks(username);
        let links = [];

        if (result && result.items && result.items.length > 0) {
            result.items.forEach(item => {
                if (item.video_versions && item.video_versions.length > 0) {
                    const videoUrl = Array.isArray(item.video_versions) ? item.video_versions[0].url : item.video_versions.url;
                    if (videoUrl) links.push({ src: videoUrl, isVideo: true });
                } else if (item.image_versions2 && item.image_versions2.candidates) {
                    const imgUrl = item.image_versions2.candidates[0].url;
                    if (imgUrl) links.push({ src: imgUrl, isVideo: false });
                }
            });
        }

        const assetsToDownload = links.slice(0, 20);
        if (assetsToDownload.length === 0) {
            throw new Error("AUCUN_MEDIA_TROUVE");
        }

        console.log(`${assetsToDownload.length} medias detectes. Telechargement...`);
        let count = 1;
        let echecsTelechargement = 0;
        for (const asset of assetsToDownload) {
            try {
                const extension = asset.isVideo ? '.mp4' : '.jpg';
                const finalPath = path.join(outputDir, `asset_${count.toString().padStart(2, '0')}${extension}`);
                await downloadAsset(asset.src, finalPath);
                console.log(`  [${count}/${assetsToDownload.length}] OK : ${path.basename(finalPath)}`);
            } catch (err) {
                echecsTelechargement++;
                console.log(`  [${count}/${assetsToDownload.length}] echec individuel (ignore, on continue)`);
            }
            count++;
        }

        console.log(`\nTermine. ${assetsToDownload.length - echecsTelechargement}/${assetsToDownload.length} assets dans ./${folderName}/`);
        if (echecsTelechargement > 0) {
            console.log(`Attention : ${echecsTelechargement} fichier(s) individuel(s) n'ont pas pu etre telecharges (lien expire cote CDN Instagram, frequent).`);
        }

    } catch (error) {
        if (error.message === 'AUCUN_MEDIA_TROUVE') {
            console.error(`\nAucun media public trouve pour @${username}.`);
            console.error("Verifie que le compte est bien public et que le nom d'utilisateur est exact.");
        } else {
            explainFailure(error, username);
        }
        // Sortie non-bloquante pour le pipeline appelant (init-project.sh) :
        // code 2 = echec Instagram specifiquement, distinct d'un vrai crash (1),
        // pour que le script parent puisse continuer le reste de
        // l'initialisation sans planter dessus.
        process.exit(2);
    }
})();
