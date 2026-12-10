// Phase 4 : jeu de lancer de cubes dans des caisses
// On lance les cubes de la phase 3 (corps rigides) par-dessus des murs pour les faire tomber dans des caisses.
// À chaque pas physique :
//   1. intégration de tous les corps rigides (phase 3)
//   2. phase élargie : octree + sphères englobantes -> paires candidates
//   3. phase restreinte : boîte-boîte (axe séparateur) et boîte-plan (sol) -> contacts
//   4. résolution : impulsions (rebond + frottement), puis correction des pénétrations
// L'affichage (scène, HUD, menu) est dans Affichage.pde, les niveaux dans Niveaux.pde.

//  Paramètres physiques
final float GRAVITE = 320;                   // px/s², vers le bas (y positif vers le bas)
final float MASSE = 2;
final float DEMI_COTE = 40;                  // cubes de 80 px de côté
final float IMPULSION_MAX = 1100;            // à 100 % de puissance, le centre de masse part à J / m = 550 px/s
final float FRACTION_COIN = 0.35;            // part de l'impulsion appliquée au coin choisi, le reste au centre de masse

//  Pas de temps
final float DT_PHYSIQUE = 1.0 / 240.0;       // pas fixe de l'intégrateur (plusieurs pas par image)
final float DT_MAX = 1.0 / 30.0;             // une image trop longue est limitée

//  Jeu
final float LONGUEUR_APERCU = 260;           // px : la prévisualisation ne montre que le début de la trajectoire
final float LIMITE_ARENE = 1300;             // un cube qui sort de cette zone est retiré
final Vecteur3D CENTRE_OCTREE = new Vecteur3D(0, -300, -450);
final float DEMI_COTE_OCTREE = 600;          // la racine de l'octree couvre toute l'arène (agrandie si un cube en sort)

//  Réglages du tir (pas de 1)
final int DIRECTION_MIN = -90, DIRECTION_MAX = 90;   // 0 = tout droit (vers -z), positif = vers la droite
final int ANGLE_MIN = 5, ANGLE_MAX = 85;
final int PUISSANCE_MIN = 10, PUISSANCE_MAX = 100;

//  Points d'application, dans le repère local du cube (y vers le bas, z vers le tireur)
final String[] NOMS_POINTS = { "centre de masse", "coin haut-gauche", "coin haut-droit", "coin bas-gauche", "coin bas-droit" };
Vecteur3D[] pointsLocaux;

//  États
final int MENU = 0;
final int JEU = 1;
final int BILAN = 2;
int etat = MENU;

//  Niveau en cours (les niveaux sont décrits dans Niveaux.pde)
final int NB_NIVEAUX = 2;
int numeroNiveau = 1;
Niveau niveau;
int projectilesRestants;
int score;
int[] meilleursScores = new int[NB_NIVEAUX + 1];
float tempsDepuisDernierLancer;

//  Monde physique
ArrayList<Boite> boites = new ArrayList<Boite>();              // tout ce qui est simulé : parois, murs et cubes lancés
ArrayList<Projectile> projectiles = new ArrayList<Projectile>();
Plan sol;
OcTree octree;
CollisionData data = new CollisionData();
DetecteurCollision detecteur = new DetecteurCollision();
ResolveurContact resolveur = new ResolveurContact();
int statTests, statPaires, statContacts;                       // dernier pas : affichés dans le HUD

//  Tir
Boite cubeEnAttente;                         // cube posé sur le pas de tir, pas encore simulé
boolean zoneDeTirLibre;
Projectile dernier;                          // dernier cube lancé : on suit ses traces, son centre de masse et ses axes
int angleDirection = 0;
int angleElevation = 45;
int puissance = 60;
int pointChoisi = 1;
Vecteur3D impulsionAngulaire = new Vecteur3D(0, 0, 0);
ArrayList<Vecteur3D> traceCentre = new ArrayList<Vecteur3D>();
ArrayList<Vecteur3D> tracePoint = new ArrayList<Vecteur3D>();

