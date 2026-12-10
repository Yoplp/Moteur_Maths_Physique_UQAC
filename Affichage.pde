// Affichage : scène 3D, interface (HUD et jauges), menu et bilan de fin de niveau

boolean afficherOctree = true;
int modeSpheres = 1;                         // sphères englobantes : 0 = aucune, 1 = cubes lancés, 2 = tout
final String[] NOMS_MODES_SPHERES = { "aucune", "cubes", "tout" };
ArrayList<TexteFlottant> textesFlottants = new ArrayList<TexteFlottant>();
float[][] etiquettes = new float[5][2];      // position à l'écran des numéros 0 à 4
float[][] etiquettesCaisses = new float[8][2];

//  Caméra en orbite autour d'une cible
float cameraLacet, cameraTangage, cameraDistance;
Vecteur3D cibleCamera;

void reinitialiserCamera() {
  cameraLacet = 0.3;
  cameraTangage = 0.62;
  cameraDistance = 1150;
  cibleCamera = new Vecteur3D(0, -60, -430);
}

void placerCamera() {
  float x = cibleCamera.x + cameraDistance * cos(cameraTangage) * sin(cameraLacet);
  float y = cibleCamera.y - cameraDistance * sin(cameraTangage);
  float z = cibleCamera.z + cameraDistance * cos(cameraTangage) * cos(cameraLacet);
  camera(x, y, z, cibleCamera.x, cibleCamera.y, cibleCamera.z, 0, 1, 0);
}


//  Scène 3D

void dessinerScene() {
  background(232, 236, 244);
  placerCamera();
  dessinerSol();
  lights();

  for (Caisse c : niveau.caisses) {
    for (Boite paroi : c.parois) {
      dessinerBoiteFixe(paroi, c.couleur);
    }
  }
  for (Boite mur : niveau.murs) {
    dessinerBoiteFixe(mur, color(165, 150, 140));
  }

  // Cubes lancés, opaques ; le dernier est dessiné transparent à la fin
  for (Projectile p : projectiles) {
    if (p != dernier) {
      p.boite.afficher(255);
    }
  }

  boolean cubeVisible = etat == JEU && cubeEnAttente != null && zoneDeTirLibre;
  dessinerTraces();
  if (dernier != null) {
    dessinerReperes(dernier.boite, dernier.pointApplique);
  }
  if (cubeVisible) {
    dessinerReperes(cubeEnAttente, pointChoisi);
    dessinerFleche();
    dessinerApercuTrajectoire();
  }

  if (afficherOctree && octree != null) {
    octree.dessiner();
  }
  dessinerSpheres();

  // Les cubes suivis sont semi-transparents : on les dessine en dernier, sans écrire dans le tampon
  // de profondeur, pour que le centre de masse et les axes restent visibles à travers
  hint(DISABLE_DEPTH_MASK);
  if (dernier != null) {
    dernier.boite.afficher(150);
  }
  if (cubeVisible) {
    cubeEnAttente.afficher(150);
  }
  hint(ENABLE_DEPTH_MASK);

  calculerPositionsEcran(cubeVisible);
}

void dessinerSol() {
  noLights();
  noStroke();
  fill(214, 219, 231);
  beginShape(QUADS);
  vertex(-900, 0.5, -1150);
  vertex(900, 0.5, -1150);
  vertex(900, 0.5, 450);
  vertex(-900, 0.5, 450);
  endShape();

  stroke(196, 202, 218);
  strokeWeight(1);
  for (int x = -900; x <= 900; x += 50) line(x, -0.2, -1150, x, -0.2, 450);
  for (int z = -1150; z <= 450; z += 50) line(-900, -0.2, z, 900, -0.2, z);

  // Pas de tir
  noFill();
  stroke(245, 130, 0);
  strokeWeight(3);
  pushMatrix();
  translate(0, -0.5, 0);
  rotateX(HALF_PI);
  ellipse(0, 0, 150, 150);
  popMatrix();
}

void dessinerBoiteFixe(Boite b, int couleur) {
  pushMatrix();
  b.corps.transformation.appliquer();
  fill(couleur);
  stroke(40, 70);
  strokeWeight(1);
  box(2 * b.demiDimensions.x, 2 * b.demiDimensions.y, 2 * b.demiDimensions.z);
  popMatrix();
}

