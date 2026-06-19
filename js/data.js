const apps = [
  {
    id: "biblio-haiti",
    name: "Biblio-Haïti",
    logo: "asset/screenshot/biblio-haiti/logo.png", 
    color: "transparent",
    cat: "education", tagLabel: "Éducation",
    desc: "Votre bibliothèque numérique pour la littérature haïtienne et la connaissance. Explorez des milliers de livres, participez à des quiz interactifs et améliorez vos habitudes de lecture avec un suivi quotidien. Emportez toute la culture haïtienne dans votre poche !",
    version: "v1.0.0", size: "35 Mo",
    url: "app/bibliohaiti.apk",
    screenshots: [
      "asset/screenshot/biblio-haiti/Screenshot_20260619_160726.jpg",
      "asset/screenshot/biblio-haiti/Screenshot_20260619_160734.jpg",
      "asset/screenshot/biblio-haiti/Screenshot_20260619_160747.jpg",
      "asset/screenshot/biblio-haiti/Screenshot_20260619_160905.jpg",
      "asset/screenshot/biblio-haiti/Screenshot_20260619_160910.jpg"
    ]
  }
];

// Pour le rendre exportable si jamais on utilise des modules, sinon il reste dans le scope global
if (typeof module !== 'undefined' && module.exports) {
  module.exports = apps;
}