//  Touches maintenues : un premier appui avance de 1, puis la valeur défile
final int NB_REGLAGES = 6;                   // gauche, droite, haut, bas, plus, moins
boolean[] reglageTenu = new boolean[NB_REGLAGES];
float[] dureeTenue = new float[NB_REGLAGES];
float[] cumulReglage = new float[NB_REGLAGES];
final float DELAI_DEFILEMENT = 0.35;         // s avant que la valeur se mette à défiler
final float VITESSE_DEFILEMENT = 30;         // pas par seconde

int dernierTemps;
float tempsAccumule;


void setup() {
  size(1280, 720, P3D);

  TestVecteur3D testsVecteur = new TestVecteur3D();
  TestMatrices testsMatrices = new TestMatrices();
  boolean reussiteTests = testsVecteur.runTests();
  reussiteTests = testsMatrices.runTests() && reussiteTests;
  if (!reussiteTests) {
    println("ERREUR : Un ou plusieurs tests ont échoué. Arrêt du moteur.");
    exit();
    return;
  }

  pointsLocaux = new Vecteur3D[] {
    new Vecteur3D(0, 0, 0),
    new Vecteur3D(-DEMI_COTE, -DEMI_COTE, DEMI_COTE),
    new Vecteur3D( DEMI_COTE, -DEMI_COTE, DEMI_COTE),
    new Vecteur3D(-DEMI_COTE,  DEMI_COTE, DEMI_COTE),
    new Vecteur3D( DEMI_COTE,  DEMI_COTE, DEMI_COTE)
  };

  sol = new Plan(new Vecteur3D(0, 0, 0), new Vecteur3D(0, -1, 0));     // normale vers le haut (y négatif)
  data.restitution = 0.4;
  data.frottement = 0.5;

  sphereDetail(12);
  reinitialiserCamera();
  dernierTemps = millis();
}


//  Niveau

void demarrerNiveau(int numero) {
  numeroNiveau = numero;
  niveau = creerNiveau(numero);

  boites.clear();
  projectiles.clear();
  textesFlottants.clear();
  boites.addAll(niveau.elementsFixes());

  projectilesRestants = niveau.nbProjectiles;
  score = 0;
  dernier = null;
  traceCentre.clear();
  tracePoint.clear();
  impulsionAngulaire = new Vecteur3D(0, 0, 0);
  tempsDepuisDernierLancer = 0;
  tempsAccumule = 0;

  cubeEnAttente = creerCubeEnAttente();
  zoneDeTirLibre = true;
  genererContacts(true);                     // l'octree est prêt dès la première image
  reinitialiserCamera();
  etat = JEU;
}

Boite creerCubeEnAttente() {
  Boite cube = new Boite(MASSE, new Vecteur3D(DEMI_COTE, DEMI_COTE, DEMI_COTE), new Vecteur3D(0, -DEMI_COTE - 0.5, 0));
  cube.corps.acceleration = new Vecteur3D(0, GRAVITE, 0);
  orienterCubeEnAttente(cube);
  return cube;
}

// La face poussée (z local +) est tournée vers le tireur, quelle que soit la direction choisie
void orienterCubeEnAttente(Boite cube) {
  cube.corps.orientation = new Quaternion().setAxeAngle(new Vecteur3D(0, 1, 0), -radians(angleDirection));
  cube.corps.calculerDonneesDerivees();
}

// Cap horizontal du tir : 0° = vers le fond (-z), 90° = vers la droite (+x)
Vecteur3D directionHorizontale() {
  float cap = radians(angleDirection);
  return new Vecteur3D(sin(cap), 0, -cos(cap));
}

Vecteur3D directionLancer() {
  float elevation = radians(angleElevation);
  return directionHorizontale().multiplier(cos(elevation)).ajouter(new Vecteur3D(0, -sin(elevation), 0));
}