void dessinerTraces() {
  if (dernier == null) {
    return;
  }
  noFill();
  strokeWeight(3);
  stroke(20);                     // trajectoire du centre de masse
  dessinerCourbe(traceCentre);
  if (dernier.pointApplique != 0) {
    stroke(245, 130, 0);          // trajectoire du point où l'impulsion a été appliquée
    dessinerCourbe(tracePoint);
  }
}

void dessinerCourbe(ArrayList<Vecteur3D> points) {
  beginShape();
  for (Vecteur3D p : points) vertex(p.x, p.y, p.z);
  endShape();
}

// Centre de masse, axes locaux (colonnes de la matrice de rotation R) et point d'application
void dessinerReperes(Boite cube, int point) {
  Vecteur3D c = cube.corps.position;
  float longueur = DEMI_COTE * 1.6;
  strokeWeight(2);
  int[] couleurs = { color(220, 40, 40), color(40, 170, 60), color(40, 80, 220) };
  for (int i = 0; i < 3; i++) {
    Vecteur3D bout = c.ajouter(cube.corps.transformation.getAxe(i).multiplier(longueur));
    stroke(couleurs[i]);
    ligne(c, bout);
  }
  noStroke();
  fill(20);
  pushMatrix();
  translate(c.x, c.y, c.z);
  sphere(7);
  popMatrix();

  if (point != 0) {
    Vecteur3D p = cube.corps.pointLocalVersMonde(pointsLocaux[point]);
    fill(245, 130, 0);
    pushMatrix();
    translate(p.x, p.y, p.z);
    sphere(6);
    popMatrix();
  }
}

// Flèche orange qui pousse sur le point choisi ; sa longueur suit la puissance
void dessinerFleche() {
  Vecteur3D d = directionLancer();
  Vecteur3D pointe = cubeEnAttente.corps.pointLocalVersMonde(pointsLocaux[pointChoisi]);
  Vecteur3D queue = pointe.soustraire(d.multiplier(50 + 1.2 * puissance));
  Vecteur3D base = pointe.soustraire(d.multiplier(24));
  Vecteur3D cote1 = d.produitVectoriel(new Vecteur3D(0, 1, 0));
  if (cote1.normeEuclidienne() < 0.01) cote1 = new Vecteur3D(1, 0, 0);
  cote1 = cote1.normaliser().multiplier(10);
  Vecteur3D cote2 = d.produitVectoriel(cote1);
  stroke(245, 130, 0);
  strokeWeight(4);
  ligne(queue, pointe);
  ligne(pointe, base.ajouter(cote1));
  ligne(pointe, base.soustraire(cote1));
  ligne(pointe, base.ajouter(cote2));
  ligne(pointe, base.soustraire(cote2));
}

// Début seulement de la trajectoire du centre de masse : x(t) = x0 + v0 t + 1/2 g t²,
// coupée après LONGUEUR_APERCU px pour ne pas montrer le point de chute
void dessinerApercuTrajectoire() {
  Vecteur3D p0 = cubeEnAttente.corps.position;
  Vecteur3D v0 = vitesseInitiale();
  Vecteur3D precedent = p0;
  float parcouru = 0;
  float prochainPoint = DEMI_COTE * 1.5;      // on commence hors du cube
  noStroke();
  for (float t = 0.004; t < 3 && parcouru < LONGUEUR_APERCU; t += 0.004) {
    Vecteur3D p = p0.ajouter(v0.multiplier(t)).ajouter(new Vecteur3D(0, 0.5 * GRAVITE * t * t, 0));
    parcouru += p.soustraire(precedent).normeEuclidienne();
    precedent = p;
    if (parcouru >= prochainPoint) {
      float estompe = 1 - parcouru / LONGUEUR_APERCU;
      fill(30, 30, 30, 40 + 215 * estompe);
      pushMatrix();
      translate(p.x, p.y, p.z);
      sphere(4);
      popMatrix();
      prochainPoint += 16;
    }
  }
}

