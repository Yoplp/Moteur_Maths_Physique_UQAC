class CollisionData {
  // Ensemble des contacts générés pendant un pas de simulation

  ArrayList<Contact> contacts = new ArrayList<Contact>();

  float restitution = 0.4f; // Coefficient de restitution commun aux contacts (0 = sans rebond, 1 = élastique)
  float frottement = 0.5f;  // Coefficient de frottement commun aux contacts (0 = glace)

  // Ajoute un contact détecté pendant la phase restreinte
  void ajouterContact(Contact contact) {
    contact.frottement = frottement;
    contacts.add(contact);
  }

  // Réinitialise les contacts avant une nouvelle détection
  void vider() {
    contacts.clear();
  }

  int getNombreContacts() {
    return contacts.size();
  }
}
