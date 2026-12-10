// Éléments du jeu : caisses, niveaux, projectiles et textes flottants.
// Les parois des caisses et les murs sont des Boite de masse nulle : le moteur les traite
// comme des objets fixes (masse infinie), qui ne bougent pas mais renvoient les cubes.

final float DEMI_EPAISSEUR_PAROI = 8;

// Caisse ouverte posée sur le sol : 4 parois fixes, pas de fond (le sol est le plan y = 0)
class Caisse {
  Vecteur3D centre;           // centre du fond, au niveau du sol
  float demiLargeur;          // demi-dimension intérieure en x
  float demiProfondeur;       // demi-dimension intérieure en z
  float hauteur;              // hauteur des parois
  int points;
  int couleur;
  ArrayList<Boite> parois = new ArrayList<Boite>();

  Caisse(float x, float z, float demiLargeur, float demiProfondeur, float hauteur, int points) {
    this.centre = new Vecteur3D(x, 0, z);
    this.demiLargeur = demiLargeur;
    this.demiProfondeur = demiProfondeur;
    this.hauteur = hauteur;
    this.points = points;
    this.couleur = couleurPoints(points);

    float e = DEMI_EPAISSEUR_PAROI;
    float h = hauteur / 2;
    // Parois avant et arrière : elles débordent pour fermer les coins
    parois.add(new Boite(0, new Vecteur3D(demiLargeur + 2 * e, h, e), new Vecteur3D(x, -h, z - demiProfondeur - e)));
    parois.add(new Boite(0, new Vecteur3D(demiLargeur + 2 * e, h, e), new Vecteur3D(x, -h, z + demiProfondeur + e)));
    // Parois gauche et droite
    parois.add(new Boite(0, new Vecteur3D(e, h, demiProfondeur), new Vecteur3D(x - demiLargeur - e, -h, z)));
    parois.add(new Boite(0, new Vecteur3D(e, h, demiProfondeur), new Vecteur3D(x + demiLargeur + e, -h, z)));
  }

  // Le centre de masse est entre les parois, et pas plus haut qu'un cube au-dessus du bord
  boolean contient(Vecteur3D p) {
    return abs(p.x - centre.x) < demiLargeur
        && abs(p.z - centre.z) < demiProfondeur
        && p.y > -(hauteur + 2 * DEMI_COTE);
  }
}

int couleurPoints(int points) {
  if (points >= 50) return color(205, 70, 160);
  if (points >= 30) return color(240, 150, 40);
  if (points >= 20) return color(70, 130, 220);
  return color(80, 175, 95);
}


class Niveau {
  String nom;
  String description;
  int nbProjectiles;
  ArrayList<Caisse> caisses = new ArrayList<Caisse>();
  ArrayList<Boite> murs = new ArrayList<Boite>();      // murs à franchir

  Niveau(String nom, String description, int nbProjectiles) {
    this.nom = nom;
    this.description = description;
    this.nbProjectiles = nbProjectiles;
  }

  void ajouterCaisse(float x, float z, float demiCote, float hauteur, int points) {
    caisses.add(new Caisse(x, z, demiCote, demiCote, hauteur, points));
  }

  // Mur posé sur le sol, centré en (x, z), parallèle à l'axe x
  void ajouterMur(float x, float z, float demiLargeur, float hauteur, float demiEpaisseur) {
    murs.add(new Boite(0, new Vecteur3D(demiLargeur, hauteur / 2, demiEpaisseur), new Vecteur3D(x, -hauteur / 2, z)));
  }

  ArrayList<Boite> elementsFixes() {
    ArrayList<Boite> fixes = new ArrayList<Boite>(murs);
    for (Caisse c : caisses) {
      fixes.addAll(c.parois);
    }
    return fixes;
  }

  Caisse caisseContenant(Vecteur3D p) {
    for (Caisse c : caisses) {
      if (c.contient(p)) {
        return c;
      }
    }
    return null;
  }
}

// Le pas de tir est en (0, 0, 0) et on tire vers -z (vers le fond de la scène)
Niveau creerNiveau(int numero) {
  if (numero == 1) {
    Niveau n = new Niveau("Les caisses", "Trois caisses à découvert, de plus en plus petites et lointaines.", 6);
    n.ajouterCaisse(-170, -340, 130, 60, 10);
    n.ajouterCaisse(190, -540, 100, 70, 20);
    n.ajouterCaisse(-50, -760, 75, 80, 30);
    return n;
  }

  Niveau n = new Niveau("Par-dessus le mur", "Un mur cache les caisses : il faut tirer en cloche.", 5);
  n.ajouterMur(0, -280, 340, 140, 12);
  n.ajouterCaisse(-200, -500, 110, 60, 20);
  n.ajouterCaisse(180, -640, 85, 70, 30);
  n.ajouterCaisse(-30, -830, 70, 80, 50);
  return n;
}


// Cube lancé : on retient le point où l'impulsion a été appliquée et la caisse où il est compté
class Projectile {
  Boite boite;
  int pointApplique;
  Caisse caisse = null;

  Projectile(Boite boite, int pointApplique) {
    this.boite = boite;
    this.pointApplique = pointApplique;
  }

  // Assez lent pour être compté dans une caisse
  boolean estCalme() {
    return boite.corps.velocite.normeEuclidienne() < 20 && boite.corps.rotation.normeEuclidienne() < 1;
  }

  // Arrêté (fin du niveau)
  boolean estImmobile() {
    return boite.corps.velocite.normeEuclidienne() < 4 && boite.corps.rotation.normeEuclidienne() < 0.2;
  }
}


// « +20 » qui monte au-dessus d'une caisse quand un cube y est compté
class TexteFlottant {
  String texte;
  Vecteur3D position;
  int couleur;
  float age = 0;
  float ecranX, ecranY;

  TexteFlottant(String texte, Vecteur3D position, int couleur) {
    this.texte = texte;
    this.position = position;
    this.couleur = couleur;
  }
}