void dessinerSpheres() {
  if (modeSpheres == 0) {
    return;
  }
  for (Boite b : boites) {
    if (modeSpheres == 2 || !b.estFixe()) {
      b.getSphere().afficher();
    }
  }
}

void ligne(Vecteur3D a, Vecteur3D b) {
  line(a.x, a.y, a.z, b.x, b.y, b.z);
}

// Positions à l'écran des étiquettes (à faire pendant que la caméra 3D est active)
void calculerPositionsEcran(boolean cubeVisible) {
  if (cubeVisible) {
    for (int i = 0; i < pointsLocaux.length; i++) {
      Vecteur3D p = cubeEnAttente.corps.pointLocalVersMonde(pointsLocaux[i].multiplier(1.35));
      etiquettes[i][0] = screenX(p.x, p.y, p.z);
      etiquettes[i][1] = screenY(p.x, p.y, p.z);
    }
  }
  for (int i = 0; i < niveau.caisses.size(); i++) {
    Caisse c = niveau.caisses.get(i);
    float y = -c.hauteur - 20;
    etiquettesCaisses[i][0] = screenX(c.centre.x, y, c.centre.z);
    etiquettesCaisses[i][1] = screenY(c.centre.x, y, c.centre.z);
  }
  for (TexteFlottant t : textesFlottants) {
    Vecteur3D p = t.position.ajouter(new Vecteur3D(0, -60 * t.age, 0));      // le texte monte
    t.ecranX = screenX(p.x, p.y, p.z);
    t.ecranY = screenY(p.x, p.y, p.z);
  }
}


//  Interface 2D

void commencerInterface() {
  hint(DISABLE_DEPTH_TEST);
  noLights();
  camera();                       // retour au repère de l'écran
}

void finirInterface() {
  hint(ENABLE_DEPTH_TEST);
}

void dessinerHUD() {
  commencerInterface();

  // Numéros des points d'application autour du cube en attente
  if (etat == JEU && cubeEnAttente != null && zoneDeTirLibre) {
    textAlign(CENTER, CENTER);
    textSize(20);
    for (int i = 0; i < pointsLocaux.length; i++) {
      fill(i == pointChoisi ? color(245, 130, 0) : color(60));
      float decalage = (i == 0) ? -18 : 0;      // le 0 est au centre : on le décale au-dessus de la sphère
      text(i, etiquettes[i][0], etiquettes[i][1] + decalage);
    }
  }

  // Valeur de chaque caisse, dans une pastille de sa couleur
  textAlign(CENTER, CENTER);
  textSize(16);
  for (int i = 0; i < niveau.caisses.size(); i++) {
    Caisse c = niveau.caisses.get(i);
    float ex = etiquettesCaisses[i][0], ey = etiquettesCaisses[i][1];
    stroke(c.couleur);
    strokeWeight(3);
    fill(255, 235);
    rect(ex - 34, ey - 14, 68, 28, 14);
    noStroke();
    fill(30);
    text(c.points + " pts", ex, ey - 1);
  }

  for (TexteFlottant t : textesFlottants) {
    fill(t.couleur, 255 * (1 - t.age / 1.6));
    textSize(30);
    text(t.texte, t.ecranX, t.ecranY);
  }

  dessinerPanneauPartie();
  dessinerPanneauOctree();
  dessinerJauges();

  // Message au centre
  String message = "";
  if (etat == JEU && projectilesRestants == 0) {
    message = "Plus de cubes : on attend qu'ils s'arrêtent...";
  } else if (etat == JEU && !zoneDeTirLibre) {
    message = "Rechargement...";
  }
  if (!message.equals("")) {
    textAlign(CENTER, CENTER);
    textSize(18);
    fill(30);
    text(message, width / 2, 40);
  }

  finirInterface();
}

