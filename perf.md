# INF2171 — TP3 : banc d'essai Fibonacci / Pell (`perf.s`)

**Auteur** : Aimé Oluwatobi Houngbo

## 1. Fichiers remis

| Fichier | Contenu |
|---|---|
| `perf.s` | programme source (RISC-V 64 bits, RARS) |
| `sorties_fibonacci.txt` | sorties du programme pour n = 2, 5, 10, 15, 20, 25 (bloc Fibonacci) |
| `sorties_pell.txt` | sorties du programme pour n = 2, 5, 10, 15, 20, 25 (bloc Pell) |
| `perf_TP3.xlsx` | tableaux, graphiques (axe Y en puissances de 2) et explication |
| `perf.md` | ce rapport |

## 2. Exécution

```
java -jar rars.jar rv64 perf.s pa n
```

`n` est un entier naturel. Sans argument, avec plusieurs arguments ou avec un
argument non numérique, le programme affiche
`erreur : il faut un seul argument, un entier naturel`.

## 3. Format de sortie

Le programme affiche d'abord le bloc Fibonacci, puis le bloc Pell. Chaque bloc
contient 6 lignes, dans l'ordre de l'énoncé :

```
valeur nb_instructions        <- itératif
valeur nb_instructions        <- récursif
valeur nb_instructions        <- mémorisation BST
(arbre BST)                   <- format (clé-valeur(gauche)(droite))
valeur nb_instructions        <- mémorisation tableau
cache[0] cache[1] ... cache[n-1]
```

Le nombre d'instructions est mesuré comme demandé : `csrr s1, instret`,
`call routine`, `csrr s2, instret`, `sub s2, s2, s1` (macro `mesurer`).
L'arbre et le tableau sont affichés **après le retour dans `main`**.

Pour fib(15), la sortie de l'arbre et du tableau est identique à celle de
l'énoncé.

## 4. Organisation du programme

| Routine | Rôle | Type |
|---|---|---|
| `fib_iter`, `pell_iter` | boucle de 2 à f, deux registres temporaires | feuille |
| `fib_recur`, `pell_recur` | récursion double, cas de base testé **avant** le prologue | non-feuille, cadre de 32 octets |
| `bst_alloc` | `Sbrk` de 24 octets, remplit k et f, chaîne le nœud dans `*n` | feuille |
| `bst_recherche` | parcours itératif de l'arbre | feuille |
| `bst_inserer` | descend jusqu'au lien vide, puis saut terminal vers `bst_alloc` | feuille |
| `fib_memo_bst`, `pell_memo_bst` | algorithme de l'énoncé avec le BST | non-feuille, cadre de 32 octets |
| `fib_memo_arr`, `pell_memo_arr` | algorithme de l'énoncé avec le tableau | non-feuille |
| `allouer_cache` | `Sbrk` de n dwords (mis à zéro par RARS) | feuille |
| `afficher_arbre` | affichage récursif `(k-f(g)(d))`, `()` pour un arbre vide | non-feuille |
| `afficher_tableau` | affiche les n cases séparées par des espaces | feuille |

Le nœud du BST est `struct bst { bst *g, *d ; int k, f }` :
g à 0, d à 8, k à 16, f à 20, taille 24 octets.

**Respect de l'ABI.**
- Les paramètres passent dans `a0`–`a2` et le résultat revient dans `a0`.
- Les registres `s` et `ra` sont sauvegardés sur la pile, avec un cadre aligné sur 16 octets.
- Les routines n'utilisent aucune donnée globale. La racine de l'arbre est une variable de `main`, et son adresse (`bst **racine`) est passée en paramètre.

## 5. Résultats mesurés (nombre d'instructions)

**Fibonacci**

| n | 2 | 5 | 10 | 15 | 20 | 25 |
|---|---|---|---|---|---|---|
| iter | 15 | 30 | 55 | 80 | 105 | 130 |
| recur | 29 | 167 | 2030 | 22684 | 251741 | 2792022 |
| memo-bst | 99 | 324 | 939 | 1854 | 3069 | 4584 |
| memo-arr | 45 | 132 | 277 | 422 | 567 | 712 |

**Pell**

| n | 2 | 5 | 10 | 15 | 20 | 25 |
|---|---|---|---|---|---|---|
| iter | 16 | 34 | 64 | 94 | 124 | 154 |
| recur | 30 | 174 | 2118 | 23670 | 262686 | 2913414 |
| memo-bst | 100 | 351 | 1184 | 2156 | 3889 | 5461 |
| memo-arr | 46 | 136 | 286 | 436 | 586 | 736 |

