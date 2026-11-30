# Calculatrice (`calc_vault`)

Lanceur furtif mono-application pour iOS 26 basé sur l'architecture d'exécution native de LiveContainer / ZSign :

- **Ouverture directe sur le leurre Calculatrice iOS 26** : aucun menu, aucun onglet, aucun écran suspect au lancement. La calculatrice est 100 % fonctionnelle (opérations enchaînées, pourcentages, glisser pour effacer un chiffre, historique local des vrais calculs).
- **Lancement instantané sans aucun menu (`Code App + =`)** : saisir votre code secret principal suivi de `=` efface l'affichage et lance immédiatement le binaire Mach-O de l'unique `.ipa` masquée en plein écran (pré-signée avec ZSign dès son import).
- **Console d'administration secrète (`Code Admin + =`)** : saisir votre second code « Admin » suivi de `=` ouvre le panneau caché permettant d'importer ou remplacer l'unique fichier `.ipa` / `.tipa`, configurer votre certificat développeur JIT-Less (`.p12` ou SideStore), injecter des tweaks (`.dylib` / `.deb`), choisir le thème (`Automatique`, `Clair`, `Sombre`) ou modifier vos deux codes.
- **Retour automatique au leurre** : à chaque fermeture de l'application, la réouverture revient systématiquement sur la Calculatrice.