// Vitesse initiale du centre de masse : v0 = J / m (le partage coin / centre ne change pas la translation)
Vecteur3D vitesseInitiale() {
  return directionLancer().multiplier(IMPULSION_MAX * puissance / 100.0 / MASSE);
}


//  Tir

void lancer() {
  if (projectilesRestants <= 0 || cubeEnAttente == null || !zoneDeTirLibre) {
    return;
  }

  Boite cube = cubeEnAttente;
  Vecteur3D impulsion = directionLancer().multiplier(IMPULSION_MAX * puissance / 100.0);
  Vecteur3D impulsionCoin = impulsion.multiplier(FRACTION_COIN);
  Vecteur3D pointMonde = cube.corps.pointLocalVersMonde(pointsLocaux[pointChoisi]);

  // Même partage qu'à la phase 3 : 35 % de l'impulsion au point choisi, le reste au centre de masse.
  // L'impulsion au coin crée la rotation : delta w = J^-1 (r x J)
  impulsionAngulaire = pointMonde.soustraire(cube.corps.position).produitVectoriel(impulsionCoin);
  cube.corps.ajouterImpulsionAuPoint(impulsion.soustraire(impulsionCoin), cube.corps.position);
  cube.corps.ajouterImpulsionAuPoint(impulsionCoin, pointMonde);

  dernier = new Projectile(cube, pointChoisi);
  projectiles.add(dernier);
  boites.add(cube);

  traceCentre.clear();
  tracePoint.clear();
  traceCentre.add(cube.corps.position);
  tracePoint.add(pointMonde);

  projectilesRestants--;
  tempsDepuisDernierLancer = 0;
  cubeEnAttente = (projectilesRestants > 0) ? creerCubeEnAttente() : null;
  zoneDeTirLibre = false;                    // le cube lancé occupe encore le pas de tir
}

// Le cube suivant n'apparaît que lorsque le pas de tir est dégagé des cubes déjà lancés
// (les murs ne sont pas testés : la sphère d'un long mur déborde jusqu'au pas de tir)
boolean calculerZoneDeTirLibre() {
  if (cubeEnAttente == null) {
    return false;
  }
  SphereEnglobante zone = cubeEnAttente.getSphere();
  for (Projectile p : projectiles) {
    if (zone.chevauche(p.boite.getSphere())) {
      return false;
    }
  }
  return true;
}


//  Simulation physique

void etapePhysique(float dt) {
  for (Boite b : boites) {
    b.corps.integrer(dt);
  }

  genererContacts(true);

  // Impulsions (rebond et frottement), puis correction des pénétrations
  resolveur.resoudreVelocites(data);
  for (int i = 0; i < 3 && data.getNombreContacts() > 0; i++) {
    resolveur.resoudrePenetrations(data);
    genererContacts(false);
  }

  // Traces du dernier cube lancé, tant qu'il bouge
  if (dernier != null && !dernier.estImmobile() && traceCentre.size() < 4000) {
    traceCentre.add(dernier.boite.corps.position);
    tracePoint.add(dernier.boite.corps.pointLocalVersMonde(pointsLocaux[dernier.pointApplique]));
  }
}

void genererContacts(boolean memoriserStatistiques) {
  data.vider();

  // Phase élargie : l'octree est reconstruit à chaque fois, puisque les cubes bougent
  float demiCote = DEMI_COTE_OCTREE;
  for (Boite b : boites) {
    while (!b.getSphere().tientDansCube(CENTRE_OCTREE, demiCote)) {
      demiCote *= 2;
    }
  }
  octree = new OcTree(CENTRE_OCTREE, demiCote, 0);
  for (Boite b : boites) {
    octree.inserer(b);
  }
  ArrayList<PaireCandidate> paires = octree.trouverPaires();

  // Phase restreinte : boîte-boîte pour les paires candidates, boîte-plan contre le sol
  for (PaireCandidate paire : paires) {
    detecteur.boiteBoite(paire.a, paire.b, data);
  }
  for (Projectile p : projectiles) {
    detecteur.boitePlan(p.boite, sol, data);
  }

  if (memoriserStatistiques) {
    statTests = octree.compterTests();
    statPaires = paires.size();
    statContacts = data.getNombreContacts();
  }
}


