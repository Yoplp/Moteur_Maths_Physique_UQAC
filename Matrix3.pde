  class Matrix3 {
    float[] m = new float[9];
  
    // ---------- Constructeurs ----------
    Matrix3() {  // identité
      setIdentite();
    }
  
    Matrix3(float m00, float m01, float m02,
            float m10, float m11, float m12,
            float m20, float m21, float m22) {
      set(m00, m01, m02, m10, m11, m12, m20, m21, m22);
    }
  
    // ---------- Initialisation ----------
    Matrix3 set(float m00, float m01, float m02,
                float m10, float m11, float m12,
                float m20, float m21, float m22) {
      m[0] = m00; m[1] = m01; m[2] = m02;
      m[3] = m10; m[4] = m11; m[5] = m12;
      m[6] = m20; m[7] = m21; m[8] = m22;
      return this;
    }
  
    Matrix3 setIdentite() {
      return set(1, 0, 0, 0, 1, 0, 0, 0, 1);
    }
  
    // Matrice de rotation qui correspond à un quaternion. */
    Matrix3 setOrientation(Quaternion q) {
      float w = q.w, x = q.x, y = q.y, z = q.z;
      return set(
        1 - 2 * (y * y + z * z), 2 * (x * y - z * w),     2 * (x * z + y * w),
        2 * (x * y + z * w),     1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
        2 * (x * z - y * w),     2 * (y * z + x * w),     1 - 2 * (x * x + y * y)
      );
    }
    
  
    // ---------- Tenseurs d'inertie (autour du centre de masse) ----------
    /** Boîte pleine de masse M, de demi-dimensions (a, b, c) : Ixx = M/3 (b² + c²), etc. */
    Matrix3 setTenseurBoite(float masse, Vecteur3D demiDim) {
      float a2 = demiDim.x * demiDim.x, b2 = demiDim.y * demiDim.y, c2 = demiDim.z * demiDim.z;
      return set(masse / 3 * (b2 + c2), 0, 0,
                 0, masse / 3 * (a2 + c2), 0,
                 0, 0, masse / 3 * (a2 + b2));
    }
  
  
    /**
     * Tenseur exprimé dans le repère monde à partir du tenseur local (this) :
     *     J_monde = R J R^T       (idem pour l'inverse : J^-1_monde = R J^-1 R^T)
     */
    Matrix3 versRepereMonde(Matrix3 R) {
      return R.mult(this).mult(R.transposee());
    }
  
    // Produit matriciel
    Matrix3 mult(Matrix3 o) {
      Matrix3 r = new Matrix3();
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          float somme = 0;
          for (int k = 0; k < 3; k++) somme += m[3 * i + k] * o.m[3 * k + j];
          r.m[3 * i + j] = somme;
        }
      }
      return r;
    }
  
    // matrice * vecteur
    Vecteur3D mult(Vecteur3D v) {
      return new Vecteur3D(
        m[0] * v.x + m[1] * v.y + m[2] * v.z,
        m[3] * v.x + m[4] * v.y + m[5] * v.z,
        m[6] * v.x + m[7] * v.y + m[8] * v.z
      );
    }
  
    //Calcul de la transposée
    Matrix3 transposee() {
      return new Matrix3(m[0], m[3], m[6],
                         m[1], m[4], m[7],
                         m[2], m[5], m[8]);
    }
  
    // Calcul du déterminant
    float determinant() {
      return m[0] * (m[4] * m[8] - m[5] * m[7])
           - m[1] * (m[3] * m[8] - m[5] * m[6])
           + m[2] * (m[3] * m[7] - m[4] * m[6]);
    }
  
    // Calcul de l'inverse de la matrice
    Matrix3 inverse() {
      float det = determinant();
      if (abs(det) < 1e-12f) throw new ArithmeticException("Matrice singulière : inverse impossible");
      float inv = 1 / det;
      return new Matrix3(
        (m[4] * m[8] - m[5] * m[7]) * inv, (m[2] * m[7] - m[1] * m[8]) * inv, (m[1] * m[5] - m[2] * m[4]) * inv,
        (m[5] * m[6] - m[3] * m[8]) * inv, (m[0] * m[8] - m[2] * m[6]) * inv, (m[2] * m[3] - m[0] * m[5]) * inv,
        (m[3] * m[7] - m[4] * m[6]) * inv, (m[1] * m[6] - m[0] * m[7]) * inv, (m[0] * m[4] - m[1] * m[3]) * inv
      );
    }
    
    // ---------- Comparaison / affichage (utilisés par les tests) ----------
    // Vrai si M * M^T = I (colonnes orthonormées), à eps près : c'est le cas d'une matrice de rotation
    boolean estOrthonormale(float eps) {
      return mult(transposee()).egale(new Matrix3(), eps);
    }
    
    boolean egale(Matrix3 o, float eps) {
      for (int i = 0; i < 9; i++) if (abs(m[i] - o.m[i]) > eps) return false;
      return true;
    }
    
    String toString() {
      String s = "";
      for (int i = 0; i < 3; i++) {
        s += "| " + nf(m[3 * i], 0, 4) + "  " + nf(m[3 * i + 1], 0, 4) + "  " + nf(m[3 * i + 2], 0, 4) + " |\n";
      }
      return s;
    }
  
}
