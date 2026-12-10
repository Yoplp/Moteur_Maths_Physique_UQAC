
//   Linéaire     : position p, vélocité v,           a     = g + F / m
//   Rotationnel  : orientation q, vélocité angulaire w, alpha = J^-1 * tau
//
// F et tau sont accumulés pendant le pas de temps (principe de d'Alembert : F = somme des Fi,
// tau = somme des tau_i), puis consommés par integrer().
class CorpsRigide {
  // Linéaire 
  float inverseMasse;
  Vecteur3D position;              
  Vecteur3D velocite;
  Vecteur3D acceleration;          
  float amortissementLineaire;     

  // Rotationnel 
  Quaternion orientation;
  Vecteur3D rotation;              // vélocité angulaire w rad/s
  float amortissementAngulaire;    
  Matrix3 tenseurInverseLocal;     // J^-1 dans le repère de l'objet

  // Transformations
  Matrix4 transformation;          // objet -> monde (rotation R puis translation p)
  Matrix3 tenseurInverseMonde;     // J^-1 monde = R J^-1 R^T

  // Accumulateurs 
  Vecteur3D forceAccumulee;
  Vecteur3D torqueAccumule;

  CorpsRigide(float masse, Matrix3 tenseurInertieLocal, Vecteur3D position) {
    this.inverseMasse = (masse <= 0) ? 0 : 1 / masse;
    this.tenseurInverseLocal = (inverseMasse == 0)
      ? new Matrix3(0, 0, 0,
                    0, 0, 0,
                    0, 0, 0)
      : tenseurInertieLocal.inverse(); // Si masse nulle on remplace par une matrice nulle pour éviter une exception de inverse()
    this.position = position;
    this.velocite = new Vecteur3D(0, 0, 0);
    this.acceleration = new Vecteur3D(0, 0, 0);
    this.orientation = new Quaternion();
    this.rotation = new Vecteur3D(0, 0, 0);
    this.amortissementLineaire = 1;
    this.amortissementAngulaire = 1;
    viderAccumulateurs();
    calculerDonneesDerivees();
  }

  // appelé dès que la position ou l'orientation change.
  void calculerDonneesDerivees() {
    orientation.normaliser();
    transformation = orientation.toMatrix4(position); // Matrice de transformation [R | T]
    tenseurInverseMonde = tenseurInverseLocal.versRepereMonde(transformation.getMatrix3()); // Calcul J_Monde = R x J^-1 x R^-1 (R matrice de rotation)
  }


  // appliquée au centre de masse
  void ajouterForce(Vecteur3D force) {
    forceAccumulee = forceAccumulee.ajouter(force);
  }

  // appliquée en un point du monde (rotation induite)
  void ajouterForceAuPoint(Vecteur3D force, Vecteur3D pointMonde) {
    Vecteur3D r = pointMonde.soustraire(position); // Bras de levier (distance entre le point de contact et le centre de masse)
    forceAccumulee = forceAccumulee.ajouter(force); // Force appliqueé pour déplacer l'objet
    torqueAccumule = torqueAccumule.ajouter(r.produitVectoriel(force)); // τ = r × F (force de rotation)
  }

  void viderAccumulateurs() {
    forceAccumulee = new Vecteur3D(0, 0, 0);
    torqueAccumule = new Vecteur3D(0, 0, 0);
  }

  // Changements de repère
    Vecteur3D pointLocalVersMonde(Vecteur3D pointLocal) {
    return transformation.mult(pointLocal);
  }

  // Intégrateur
  void integrer(float dt) {
    if (inverseMasse <= 0) {         // masse infinie : le corps ne bouge pas
      viderAccumulateurs();
      return;
    }

    //  Accélérations linéaire et angulaire
    Vecteur3D a = acceleration.ajouter(forceAccumulee.multiplier(inverseMasse));
    Vecteur3D alpha = tenseurInverseMonde.mult(torqueAccumule); // α = J^-1 x τ

    //  Vélocités : v = v * amort^dt + a dt   et   w = w * amort^dt + alpha dt
    velocite = velocite.multiplier(pow(amortissementLineaire, dt)).ajouter(a.multiplier(dt));
    rotation = rotation.multiplier(pow(amortissementAngulaire, dt)).ajouter(alpha.multiplier(dt)); // ω' = ω + α · Δt (cours 8 page 5)

    //  Position et orientation : p = p + v x dt   et   q = q + 1/2 [0, w] q dt (puis normalisation)
    position = position.ajouter(velocite.multiplier(dt));
    orientation.integrer(rotation, dt); // q = q + 1/2[0, w] x q x dt

    //  Matrice de transformation et tenseur d'inertie monde pour le prochain pas
    calculerDonneesDerivees();

    //  Les forces ont été consommées par ce pas de temps
    viderAccumulateurs();
  }

  // Impulsion appliquée directement aux vélocités, sans intégration sur dt
  void ajouterImpulsionAuPoint(
    Vecteur3D impulsion,
    Vecteur3D pointMonde
  ) {
    if (inverseMasse <= 0) {
      return;
    }

    Vecteur3D r = pointMonde.soustraire(position);

    // Modification de la vélocité linéaire : v' = v + m^-1 * J
    velocite = velocite.ajouter(
      impulsion.multiplier(inverseMasse)
    );

    // Modification de la vélocité angulaire : w' = w + I^-1 * (r × J)
    rotation = rotation.ajouter(
      tenseurInverseMonde.mult(
        r.produitVectoriel(impulsion)
      )
    );
  }

  // Vélocité d'un point du corps dans le repère monde : vC = v + w × r
  Vecteur3D getVelociteAuPoint(Vecteur3D pointMonde) {
    Vecteur3D r = pointMonde.soustraire(position);

    return velocite.ajouter(
      rotation.produitVectoriel(r)
    );
  }
}