void dessinerPanneauPartie() {
  noStroke();
  fill(255, 235);
  rect(12, 12, 640, (dernier != null) ? 168 : 146, 8);

  fill(30);
  textAlign(LEFT, TOP);
  textSize(17);
  text("Niveau " + numeroNiveau + " : " + niveau.nom, 24, 20);
  textSize(22);
  text("Score : " + score, 24, 44);

  // Cubes restants : un carré par cube, plein s'il reste à lancer
  textSize(15);
  text("Cubes :", 190, 50);
  for (int i = 0; i < niveau.nbProjectiles; i++) {
    stroke(40);
    strokeWeight(1);
    if (i < projectilesRestants) fill(230, 70, 70);
    else noFill();
    rect(250 + i * 24, 50, 16, 16, 3);
  }

  noStroke();
  fill(30);
  textSize(13);
  text("0-4 : point     flèches gauche / droite : direction     flèches haut / bas : angle     W ou Z / S : puissance", 24, 78);
  text("ESPACE : lancer     R : recommencer     M : menu     C : caméra     souris : tourner / zoomer", 24, 96);
  text("Point d'application : " + pointChoisi + " (" + NOMS_POINTS[pointChoisi] + ")"
     + ((pointChoisi != 0) ? ", " + round(FRACTION_COIN * 100) + " % de l'impulsion sur ce coin, le reste au centre de masse" : ""), 24, 118);

  if (dernier != null) {
    CorpsRigide corps = dernier.boite.corps;
    text("Dernier cube : |v| = " + nf(corps.velocite.normeEuclidienne(), 0, 1) + " px/s     |w| = "
       + nf(corps.rotation.normeEuclidienne(), 0, 2) + " rad/s     r x J au lancer = " + formater(impulsionAngulaire), 24, 140);
  }
}

void dessinerPanneauOctree() {
  int n = boites.size();
  int nFixes = n - projectiles.size();
  int pairesUtiles = n * (n - 1) / 2 - nFixes * (nFixes - 1) / 2;    // on ne teste jamais deux objets fixes
  float x = width - 412;
  noStroke();
  fill(255, 235);
  rect(x, 12, 400, 126, 8);
  fill(30);
  textAlign(LEFT, TOP);
  textSize(15);
  text("Détection des collisions", x + 12, 20);
  textSize(13);
  text("Boîtes : " + projectiles.size() + " cubes + " + nFixes + " murs et parois (fixes)", x + 12, 44);
  text("Tests de sphères (octree) : " + statTests + "   sans octree : " + pairesUtiles, x + 12, 62);
  text("Paires candidates : " + statPaires + "     Contacts : " + statContacts, x + 12, 80);
  text("O : octree (" + (afficherOctree ? "affiché" : "masqué") + ")     B : sphères ("
     + NOMS_MODES_SPHERES[modeSpheres] + ")", x + 12, 104);
}

void dessinerJauges() {
  noStroke();
  fill(255, 235);
  rect(12, height - 168, 420, 156, 8);
  dessinerBarre("Direction (flèches gauche / droite) : " + angleDirection + "°", angleDirection, DIRECTION_MIN, DIRECTION_MAX, 0, 28, height - 130);
  dessinerBarre("Angle de tir (flèches haut / bas) : " + angleElevation + "°", angleElevation, ANGLE_MIN, ANGLE_MAX, ANGLE_MIN, 28, height - 80);
  dessinerBarre("Puissance (W ou Z / S) : " + puissance + " %", puissance, PUISSANCE_MIN, PUISSANCE_MAX, PUISSANCE_MIN, 28, height - 30);
}

// Barre horizontale remplie de « origine » jusqu'à la valeur, graduée tous les 10
void dessinerBarre(String titre, float valeur, float min, float max, float origine, float x, float y) {
  float largeur = 380;
  fill(30);
  textAlign(LEFT, BOTTOM);
  textSize(13);
  text(titre, x, y - 6);
  noStroke();
  fill(215, 219, 230);
  rect(x, y, largeur, 10, 5);
  float x0 = x + largeur * (origine - min) / (max - min);
  float xv = x + largeur * (valeur - min) / (max - min);
  fill(245, 130, 0);
  rect(min(x0, xv), y, abs(xv - x0), 10, 5);
  stroke(150);
  strokeWeight(1);
  for (float v = ceil(min / 10) * 10; v <= max; v += 10) {
    float gx = x + largeur * (v - min) / (max - min);
    line(gx, y + 13, gx, y + 17);
  }
  noStroke();
  fill(30);
  ellipse(xv, y + 5, 14, 14);
}

