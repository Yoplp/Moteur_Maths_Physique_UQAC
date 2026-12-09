
class TestMatrices {
  final float EPSILON = 0.0001f;
  boolean tousLesTestsReussis = true;

  boolean runTests() {
    tousLesTestsReussis = true;
    println("---- DEBUT TESTS UNITAIRES Matrix3 / Matrix4 / Quaternion ----");
    testMatrix3Identite();
    testMatrix3Produit();
    testMatrix3ProduitVecteur();
    testMatrix3Transposee();
    testMatrix3Determinant();
    testMatrix3Inverse();
    testMatrix3InverseSinguliere();
    testMatrix3TenseurBoite();

    testMatrix4Point();

    testQuaternionHamilton();
    testQuaternionNormaliser();
    testQuaternionVersMatrice();
    testQuaternionIntegrationCours();
    println("---- FIN TESTS UNITAIRES Matrix3 / Matrix4 / Quaternion ----");
    return tousLesTestsReussis;
  }

  //  Matrix3 
  void testMatrix3Identite() {
    Vecteur3D v = new Vecteur3D(1, -2, 3);
    verifierVecteur("testMatrix3Identite", v, new Matrix3().mult(v));    // I v = v
  }

  void testMatrix3Produit() {
    Matrix3 a = new Matrix3(1, 2, 0,
                            0, 1, 0,
                            2, 0, 1);
    Matrix3 b = new Matrix3(1, 0, 1,
                            0, 2, 0,
                            1, 1, 0);
    // ligne 3 de A . colonnes de B : (2+0+1, 0+0+1, 2+0+0) = (3, 1, 2)
    Matrix3 attendu = new Matrix3(1, 4, 1,
                                  0, 2, 0,
                                  3, 1, 2);
    verifierMatrix3("testMatrix3Produit", attendu, a.mult(b));
  }

  void testMatrix3ProduitVecteur() {
    Matrix3 a = new Matrix3(1, 2, 0,
                            0, 1, 0,
                            2, 0, 1);
    Vecteur3D attendu = new Vecteur3D(5, 2, 5);     // (1+4+0, 0+2+0, 2+0+3)
    verifierVecteur("testMatrix3ProduitVecteur", attendu, a.mult(new Vecteur3D(1, 2, 3)));
  }

  void testMatrix3Transposee() {
    Matrix3 a = new Matrix3(1, 2, 0,
                            0, 1, 0,
                            2, 0, 1);
    Matrix3 attendu = new Matrix3(1, 0, 2,
                                  2, 1, 0,
                                  0, 0, 1);
    verifierMatrix3("testMatrix3Transposee", attendu, a.transposee());
  }

  void testMatrix3Determinant() {
    Matrix3 m = new Matrix3(2, 0, 1,
                            1, 3, 2,
                            1, 1, 2);
    // 2 (3*2 - 2*1) - 0 + 1 (1*1 - 3*1) = 8 - 2 = 6
    verifierFloat("testMatrix3Determinant", 6, m.determinant());
  }

  void testMatrix3Inverse() {
    Matrix3 m = new Matrix3(2, 0, 1,
                            1, 3, 2,
                            1, 1, 2);
    Matrix3 inv = m.inverse();
    verifierMatrix3("testMatrix3Inverse (M M^-1 = I)", new Matrix3(), m.mult(inv));
    verifierMatrix3("testMatrix3Inverse (M^-1 M = I)", new Matrix3(), inv.mult(m));
  }

  void testMatrix3InverseSinguliere() {
    Matrix3 s = new Matrix3(1, 2, 3,
                            2, 4, 6,       // ligne 2 = 2 x ligne 1 : déterminant nul
                            1, 1, 1);
    boolean exceptionLancee = false;
    try {
      s.inverse();
    } catch (ArithmeticException e) {
      exceptionLancee = true;
    }
    verifier("testMatrix3InverseSinguliere", exceptionLancee, "aucune exception pour une matrice singulière");
  }


  void testMatrix3TenseurBoite() {
    // M = 3, demi-dimensions (1, 2, 3) : Ixx = 1 (4 + 9), Iyy = 1 (1 + 9), Izz = 1 (1 + 4)
    Matrix3 attendu = new Matrix3(13, 0, 0,
                                  0, 10, 0,
                                  0, 0, 5);
    verifierMatrix3("testMatrix3TenseurBoite", attendu, new Matrix3().setTenseurBoite(3, new Vecteur3D(1, 2, 3)));
  }

  //  Matrix4 

  // Rotation de 90° autour de z suivie d'une translation de (10, 0, 0)
  Matrix4 rotation90zTranslation() {
    return new Quaternion().setAxeAngle(new Vecteur3D(0, 0, 1), HALF_PI).toMatrix4(new Vecteur3D(10, 0, 0));
  }

