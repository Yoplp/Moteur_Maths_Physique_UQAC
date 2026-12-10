final int OCTREE_PROFONDEUR_MAX = 3;
final int OCTREE_SEUIL_OBJETS = 2;
  
class OcTree {

  Vecteur3D centre;
  float demiCote;                  
  int profondeur;
  ArrayList<Boite> objets = new ArrayList<Boite>();
  OcTree[] enfants;
  int nbTests = 0;                 // tests sphère-sphère faits dans ce nœud (statistique pour le HUD)
  
  OcTree(Vecteur3D centre, float demiCote, int profondeur) {
    this.centre = centre;
    this.demiCote = demiCote;
    this.profondeur = profondeur;
  }
  
  // Range la boîte dans le plus petit nœud qui la contient entièrement
  void inserer(Boite boite) {
    if (enfants != null) {
      int i = indiceEnfant(boite.getSphere());
      if (i >= 0) {
        enfants[i].inserer(boite);
        return;
      }
    }
    objets.add(boite);

    if (enfants == null && objets.size() > OCTREE_SEUIL_OBJETS && profondeur < OCTREE_PROFONDEUR_MAX) {
      subdiviser();
    }
  }
  
  // Crée les 8 enfants, puis fait descendre les objets qui tiennent entièrement dans l'un d'eux
  void subdiviser() {
    enfants = new OcTree[8];
    for (int i = 0; i < 8; i++) {
      enfants[i] = new OcTree(centreEnfant(i), demiCote / 2, profondeur + 1);
    }

    ArrayList<Boite> restants = new ArrayList<Boite>();
    for (Boite b : objets) {
      int i = indiceEnfant(b.getSphere());
      if (i >= 0) {
        enfants[i].inserer(b);
      } else {
        restants.add(b);
      }
    }
    objets = restants;
  }
  
  // Centre de l'enfant i : les bits de i donnent le côté sur chaque axe (bit 0 = x, bit 1 = y, bit 2 = z)
  Vecteur3D centreEnfant(int i) {
    float d = demiCote / 2;
    return new Vecteur3D(centre.x + ((i & 1) == 0 ? -d : d),
                         centre.y + ((i & 2) == 0 ? -d : d),
                         centre.z + ((i & 4) == 0 ? -d : d));
  }

  // Indice de l'enfant qui contient entièrement la sphère, ou -1 s'il n'y en a aucun
  int indiceEnfant(SphereEnglobante s) {
    for (int i = 0; i < 8; i++) {
      if (s.tientDansCube(centreEnfant(i), demiCote / 2)) {
        return i;
      }
    }
    return -1;
  }

  // Toutes les paires de boîtes dont les sphères se chevauchent (chaque paire apparaît une seule fois)
  ArrayList<PaireCandidate> trouverPaires() {
    ArrayList<PaireCandidate> paires = new ArrayList<PaireCandidate>();
    trouverPaires(new ArrayList<Boite>(), paires);
    return paires;
  }
  
  
  void trouverPaires(ArrayList<Boite> ancetres, ArrayList<PaireCandidate> paires) {
    // 1. Les objets de ce nœud entre eux
    for (int i = 0; i < objets.size(); i++) {
      for (int j = i + 1; j < objets.size(); j++) {
        tester(objets.get(i), objets.get(j), paires);
      }
    }
    
    // 2. Les objets de ce nœud contre ceux des ancêtres
    for (Boite b : objets) {
      for (Boite a : ancetres) {
        tester(a, b, paires);
      }
    }
    
    // 3. On descend : les enfants voient maintenant nos objets comme ancêtres.
    //    Deux objets dans des enfants différents ne peuvent pas se chevaucher : on ne les compare jamais.
    if (enfants != null) {
      ArrayList<Boite> nouveauxAncetres = new ArrayList<Boite>(ancetres);
      nouveauxAncetres.addAll(objets);
      for (OcTree enfant : enfants) {
        enfant.trouverPaires(nouveauxAncetres, paires);
      }
    }
  }
  
  // Test précis des sphères : seules les paires qui se chevauchent deviennent candidates
  void tester(Boite a, Boite b, ArrayList<PaireCandidate> paires) {
    if (a.estFixe() && b.estFixe()) {
      return;                      // deux objets fixes (murs, parois) ne peuvent pas entrer en collision
    }
    nbTests++;
    if (a.getSphere().chevauche(b.getSphere())) {
      paires.add(new PaireCandidate(a, b));
    }
  }
  
  // Nombre total de tests sphère-sphère faits dans l'arbre, à comparer au nombre de paires sans octree
  int compterTests() {
    int total = nbTests;
    if (enfants != null) {
      for (OcTree enfant : enfants) {
        total += enfant.compterTests();
      }
    }
    return total;
  }

  void dessiner() {
    boolean vide = objets.isEmpty();
    pushMatrix();
    translate(centre.x, centre.y, centre.z);
    noFill();
    stroke(30 + 45 * profondeur, 110, 230 - 45 * profondeur, vide ? 70 : 200);
    strokeWeight(vide ? 1 : 2);
    box(2 * demiCote);
    popMatrix();

    if (enfants != null) {
      for (OcTree enfant : enfants) {
        enfant.dessiner();
      }
    }
  }


}