String formater(Vecteur3D v) {
  return "(" + nf(v.x, 0, 1) + ", " + nf(v.y, 0, 1) + ", " + nf(v.z, 0, 1) + ")";
}


//  Bilan de fin de niveau

void dessinerBilan() {
  commencerInterface();
  fill(20, 120);
  noStroke();
  rect(0, 0, width, height);

  float w = 560, h = 250;
  float x = (width - w) / 2, y = (height - h) / 2;
  fill(255);
  rect(x, y, w, h, 12);

  textAlign(CENTER, TOP);
  fill(30);
  textSize(30);
  text("Niveau " + numeroNiveau + " terminé !", width / 2, y + 24);
  textSize(22);
  text("Score : " + score + " points", width / 2, y + 80);
  textSize(16);
  text("Cubes dans les caisses : " + nbCubesDansCaisses() + " / " + niveau.nbProjectiles
     + "     Meilleur score : " + meilleursScores[numeroNiveau], width / 2, y + 122);
  textSize(15);
  fill(90);
  String suite = (numeroNiveau < NB_NIVEAUX)
    ? "N ou ESPACE : niveau suivant     R : rejouer     M : menu"
    : "R : rejouer     M ou ESPACE : menu";
  text(suite, width / 2, y + 190);
  finirInterface();
}


//  Menu

final float CARTE_LARGEUR = 380, CARTE_HAUTEUR = 190, CARTE_Y = 250;

float carteX(int numero) {
  return width / 2 + (numero == 1 ? -CARTE_LARGEUR - 20 : 20);
}

// Numéro de la carte sous la souris, 0 sinon
int carteSurvolee() {
  for (int n = 1; n <= NB_NIVEAUX; n++) {
    float x = carteX(n);
    if (mouseX > x && mouseX < x + CARTE_LARGEUR && mouseY > CARTE_Y && mouseY < CARTE_Y + CARTE_HAUTEUR) {
      return n;
    }
  }
  return 0;
}

void dessinerMenu() {
  background(232, 236, 244);

  commencerInterface();
  textAlign(CENTER, CENTER);
  fill(30);
  textSize(40);
  text("Phase 4 : détection et résolution de collisions", width / 2, 110);
  textSize(17);
  fill(90);
  text("Lance les cubes dans les caisses. Plus une caisse est petite et loin, plus elle rapporte.", width / 2, 165);

  int survol = carteSurvolee();
  for (int n = 1; n <= NB_NIVEAUX; n++) {
    Niveau apercu = creerNiveau(n);
    float x = carteX(n);
    stroke(n == survol ? color(245, 130, 0) : color(200));
    strokeWeight(n == survol ? 3 : 1);
    fill(255);
    rect(x, CARTE_Y, CARTE_LARGEUR, CARTE_HAUTEUR, 12);

    noStroke();
    textAlign(LEFT, TOP);
    fill(245, 130, 0);
    textSize(15);
    text("NIVEAU " + n + "   (touche " + n + ")", x + 22, CARTE_Y + 20);
    fill(30);
    textSize(24);
    text(apercu.nom, x + 22, CARTE_Y + 44);
    textSize(14);
    fill(80);
    text(apercu.description, x + 22, CARTE_Y + 82, CARTE_LARGEUR - 44, 44);
    text(apercu.nbProjectiles + " cubes     " + apercu.caisses.size() + " caisses     "
       + apercu.murs.size() + " mur" + (apercu.murs.size() > 1 ? "s" : ""), x + 22, CARTE_Y + 130);
    text("Meilleur score : " + meilleursScores[n], x + 22, CARTE_Y + 152);
  }

  textAlign(CENTER, TOP);
  textSize(14);
  fill(90);
  text("Choisis le coin où la force est appliquée pour faire tourner le cube (0-4), puis la direction,", width / 2, 490);
  text("l'angle de tir et la puissance. ESPACE pour lancer.", width / 2, 512);
  text("Seul le début de la trajectoire est montré : à toi de viser !", width / 2, 546);
  text("En jeu : O affiche l'octree, B les sphères englobantes, R recommence, M revient au menu.", width / 2, 580);
  finirInterface();
}