//  Règles du jeu

void mettreAJourPartie(float dt) {
  tempsDepuisDernierLancer += dt;

  // Cubes sortis de l'arène ou restés sur le pas de tir : on les retire
  for (int i = projectiles.size() - 1; i >= 0; i--) {
    Projectile p = projectiles.get(i);
    Vecteur3D pos = p.boite.corps.position;
    boolean horsArene = abs(pos.x) > LIMITE_ARENE || pos.z < -LIMITE_ARENE || pos.z > 500 || pos.y > 200;
    boolean bloquePasDeTir = cubeEnAttente != null && p.estImmobile() && p.boite.getSphere().chevauche(cubeEnAttente.getSphere());
    if (horsArene || bloquePasDeTir) {
      projectiles.remove(i);
      boites.remove(p.boite);
      if (p == dernier) {
        dernier = null;
      }
    }
  }

  zoneDeTirLibre = calculerZoneDeTirLibre();

  // Score : un cube compte quand il bouge peu dans une caisse, et ne compte plus s'il en est éjecté
  score = 0;
  for (Projectile p : projectiles) {
    Caisse c = niveau.caisseContenant(p.boite.corps.position);
    if (p.caisse == null && c != null && p.estCalme()) {
      p.caisse = c;
      textesFlottants.add(new TexteFlottant("+" + c.points, c.centre.ajouter(new Vecteur3D(0, -c.hauteur - 30, 0)), c.couleur));
    } else if (p.caisse != null && c != p.caisse) {
      textesFlottants.add(new TexteFlottant("-" + p.caisse.points, p.boite.corps.position, color(120)));
      p.caisse = null;
    }
    if (p.caisse != null) {
      score += p.caisse.points;
    }
  }

  for (int i = textesFlottants.size() - 1; i >= 0; i--) {
    TexteFlottant t = textesFlottants.get(i);
    t.age += dt;
    if (t.age > 1.6) {
      textesFlottants.remove(i);
    }
  }

  // Fin du niveau : plus de cubes, et tous arrêtés (ou trop longtemps après le dernier tir)
  if (etat == JEU && projectilesRestants == 0 && tempsDepuisDernierLancer > 1.5
      && (tousImmobiles() || tempsDepuisDernierLancer > 10)) {
    etat = BILAN;
    meilleursScores[numeroNiveau] = max(meilleursScores[numeroNiveau], score);
  }
}

boolean tousImmobiles() {
  for (Projectile p : projectiles) {
    if (!p.estImmobile()) {
      return false;
    }
  }
  return true;
}

int nbCubesDansCaisses() {
  int n = 0;
  for (Projectile p : projectiles) {
    if (p.caisse != null) {
      n++;
    }
  }
  return n;
}


//  Boucle principale

void draw() {
  int maintenant = millis();
  float dt = min((maintenant - dernierTemps) / 1000.0, DT_MAX);
  dernierTemps = maintenant;

  if (etat == MENU) {
    dessinerMenu();
    return;
  }

  if (etat == JEU) {
    mettreAJourReglages(dt);
  }

  // La simulation continue pendant le bilan : les cubes finissent de s'arrêter
  tempsAccumule += dt;
  while (tempsAccumule >= DT_PHYSIQUE) {
    etapePhysique(DT_PHYSIQUE);
    tempsAccumule -= DT_PHYSIQUE;
  }
  mettreAJourPartie(dt);

  dessinerScene();
  dessinerHUD();
  if (etat == BILAN) {
    dessinerBilan();
  }
}


//  Réglages du tir

