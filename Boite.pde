// Boîte pleine (pavé) : corps rigide avec le tenseur d'inertie d'une boîte autour de son centre de masse
class Boite extends Primitive {
  Vecteur3D demiDimensions;
  float rayonSphereEnglobante;

  Boite(float masse, Vecteur3D demiDimensions, Vecteur3D position) {
    super(new CorpsRigide(masse, new Matrix3().setTenseurBoite(masse, demiDimensions), position));
    this.demiDimensions = demiDimensions;
    this.rayonSphereEnglobante = demiDimensions.normeEuclidienne();   // sqrt(a² + b² + c²)
  }
  
  // Sphère englobante centrée sur la position actuelle du corps rigide
  SphereEnglobante getSphere() {
    return new SphereEnglobante(corps.position, rayonSphereEnglobante);
  }
  
  // Les 8 coins de la boîte en repère monde
  Vecteur3D[] getSommets() {
    Vecteur3D[] sommets = new Vecteur3D[8];
    for (int i = 0; i < 8; i++) {
      Vecteur3D local = new Vecteur3D(((i & 1) == 0 ? -1 : 1) * demiDimensions.x,
                                      ((i & 2) == 0 ? -1 : 1) * demiDimensions.y,
                                      ((i & 4) == 0 ? -1 : 1) * demiDimensions.z);
      sommets[i] = corps.pointLocalVersMonde(local);
    }
    return sommets;
  }

  // Dessine la boîte avec notre propre Matrix4 
  void afficher(int opacite) {
    float a = demiDimensions.x, b = demiDimensions.y, c = demiDimensions.z;
    pushMatrix();
    corps.transformation.appliquer();
    stroke(20);
    strokeWeight(2);
    beginShape(QUADS);
    fill(230, 70, 70, opacite);       
    vertex(-a, -b, c); vertex(a, -b, c); vertex(a, b, c); vertex(-a, b, c);
    fill(70, 200, 90, opacite);       
    vertex(a, -b, -c); vertex(-a, -b, -c); vertex(-a, b, -c); vertex(a, b, -c);
    fill(70, 120, 230, opacite);      
    vertex(a, -b, c); vertex(a, -b, -c); vertex(a, b, -c); vertex(a, b, c);
    fill(240, 200, 60, opacite);      
    vertex(-a, -b, -c); vertex(-a, -b, c); vertex(-a, b, c); vertex(-a, b, -c);
    fill(200, 90, 220, opacite);      
    vertex(-a, b, c); vertex(a, b, c); vertex(a, b, -c); vertex(-a, b, -c);
    fill(80, 210, 220, opacite);      
    vertex(-a, -b, -c); vertex(a, -b, -c); vertex(a, -b, c); vertex(-a, -b, c);
    endShape();
    popMatrix();
  }

  // Les 3 axes locaux de la boîte dans le repère monde (colonnes de la matrice de rotation)
  Vecteur3D[] getAxes() {
    return new Vecteur3D[] {
      corps.transformation.getAxe(0),
      corps.transformation.getAxe(1),
      corps.transformation.getAxe(2)
    };
  }

  // Demi-intervalle de projection de la boîte sur un axe unitaire (utilisé par le SAT)
  float projeterSurAxe(Vecteur3D axe) {
    Vecteur3D[] axes = getAxes();

    // r = a|n · ux| + b|n · uy| + c|n · uz|
    return demiDimensions.x * abs(axe.scalaire(axes[0]))
        + demiDimensions.y * abs(axe.scalaire(axes[1]))
        + demiDimensions.z * abs(axe.scalaire(axes[2]));
  }
}
