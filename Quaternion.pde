class Quaternion {
  float w = 1, x = 0, y = 0, z = 0;

  // ---------- Constructeurs ----------
  Quaternion() { }  // identité

  Quaternion(float w, float x, float y, float z) {
    this.w = w; this.x = x; this.y = y; this.z = z;
  }


  // ---------- Initialisation ----------
  Quaternion set(float w, float x, float y, float z) {
    this.w = w; this.x = x; this.y = y; this.z = z;
    return this;
  }

  Quaternion setIdentite() {
    return set(1, 0, 0, 0);
  }

  // Rotation d'un angle (radians) autour d'un axe (pas nécessairement unitaire). 
  Quaternion setAxeAngle(Vecteur3D axe, float angle) {
    float longueur = axe.normeEuclidienne();
    if (longueur < 1e-8f) return setIdentite();
    float demi = angle / 2;
    float s = sin(demi) / longueur;
    return set(cos(demi), axe.x * s, axe.y * s, axe.z * s);
  }


  float normeCarree() {
    return w * w + x * x + y * y + z * z;
  }

  float norme() {
    return sqrt(normeCarree());
  }

  // Normalise en place
  Quaternion normaliser() {
    float n = norme();
    if (n < 1e-12f) return setIdentite();
    float inv = 1 / n;
    w *= inv; x *= inv; y *= inv; z *= inv;
    return this;
  }

  // ---------- Opérations ----------

  /**
   * Produit de Hamilton this * q :
   * [w1 w2 - v1.v2 ; w1 v2 + w2 v1 + v1 x v2]
   * Non commutatif. Pour les rotations : applique d'abord q, puis this.
   */
  Quaternion mult(Quaternion q) {
    return new Quaternion(
      w * q.w - x * q.x - y * q.y - z * q.z,
      w * q.x + x * q.w + y * q.z - z * q.y,
      w * q.y - x * q.z + y * q.w + z * q.x,
      w * q.z + x * q.y - y * q.x + z * q.w
    );
  }

  Quaternion mult(float s) {
    return new Quaternion(w * s, x * s, y * s, z * s);
  }

  /**
   * Mise à jour de l'orientation avec une vélocité angulaire constante omega (rad/s) pendant dt :
   *     q(t+dt) = q(t) + 1/2 * [0, omega] * q(t) * dt     puis normalisation.
   * Modifie this.
   */
  Quaternion integrer(Vecteur3D omega, float dt) {
    Quaternion w_q = new Quaternion(0, omega.x, omega.y, omega.z);
    Quaternion dq = w_q.mult(this).mult(0.5f * dt);
    w += dq.w; x += dq.x; y += dq.y; z += dq.z;
    return normaliser();
  }

  // ---------- Conversions ----------
  Matrix3 toMatrix3() {
    Matrix3 R = new Matrix3();
    return R.setOrientation(this);
  }

  Matrix4 toMatrix4(Vecteur3D position) {
    Matrix4 M = new Matrix4();
    return M.setOrientationEtPosition(this, position);
  }

  boolean egale(Quaternion q, float eps) {
    return abs(w - q.w) < eps && abs(x - q.x) < eps && abs(y - q.y) < eps && abs(z - q.z) < eps;
  }

  String toString() {
    return "[" + nf(w, 0, 4) + " | " + nf(x, 0, 4) + ", " + nf(y, 0, 4) + ", " + nf(z, 0, 4) + "]";
  }
}