// 0 : gauche, 1 : droite, 2 : haut, 3 : bas, 4 : plus de puissance, 5 : moins ; -1 sinon
int indiceReglage() {
  if (key == CODED) {
    if (keyCode == LEFT) return 0;
    if (keyCode == RIGHT) return 1;
    if (keyCode == UP) return 2;
    if (keyCode == DOWN) return 3;
    return -1;
  }
  if (key == 'w' || key == 'W' || key == 'z' || key == 'Z') return 4;   // W en QWERTY, Z en AZERTY
  if (key == 's' || key == 'S') return 5;
  return -1;
}

void appliquerReglage(int reglage) {
  switch (reglage) {
  case 0:
    angleDirection = max(DIRECTION_MIN, angleDirection - 1);
    break;
  case 1:
    angleDirection = min(DIRECTION_MAX, angleDirection + 1);
    break;
  case 2:
    angleElevation = min(ANGLE_MAX, angleElevation + 1);
    break;
  case 3:
    angleElevation = max(ANGLE_MIN, angleElevation - 1);
    break;
  case 4:
    puissance = min(PUISSANCE_MAX, puissance + 1);
    break;
  case 5:
    puissance = max(PUISSANCE_MIN, puissance - 1);
    break;
  }
  if (cubeEnAttente != null && reglage <= 1) {
    orienterCubeEnAttente(cubeEnAttente);
  }
}

void mettreAJourReglages(float dt) {
  for (int i = 0; i < NB_REGLAGES; i++) {
    if (!reglageTenu[i]) {
      continue;
    }
    dureeTenue[i] += dt;
    if (dureeTenue[i] > DELAI_DEFILEMENT) {
      cumulReglage[i] += dt * VITESSE_DEFILEMENT;
      while (cumulReglage[i] >= 1) {
        appliquerReglage(i);
        cumulReglage[i] -= 1;
      }
    }
  }
}


//  Contrôles

void keyPressed() {
  if (etat == MENU) {
    if (key == '1' || key == ENTER || key == RETURN || key == ' ') {
      demarrerNiveau(1);
    } else if (key == '2') {
      demarrerNiveau(2);
    }
    return;
  }

  int reglage = indiceReglage();
  if (reglage >= 0) {
    if (etat == JEU && !reglageTenu[reglage]) {     // on ignore la répétition automatique du clavier
      reglageTenu[reglage] = true;
      dureeTenue[reglage] = 0;
      cumulReglage[reglage] = 0;
      appliquerReglage(reglage);
    }
    return;
  }

  if (key == 'm' || key == 'M') {
    etat = MENU;
  } else if (key == 'r' || key == 'R') {
    demarrerNiveau(numeroNiveau);
  } else if (key == 'o' || key == 'O') {
    afficherOctree = !afficherOctree;
  } else if (key == 'b' || key == 'B') {
    modeSpheres = (modeSpheres + 1) % 3;
  } else if (key == 'c' || key == 'C') {
    reinitialiserCamera();
  } else if (etat == BILAN) {
    if ((key == 'n' || key == 'N' || key == ' ') && numeroNiveau < NB_NIVEAUX) {
      demarrerNiveau(numeroNiveau + 1);
    } else if (key == ' ') {
      etat = MENU;
    }
  } else if (key >= '0' && key <= '4') {
    pointChoisi = key - '0';
  } else if (key == ' ') {
    lancer();
  }
}

void keyReleased() {
  int reglage = indiceReglage();
  if (reglage >= 0) {
    reglageTenu[reglage] = false;
  }
}

void mousePressed() {
  if (etat == MENU) {
    int choix = carteSurvolee();
    if (choix > 0) {
      demarrerNiveau(choix);
    }
  }
}

void mouseDragged() {
  if (etat == MENU) {
    return;
  }
  cameraLacet -= (mouseX - pmouseX) * 0.01;
  cameraTangage = constrain(cameraTangage + (mouseY - pmouseY) * 0.01, 0.05, 1.4);
}

void mouseWheel(MouseEvent evenement) {
  cameraDistance = constrain(cameraDistance + evenement.getCount() * 40, 400, 2400);
}
