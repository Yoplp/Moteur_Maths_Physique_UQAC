// Sphère qui entoure un objet, pour la phase élargie de la détection des collisions

class SphereEnglobante {

  Vecteur3D centre;
  float rayon; 
  
  SphereEnglobante(Vecteur3D centre, float rayon) {
    this.centre = centre;
    this.rayon = rayon;
  }
  
  // Deux sphères se chevauchent si dist(c1, c2) < r1 + r2.
  boolean chevauche(SphereEnglobante autre) {
    float sommeRayons = rayon + autre.rayon;
    return centre.soustraire(autre.centre).normeCarre() < sommeRayons * sommeRayons;
  }
  
  boolean tientDansCube(Vecteur3D centreCube, float demiCote) {
    Vecteur3D ecart = centre.soustraire(centreCube);
    float limite = demiCote - rayon;
    return abs(ecart.x) <= limite && abs(ecart.y) <= limite && abs(ecart.z) <= limite;
  }
  
  void afficher() {
    pushMatrix();
      translate(centre.x, centre.y, centre.z);
      noFill();
      stroke(60, 60, 60, 90);
      strokeWeight(1);
      sphere(rayon);
    popMatrix();
  }
  
}
