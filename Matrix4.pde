class Matrix4 {
  float[] m = new float[12];

  // ---------- Constructeurs ----------
  Matrix4() {  // identité
    setIdentite();
  }


  // ---------- Initialisation ----------
  Matrix4 setIdentite() {
    for (int i = 0; i < 12; i++) m[i] = 0;
    m[0] = 1; m[5] = 1; m[10] = 1;
    return this;
  }

  /** Transformation corps rigide : rotation q suivie de la translation pos (objet -> monde). */
  Matrix4 setOrientationEtPosition(Quaternion q, Vecteur3D pos) {
    setMatrix3(q.toMatrix3());
    return setTranslation(pos);
  }

  Matrix4 setMatrix3(Matrix3 R) {
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) m[4 * i + j] = R.m[3 * i + j];
    }
    return this;
  }

  Matrix4 setTranslation(Vecteur3D t) {
    m[3] = t.x; m[7] = t.y; m[11] = t.z;
    return this;
  }


  // ---------- Accès ----------
  Matrix3 getMatrix3() {
    return new Matrix3(m[0], m[1], m[2],
                       m[4], m[5], m[6],
                       m[8], m[9], m[10]);
  }

  /** i-ème colonne de la partie linéaire (0, 1, 2 : axes de l'objet dans le repère monde). */
  Vecteur3D getAxe(int i) {
    return new Vecteur3D(m[i], m[4 + i], m[8 + i]);
  }
  
  // Transforme un POINT (position) : R p + t.
  Vecteur3D mult(Vecteur3D p) {
    return new Vecteur3D(
      m[0] * p.x + m[1] * p.y + m[2] * p.z + m[3],
      m[4] * p.x + m[5] * p.y + m[6] * p.z + m[7],
      m[8] * p.x + m[9] * p.y + m[10] * p.z + m[11]
    );
  }

  // ---------- Intégration avec Processing ----------
  /** Multiplie la matrice courante de Processing par celle-ci (à utiliser entre pushMatrix()/popMatrix()). */
  void appliquer() {
    applyMatrix(m[0], m[1], m[2], m[3],
                m[4], m[5], m[6], m[7],
                m[8], m[9], m[10], m[11],
                0, 0, 0, 1);
  }

  // ---------- Comparaison / affichage (utilisés par les tests) ----------
  boolean egale(Matrix4 o, float eps) {
    for (int i = 0; i < 12; i++) if (abs(m[i] - o.m[i]) > eps) return false;
    return true;
  }

  String toString() {
    String s = "";
    for (int i = 0; i < 3; i++) {
      s += "| " + nf(m[4 * i], 0, 4) + "  " + nf(m[4 * i + 1], 0, 4) + "  "
         + nf(m[4 * i + 2], 0, 4) + "  " + nf(m[4 * i + 3], 0, 4) + " |\n";
    }
    return s + "| 0.0000  0.0000  0.0000  1.0000 |\n";
  }

}
