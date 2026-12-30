# Le jeu se fige à l'arrivée (avis de l'utilisateur sur la v20, 30/12, 15:09 UTC)

« Les hauts faits, c'est très bien. » Mais « il y a un problème de performance : quand je tape le drapeau et que je gagne un haut fait, le jeu, il freeze. »

**Ce qu'il veut** : aucun arrêt visible quand on touche le drapeau, haut fait ou pas. Même apparence qu'en v20.

**Vu dans sa partie 1e49b8** (v20, 932x476 ; relevé de l'administrateur) : arrivée à 28,55 s avec des hauts faits, 29 images par seconde en moyenne sur ces dix secondes ; arrivée à 72,24 s sans haut fait nouveau, 60.

**Lu dans le code** (par l'administrateur) : `_end()` appelle `show_result()` et `_set_cards()` à l'image même où la bille touche le mât. Chaque `FeatCard` y crée un `UraviPicture` : une scène d'atelier, un `SubViewport` 3D, la matière de l'Uravi (`Balls.get_look`), puis un dessin 3D avec compilation des matières. `set_look` repasse aussi à chaque `_lay_cards`. Ce qui pèse le plus : à mesurer.

**Idée, à confirmer par la mesure** : des images de billes toutes faites, produites à la construction et rangées dans le jeu ; ou les préparer derrière l'écran de chargement. Regarder aussi l'écriture de la mémoire (un `_save` par haut fait) et la fête du mât.

**Essai suffisant** : la durée de la pire image à l'arrivée, au navigateur, avant et après, avec zéro, trois et six hauts faits, mémoire vide à chaque fois (la première fois compte : les matières s'y compilent). Une image des cartes en 932x476, pour voir que rien n'a changé. Dire que notre machine n'est pas son téléphone. Pas de grand contrôle.

**Leçon à noter dans `docs/developpeur/performance.md`** : rien de lourd ne se crée pendant qu'on joue.
