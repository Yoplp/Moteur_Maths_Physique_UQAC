abstract class Primitive {
  CorpsRigide corps;
  
  Primitive(CorpsRigide corps) {
    this.corps = corps;
  }
  
  boolean estFixe() {
    return corps == null || corps.inverseMasse <= 0;
  }
  
}