  void testMatrix4Point() {
    // (1, 0, 0) -> rotation -> (0, 1, 0) -> translation -> (10, 1, 0)
    verifierVecteur("testMatrix4Point", new Vecteur3D(10, 1, 0), rotation90zTranslation().mult(new Vecteur3D(1, 0, 0)));
  }



  //  Quaternion
  void testQuaternionHamilton() {
    Quaternion i = new Quaternion(0, 1, 0, 0);
    Quaternion j = new Quaternion(0, 0, 1, 0);
    verifierQuaternion("testQuaternionHamilton (i j = k)", new Quaternion(0, 0, 0, 1), i.mult(j));
    verifierQuaternion("testQuaternionHamilton (j i = -k)", new Quaternion(0, 0, 0, -1), j.mult(i));
    verifierQuaternion("testQuaternionHamilton (i i = -1)", new Quaternion(-1, 0, 0, 0), i.mult(i));
  }

  void testQuaternionNormaliser() {
    Quaternion q = new Quaternion(1, 1, 1, 1).normaliser();
    verifierQuaternion("testQuaternionNormaliser", new Quaternion(0.5, 0.5, 0.5, 0.5), q);
    verifierFloat("testQuaternionNormaliser (norme)", 1, q.norme());
  }

  void testQuaternionAxeAngle() {
    // 180° autour de z, avec un axe non unitaire : [cos 90°, sin 90° (0, 0, 1)] = [0, (0, 0, 1)]
    Quaternion q = new Quaternion().setAxeAngle(new Vecteur3D(0, 0, 2), PI);
    verifierQuaternion("testQuaternionAxeAngle", new Quaternion(0, 0, 0, 1), q);
  }

  void testQuaternionVersMatrice() {
    // 90° autour de z : la matrice doit envoyer x sur y et laisser z fixe
    Matrix3 r = new Quaternion().setAxeAngle(new Vecteur3D(0, 0, 1), HALF_PI).toMatrix3();
    verifierVecteur("testQuaternionVersMatrice (x -> y)", new Vecteur3D(0, 1, 0), r.mult(new Vecteur3D(1, 0, 0)));
    verifierVecteur("testQuaternionVersMatrice (z fixe)", new Vecteur3D(0, 0, 5), r.mult(new Vecteur3D(0, 0, 5)));
    Matrix3 r2 = new Quaternion().setAxeAngle(new Vecteur3D(1, 2, 3), 1.1).toMatrix3();
    verifier("testQuaternionVersMatrice (orthonormale)", r2.estOrthonormale(EPSILON), "R R^T != I");
    verifierFloat("testQuaternionVersMatrice (det = 1)", 1, r2.determinant());
  }

  void testQuaternionIntegrationCours() {
    // Exemple du cours (ch. 8) : q = 1/2 [1 1 1 1], w = (0, pi, 0) pendant 2 s
    //   q' = q + 1/2 [0, w] q dt = 1/2 [1 - pi, 1 + pi, 1 + pi, 1 - pi], puis normalisation
    Quaternion q = new Quaternion(0.5, 0.5, 0.5, 0.5);
    q.integrer(new Vecteur3D(0, PI, 0), 2);
    Quaternion attendu = new Quaternion(1 - PI, 1 + PI, 1 + PI, 1 - PI).normaliser();
    verifierQuaternion("testQuaternionIntegrationCours", attendu, q);
  }

  //  Vérifications-
  void verifier(String nomTest, boolean condition, String detailEchec) {
    if (condition) {
      println("[SUCCÈS] " + nomTest);
    } else {
      println("[ÉCHEC] " + nomTest + " | " + detailEchec);
      tousLesTestsReussis = false;
    }
  }

  void verifierFloat(String nomTest, float attendu, float actuel) {
    verifier(nomTest, abs(attendu - actuel) < EPSILON, "Attendu: " + attendu + ", Obtenu: " + actuel);
  }

  void verifierVecteur(String nomTest, Vecteur3D attendu, Vecteur3D actuel) {
    boolean ok = abs(attendu.x - actuel.x) < EPSILON
              && abs(attendu.y - actuel.y) < EPSILON
              && abs(attendu.z - actuel.z) < EPSILON;
    verifier(nomTest, ok, "Attendu: " + attendu + ", Obtenu: " + actuel);
  }

  void verifierMatrix3(String nomTest, Matrix3 attendu, Matrix3 actuel) {
    verifier(nomTest, attendu.egale(actuel, EPSILON), "Attendu:\n" + attendu + "Obtenu:\n" + actuel);
  }

  void verifierMatrix4(String nomTest, Matrix4 attendu, Matrix4 actuel) {
    verifier(nomTest, attendu.egale(actuel, EPSILON), "Attendu:\n" + attendu + "Obtenu:\n" + actuel);
  }

  void verifierQuaternion(String nomTest, Quaternion attendu, Quaternion actuel) {
    verifier(nomTest, attendu.egale(actuel, EPSILON), "Attendu: " + attendu + ", Obtenu: " + actuel);
  }
}