Pour n = 25, les quatre algorithmes donnent la même valeur : fib(25) = 75025
et pell(25) = 1311738121. Nos chiffres de `recur` pour Fibonacci sont
identiques à ceux de l'énoncé.

## 6. Discussion

### Pourquoi la récursivité explose

`fib_recur(n)` appelle `fib_recur(n-1)` **et** `fib_recur(n-2)`. Le nombre
d'appels vérifie donc C(n) = 1 + C(n-1) + C(n-2), c'est-à-dire
C(n) = 2·fib(n+1) − 1.
- Pour n = 25, cela fait 2·121393 − 1 = **242 785 appels**.
- La croissance est exponentielle, d'un facteur φ ≈ 1,618 par rang.
- Sur le graphique en échelle log₂, la courbe est une droite de forte pente.

Pell a exactement la même structure d'appels, d'où des chiffres très proches.

Les mêmes termes sont recalculés un très grand nombre de fois : fib(2) est
recalculé 46 368 fois pour n = 25. Chaque appel coûte aussi un prologue et un
épilogue : 32 octets de pile, sauvegarde et restauration de `ra`, `s0` et `s1`.

La **profondeur** de pile, elle, reste petite : au plus n − 1 cadres de
32 octets en même temps, soit 24 × 32 = 768 octets pour n = 25. Le problème est donc le **nombre
d'appels**, pas la taille de la pile.

### Pourquoi la mémorisation coupe l'explosion

Avec un cache, chaque terme n'est calculé qu'une seule fois. Il y a environ n
appels récursifs et la profondeur de pile est d'environ n. Le coût devient
proportionnel à n (tableau) ou à n² (BST, voir plus bas), au lieu d'être
exponentiel.

### Pourquoi les deux mémorisations ne performent pas pareil

- **Tableau.** L'accès `cache[i]` est une adresse calculée directement :
  `base + (i << 3)`, puis un `ld`. Il coûte quelques instructions, en temps
  constant. Le tableau occupe 8 octets par terme, alloués en un seul `Sbrk`.
  Le coût total est linéaire : environ 29 instructions par rang
  (712 → 567 → 422…).
- **BST.** Une recherche doit descendre l'arbre en comparant les clés.
  - Les clés sont insérées dans l'ordre 1, 0, 2, 3, 4… : l'arbre est
    **dégénéré** et ressemble à une liste chaînée vers la droite (voir
    l'arbre de fib(15)).
  - Une recherche coûte donc O(n) au lieu de O(log n). Le total tend vers
    O(n²) : l'écart entre deux colonnes grandit (915, 1215, 1515…).
  - Il faut aussi un appel système `Sbrk` par nœud, et 24 octets par nœud
    (deux pointeurs + clé + valeur) au lieu de 8.

Pour des clés entières consécutives de 0 à n−1, le tableau est donc la
structure de cache adéquate. Le BST serait utile seulement pour des clés
creuses ou non bornées, et il devrait alors être équilibré.

### L'itératif reste le meilleur

`fib_iter` n'a ni appel, ni pile, ni mémoire dynamique. Il fait environ 5
instructions par tour de boucle, soit un coût linéaire avec une très petite
constante.

## 7. Remarques et choix

1. **Erreur dans le pseudo-code de Pell avec mémorisation.**
   - L'énoncé donne `2 * g->f + d->f`, avec g = pell(f−2), et
     `2 * cache[f-2] + cache[f-1]`. Cela calcule 2·pell(f−2) + pell(f−1).
   - Or la suite de Pell est P(n) = 2·P(n−1) + P(n−2). C'est d'ailleurs ce
     que font `pell_iter` et `pell_recur` dans l'énoncé.
   - Avec le pseudo-code tel quel, pell(15) donnerait 10923 au lieu de 195025.
   - Nous avons donc mis le facteur 2 sur P(n−1), ce qui donne la même valeur
     que les deux autres versions. Un commentaire dans `perf.s` l'explique.
2. **Un seul exécutable pour les deux suites.** Le programme affiche le bloc
   Fibonacci, puis le bloc Pell. Chaque fichier de sorties contient le bloc
   correspondant pour les 6 valeurs de n.
3. **Cas limites testés** : n = 0, n = 1, aucun argument, deux arguments et
   argument non numérique (`abc`).
