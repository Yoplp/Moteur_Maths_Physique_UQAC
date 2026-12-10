class ResolveurContact {
  // Résolution des contacts générés pendant la phase restreinte

  int iterations = 8; // Nombre de passes pour propager les impulsions entre les corps

  // Plusieurs passes de résolution des vélocités pour les contacts simultanés
  void resoudreVelocites(CollisionData data) {
    for (int i = 0; i < iterations; i++) {
      for (Contact contact : data.contacts) {
        contact.resoudreVelocite();
      }
    }
  }

  // Correction des positions : un seul contact (le plus profond) par paire
  void resoudrePenetrations(CollisionData data) {
    // Mémorise les paires déjà corrigées pendant cette passe
    ArrayList<Contact> contactsTraites =
      new ArrayList<Contact>();

    for (Contact contact : data.contacts) {
      boolean dejaTraite = false;

      for (Contact precedent : contactsTraites) {
        if (memePaire(contact, precedent)) {
          dejaTraite = true;
          break;
        }
      }

      if (dejaTraite) {
        continue;
      }

      // Recherche de la pénétration maximale parmi les contacts de la paire
      Contact plusProfond = contact;

      for (Contact autre : data.contacts) {
        if (
          memePaire(contact, autre)
          && autre.penetration > plusProfond.penetration
          ) {
          plusProfond = autre;
        }
      }

      // Évite de cumuler les corrections des différents sommets d'une même paire
      plusProfond.resoudrePenetration();
      contactsTraites.add(plusProfond);
    }
  }

  // Compare les références des corps (même ordre A/B ; un seul plan fixe supposé)
  boolean memePaire(Contact a, Contact b) {
    return a.corpsA == b.corpsA
      && a.corpsB == b.corpsB;
  }
}
