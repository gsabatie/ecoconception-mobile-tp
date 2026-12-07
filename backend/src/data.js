// Données du TP : générées par des fonctions pures de l'id, identiques à chaque démarrage.

export const TASK_COUNT = 120;
export const USER_COUNT = 12;
export const IMAGE_COUNT = 30;

const STATUSES = ['TO_DO', 'DOING', 'DONE'];

const NAMES = [
  'Alice Martin', 'Bruno Petit', 'Chloé Durand', 'David Leroy', 'Emma Moreau', 'Farid Benali',
  'Gaëlle Simon', 'Hugo Laurent', 'Inès Michel', 'Julien Garcia', 'Karima Haddad', 'Louis Roux',
];

const COLORS = [
  '#E57373', '#64B5F6', '#81C784', '#FFB74D', '#BA68C8', '#4DB6AC',
  '#F06292', '#7986CB', '#AED581', '#FF8A65', '#9575CD', '#4FC3F7',
];

const VERBS = ['Préparer', 'Relire', 'Mesurer', 'Optimiser', 'Documenter', 'Tester', 'Livrer', 'Planifier'];
const OBJECTS = [
  'le parcours de connexion', 'la page d\'accueil', 'le cache des images', 'la synchronisation',
  'les notifications', 'le tableau de bord', 'l\'export PDF', 'la recherche', 'le profil utilisateur',
  'la carte interactive', 'le module de paiement', 'les paramètres',
];

const LOREM = (
  'lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ut labore ' +
  'et dolore magna aliqua ut enim ad minim veniam quis nostrud exercitation ullamco laboris nisi ut ' +
  'aliquip ex ea commodo consequat duis aute irure dolor in reprehenderit in voluptate velit esse cillum ' +
  'dolore eu fugiat nulla pariatur excepteur sint occaecat cupidatat non proident sunt in culpa qui ' +
  'officia deserunt mollit anim id est laborum'
).split(' ');

const DESCRIPTION_BYTES = 4096;

// Générateur pseudo-aléatoire déterministe (mulberry32).
export function prng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function description(id) {
  const next = prng(id * 7919);
  const words = [];
  let length = 0;
  while (length < DESCRIPTION_BYTES) {
    const word = LOREM[Math.floor(next() * LOREM.length)];
    words.push(word);
    length += word.length + 1;
  }
  const text = words.join(' ');
  return text.charAt(0).toUpperCase() + text.slice(1) + '.';
}

function task(id) {
  return {
    id,
    title: `${VERBS[id % VERBS.length]} ${OBJECTS[(id * 7) % OBJECTS.length]} (n° ${id})`,
    status: STATUSES[id % STATUSES.length],
    authorId: ((id * 5) % USER_COUNT) + 1,
    description: description(id),
    imageId: ((id - 1) % IMAGE_COUNT) + 1,
    createdAt: new Date(Date.UTC(2026, 0, 1) + id * 2 * 86_400_000).toISOString(),
  };
}

export const TASKS = Array.from({ length: TASK_COUNT }, (_, i) => task(i + 1));

export const USERS = Array.from({ length: USER_COUNT }, (_, i) => ({
  id: i + 1,
  name: NAMES[i],
  avatarColor: COLORS[i],
}));

export function findTask(id) {
  return TASKS.find((t) => t.id === id);
}

export function findUser(id) {
  return USERS.find((u) => u.id === id);
}
