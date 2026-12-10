class Contact {
  // Contact entre deux corps rigides : informations géométriques et résolution par impulsions

  CorpsRigide corpsA;
  CorpsRigide corpsB; // null dans le cas d'un plan fixe

  Vecteur3D point;   // Point de contact dans le repère monde
  Vecteur3D normale; // Normale unitaire orientée de B vers A

  float penetration; // Profondeur de pénétration
  float restitution; // Coefficient de rebond
  float frottement = 0.5f; // Coefficient de frottement de Coulomb (mu), fixé par CollisionData

  Contact(
    CorpsRigide corpsA,
    CorpsRigide corpsB,
    Vecteur3D point,
    Vecteur3D normale,
    float penetration,
    float restitution
    ) {
    this.corpsA = corpsA;
    this.corpsB = corpsB;
    this.point = point;
    this.normale = normale.normaliser();
    this.penetration = penetration;
    this.restitution = restitution;
  }

  // Un plan sans corps rigide est considéré comme un objet de masse infinie
  float getInverseMasse(CorpsRigide corps) {
    return corps == null ? 0 : corps.inverseMasse;
  }

  // Vélocité au point de contact (translation + rotation), nulle pour un objet fixe
  Vecteur3D getVelociteContact(CorpsRigide corps) {
    if (corps == null || corps.inverseMasse <= 0) {
      return new Vecteur3D(0, 0, 0);
    }

    return corps.getVelociteAuPoint(point);
  }

  // Contribution de l'inertie rotationnelle au calcul d'une impulsion dans la direction d
  // (d = la normale pour le rebond, la tangente pour le frottement)
  float calculerContributionAngulaire(CorpsRigide corps, Vecteur3D direction) {
    if (corps == null || corps.inverseMasse <= 0) {
      return 0;
    }

    Vecteur3D r = point.soustraire(corps.position); // Bras de levier : centre de masse -> contact

    // J^-1 x (r × d), avec J^-1 exprimé dans le repère monde
    Vecteur3D contribution = corps.tenseurInverseMonde.mult(
      r.produitVectoriel(direction)
      );

    // d · ((J^-1 x (r × d)) × r)
    return contribution
      .produitVectoriel(r)
      .scalaire(direction);
  }

  // ---------- Résolution des vélocités par impulsions ----------
  void resoudreVelocite() {
    // Vélocité relative au point de contact : vA - vB
    Vecteur3D velociteRelative =
      getVelociteContact(corpsA).soustraire(
      getVelociteContact(corpsB)
      );

    // Projection de la vélocité relative sur la normale
    float vitesseNormale = velociteRelative.scalaire(normale);

    // Les corps ne se rapprochent plus
    if (vitesseNormale >= 0) {
      return;
    }

    // Somme des contributions linéaires (m^-1) et angulaires des deux corps
    float denominateur =
      getInverseMasse(corpsA)
      + getInverseMasse(corpsB)
      + calculerContributionAngulaire(corpsA, normale)
      + calculerContributionAngulaire(corpsB, normale);

    if (denominateur <= 0) {
      return;
    }

    // Évite les petits rebonds permanents sur le sol
    float e = abs(vitesseNormale) < 10
      ? 0
      : restitution;

    // Intensité de l'impulsion : j = -(1 + e) * vn / dénominateur
    float j = -(1 + e) * vitesseNormale / denominateur;

    Vecteur3D impulsion = normale.multiplier(j);

    // Impulsions opposées sur les deux corps : +j n sur A et -j n sur B
    if (corpsA != null) {
      corpsA.ajouterImpulsionAuPoint(impulsion, point);
    }

    if (corpsB != null) {
      corpsB.ajouterImpulsionAuPoint(
        impulsion.multiplier(-1),
        point
        );
    }

    resoudreFrottement(j);
  }

  // ---------- Frottement de Coulomb ----------
  // Impulsion tangentielle qui s'oppose au glissement au point de contact,
  // limitée à mu * j (j = impulsion normale qui vient d'être appliquée).
  void resoudreFrottement(float jNormale) {
    Vecteur3D velociteRelative =
      getVelociteContact(corpsA).soustraire(
      getVelociteContact(corpsB)
      );

    // Partie tangentielle : vt = v - (v · n) n
    Vecteur3D vTangente = velociteRelative.soustraire(
      normale.multiplier(velociteRelative.scalaire(normale))
      );
    float vitesseTangente = vTangente.normeEuclidienne();

    if (vitesseTangente < 1e-4f) {
      return;
    }

    Vecteur3D tangente = vTangente.multiplier(1 / vitesseTangente);

    float denominateur =
      getInverseMasse(corpsA)
      + getInverseMasse(corpsB)
      + calculerContributionAngulaire(corpsA, tangente)
      + calculerContributionAngulaire(corpsB, tangente);

    if (denominateur <= 0) {
      return;
    }

    // Impulsion qui annulerait le glissement, plafonnée par le cône de Coulomb : |jt| <= mu j
    float jt = min(vitesseTangente / denominateur, frottement * jNormale);
    Vecteur3D impulsion = tangente.multiplier(-jt);

    if (corpsA != null) {
      corpsA.ajouterImpulsionAuPoint(impulsion, point);
    }

    if (corpsB != null) {
      corpsB.ajouterImpulsionAuPoint(impulsion.multiplier(-1), point);
    }
  }

  // ---------- Correction des positions (sans correction angulaire) ----------
  void resoudrePenetration() {
    float inverseMasseA = getInverseMasse(corpsA);
    float inverseMasseB = getInverseMasse(corpsB);
    float total = inverseMasseA + inverseMasseB;

    // Deux objets fixes : aucune correction possible
    if (total <= 0) {
      return;
    }

    // Tolérance pour éviter de corriger les pénétrations négligeables
    float tolerance = 0.01f;
    float profondeur = max(penetration - tolerance, 0);

    // Répartition du déplacement selon les masses inverses
    Vecteur3D correction = normale.multiplier(
      profondeur / total
      );

    if (inverseMasseA > 0) {
      corpsA.position = corpsA.position.ajouter(
        correction.multiplier(inverseMasseA)
        );

      corpsA.calculerDonneesDerivees(); // Mise à jour de la transformation après déplacement
    }

    if (inverseMasseB > 0) {
      corpsB.position = corpsB.position.soustraire(
        correction.multiplier(inverseMasseB)
        );

      corpsB.calculerDonneesDerivees(); // Idem pour le corps B
    }
  }
}
