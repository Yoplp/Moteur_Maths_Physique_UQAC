class Plan extends Primitive {

  Vecteur3D point;
  Vecteur3D normale;
  
  Plan(Vecteur3D point, Vecteur3D normale) {
    super(null);
    this.point = point;
    this.normale = normale.normaliser();
  }
  
  // t = n · (Q − P)
  float distanceSignee(Vecteur3D q) {
    return normale.scalaire(q.soustraire(point));
  }
  
  // R = Q − tn
  Vecteur3D projeter(Vecteur3D q) {
    return q.soustraire(normale.multiplier(distanceSignee(q)));
  }
  
}

























}
