class DetecteurCollision {

  // ---------- Collision boîte-plan ----------
  void boitePlan(
    Boite boite,
    Plan plan,
    CollisionData data
    ) {
    // Un plan et une boîte fixe ne nécessitent pas de résolution
    if (boite.estFixe()) {
      return;
    }

    // Test des 8 sommets de la boîte dans le repère monde
    for (Vecteur3D sommet : boite.getSommets()) {
      float distance = plan.distanceSignee(sommet);

      // Distance positive : sommet du côté autorisé du plan
      if (distance > 0) {
        continue;
      }

      // Projection du sommet sur le plan ; pénétration = -distance
      Contact contact = new Contact(
        boite.corps,
        null,
        plan.projeter(sommet),
        plan.normale,
        -distance,
        data.restitution
        );

      data.ajouterContact(contact);
    }
  }

  // Point moyen des sommets les plus éloignés dans une direction donnée
  Vecteur3D getPointSupport(
    Boite boite,
    Vecteur3D direction
    ) {
    Vecteur3D[] sommets = boite.getSommets();

    // Recherche de la projection maximale sur la direction
    float projectionMax = Float.NEGATIVE_INFINITY;

    for (Vecteur3D sommet : sommets) {
      projectionMax = max(
        projectionMax,
        sommet.scalaire(direction)
        );
    }

    // Moyenne des sommets extrêmes (avec une tolérance numérique)
    Vecteur3D somme = new Vecteur3D(0, 0, 0);
    int nombre = 0;

    for (Vecteur3D sommet : sommets) {
      float projection = sommet.scalaire(direction);

      if (abs(projection - projectionMax) < 0.001f) {
        somme = somme.ajouter(sommet);
        nombre++;
      }
    }

    return somme.multiplier(1.0f / nombre);
  }

  // ---------- Collision boîte-boîte (SAT : Separating Axis Theorem) ----------
  void boiteBoite(
    Boite a,
    Boite b,
    CollisionData data
    ) {
    // Pas de résolution entre deux objets fixes
    if (a.estFixe() && b.estFixe()) {
      return;
    }

    Vecteur3D[] axesA = a.getAxes();
    Vecteur3D[] axesB = b.getAxes();

    ArrayList<Vecteur3D> axes = new ArrayList<Vecteur3D>();

    // Les 6 axes locaux (3 par boîte), exprimés dans le repère monde
    for (int i = 0; i < 3; i++) {
      axes.add(axesA[i]);
      axes.add(axesB[i]);
    }

    // Les 9 produits vectoriels entre les axes des deux boîtes
    for (Vecteur3D axeA : axesA) {
      for (Vecteur3D axeB : axesB) {
        axes.add(axeA.produitVectoriel(axeB));
      }
    }

    // Vecteur reliant le centre de B au centre de A
    Vecteur3D delta = a.corps.position.soustraire(
      b.corps.position
      );

    float penetrationMin = Float.POSITIVE_INFINITY;
    Vecteur3D normale = null;

    for (int i = 0; i < axes.size(); i++) {
      Vecteur3D axe = axes.get(i);

      // Ignore les produits d'axes (presque) parallèles : leur direction est trop imprécise
      if (axe.normeCarre() < 1e-6f) {
        continue;
      }

      axe = axe.normaliser(); // Axe unitaire pour comparer les profondeurs de pénétration

      // Demi-intervalles de projection des deux boîtes sur l'axe
      float rayonA = a.projeterSurAxe(axe);
      float rayonB = b.projeterSurAxe(axe);

      float distance = abs(delta.scalaire(axe)); // Distance projetée entre les centres

      float penetration = rayonA + rayonB - distance; // Chevauchement sur l'axe

      // Axe séparateur trouvé
      if (penetration < 0) {
        return;
      }

      // Conserve l'axe de pénétration minimale pour la résolution.
      // Les 6 premiers axes sont les normales des faces : un axe arête-arête (i >= 6) doit être
      // nettement meilleur pour être retenu, sinon deux faces presque parallèles feraient osciller la normale.
      float penetrationComparee = (i >= 6) ? penetration * 1.05f + 0.01f : penetration;
      if (penetrationComparee < penetrationMin) {
        penetrationMin = penetration;
        normale = axe;
      }
    }

    if (normale == null) {
      return;
    }

    // Oriente la normale de B vers A
    if (normale.scalaire(delta) < 0) {
      normale = normale.multiplier(-1);
    }

    Vecteur3D pointContact = calculerPointContact(a, b, normale);

    // Aucun axe séparateur trouvé : génération du contact
    data.ajouterContact(new Contact(
      a.corps,
      b.corps,
      pointContact,
      normale,
      penetrationMin,
      data.restitution
      ));
  }

  // Point de contact entre deux boîtes qui se chevauchent : moyenne des sommets de chaque boîte
  // qui sont dans l'autre (sommet-face, arête-face ou face-face).
  // Le milieu des deux points supports ne suffit pas : contre un grand mur, le point support du mur
  // est le centre de sa face, loin du cube, et le contact se retrouvait hors du cube.
  Vecteur3D calculerPointContact(Boite a, Boite b, Vecteur3D normale) {
    float tolerance = 0.5f;
    Vecteur3D somme = new Vecteur3D(0, 0, 0);
    int nombre = 0;

    for (Vecteur3D sommet : b.getSommets()) {
      if (a.contientPoint(sommet, tolerance)) {
        somme = somme.ajouter(sommet);
        nombre++;
      }
    }
    for (Vecteur3D sommet : a.getSommets()) {
      if (b.contientPoint(sommet, tolerance)) {
        somme = somme.ajouter(sommet);
        nombre++;
      }
    }

    if (nombre > 0) {
      return somme.multiplier(1.0f / nombre);
    }

    // Arête contre arête : aucun sommet n'est dans l'autre boîte.
    // On part du milieu des points supports et on le ramène dans la zone commune aux deux boîtes.
    Vecteur3D milieu = getPointSupport(a, normale.multiplier(-1))
      .ajouter(getPointSupport(b, normale))
      .multiplier(0.5f);
    return b.pointLePlusProche(a.pointLePlusProche(milieu));
  }
}
