# perf.s - INF2171 TP3 : banc d'essai de 4 algorithmes pour Fibonacci et Pell
# Auteur : AIME OLUWATOBI HOUNGBO
#
# Calcule le terme n (lu sur la ligne de commande) des suites de Fibonacci
# puis de Pell de 4 manieres : iterative, recursive, recursive avec
# memorisation dans un arbre binaire de recherche (BST) et recursive avec
# memorisation dans un tableau. Le BST et le tableau sont alloues avec Sbrk.
# Pour chaque algorithme, affiche "valeur nb_instructions", nb_instructions
# etant mesure avec le registre systeme instret autour de l'appel ; le BST et
# le tableau sont affiches apres le retour dans main.
#
# Execution : java -jar rars.jar rv64 perf.s pa n

# Appels systeme RARS
.eqv	PrintInt	1
.eqv	PrintString	4
.eqv	Sbrk		9
.eqv	Exit		10
.eqv	PrintChar	11

# Caracteres affiches
.eqv	ESPACE		32
.eqv	FIN_LIGNE	10
.eqv	PAR_OUVRANTE	40
.eqv	PAR_FERMANTE	41
.eqv	TIRET		45
.eqv	CODE_ZERO	48

# Noeud du BST : struct bst { bst *g, *d ; int k, f }
.eqv	BST_G		0	# sous-arbre gauche (cles plus petites)
.eqv	BST_D		8	# sous-arbre droit (cles plus grandes)
.eqv	BST_K		16	# cle : le rang du terme
.eqv	BST_F		20	# valeur du terme
.eqv	BST_TAILLE	24

# Le cache tableau contient des dword : cache[i] est a cache + (i << 3)
.eqv	DECALAGE_CASE	3

# afficher_car : affiche le caractere constant %c
.macro afficher_car (%c)
	li	a0, %c
	li	a7, PrintChar
	ecall
.end_macro

# afficher_resultat : affiche "%valeur %instructions\n"
.macro afficher_resultat (%valeur, %instructions)
	mv	a0, %valeur
	li	a7, PrintInt
	ecall
	afficher_car(ESPACE)
	mv	a0, %instructions
	li	a7, PrintInt
	ecall
	afficher_car(FIN_LIGNE)
.end_macro

# mesurer : appelle %routine (arguments deja en place) et laisse dans s2 le
# nombre d'instructions executees par l'appel
.macro mesurer (%routine)
	csrr	s1, instret
	call	%routine
	csrr	s2, instret
	sub	s2, s2, s1
.end_macro

	.text
	.globl	main
main:
	# Un seul argument : le rang n
	addi	t0, a0, -1
	bnez	t0, err_args
	ld	a0, 0(a1)
	call	lire_entier
	bltz	a0, err_args		# argument qui n'est pas un entier naturel
	mv	s0, a0			# s0 = n

	# ----- Fibonacci -----
	mv	a0, s0
	mesurer(fib_iter)
	afficher_resultat(a0, s2)

	mv	a0, s0
	mesurer(fib_recur)
	afficher_resultat(a0, s2)

	la	s3, racine_fib		# s3 = &racine (arbre vide au depart)
	mv	a0, s3
	mv	a1, s0
	mesurer(fib_memo_bst)
	afficher_resultat(a0, s2)
	ld	a0, 0(s3)
	call	afficher_arbre
	afficher_car(FIN_LIGNE)

	mv	a0, s0
	call	allouer_cache
	mv	s3, a0			# s3 = cache (n dword a zero)
	mv	a1, s0
	mesurer(fib_memo_arr)
	afficher_resultat(a0, s2)
	mv	a0, s3
	mv	a1, s0
	call	afficher_tableau

	# ----- Pell -----
	mv	a0, s0
	mesurer(pell_iter)
	afficher_resultat(a0, s2)

	mv	a0, s0
	mesurer(pell_recur)
	afficher_resultat(a0, s2)

	la	s3, racine_pell
	mv	a0, s3
	mv	a1, s0
	mesurer(pell_memo_bst)
	afficher_resultat(a0, s2)
	ld	a0, 0(s3)
	call	afficher_arbre
	afficher_car(FIN_LIGNE)

	mv	a0, s0
	call	allouer_cache
	mv	s3, a0
	mv	a1, s0
	mesurer(pell_memo_arr)
	afficher_resultat(a0, s2)
	mv	a0, s3
	mv	a1, s0
	call	afficher_tableau
	j	fin

err_args:
	la	a0, str_err_args
	li	a7, PrintString
	ecall
fin:
	li	a7, Exit
	ecall

# lire_entier ###############################################################
	# IN  : a0 = adresse d'une chaine terminee par '\0'
	# OUT : a0 = sa valeur decimale, ou -1 si la chaine est vide ou contient
	#       autre chose qu'un chiffre. Routine feuille.
lire_entier:
	mv	t0, a0			# t0 = caractere courant
	li	a0, -1
	lbu	t1, 0(t0)
	beqz	t1, le_retour		# chaine vide
	li	a0, 0
	li	t2, 9
	li	t3, 10
le_boucle:
	lbu	t1, 0(t0)
	beqz	t1, le_retour
	addi	t1, t1, -CODE_ZERO	# chiffre = caractere - '0'
	bgtu	t1, t2, le_erreur	# non signe : couvre < '0' et > '9'
	mul	a0, a0, t3
	add	a0, a0, t1		# valeur = valeur * 10 + chiffre
	addi	t0, t0, 1
	j	le_boucle
le_erreur:
	li	a0, -1
le_retour:
	ret

# fib_iter / pell_iter ######################################################
	# IN : a0 = f   OUT : a0 = terme f. Routines feuilles.
	# t1 = terme precedent (f_moins1), t2 = celui d'avant (f_moins2) ;
	# la boucle s'execute f - 1 fois (i = 2 .. f).
fib_iter:
	li	t0, 2
	blt	a0, t0, fi_retour	# f < 2 : retour f
	li	t1, 1
	li	t2, 0
	addi	a0, a0, -1
fi_boucle:
	add	t3, t1, t2		# temp = f_moins1 + f_moins2
	mv	t2, t1
	mv	t1, t3
	addi	a0, a0, -1
	bnez	a0, fi_boucle
	mv	a0, t1
fi_retour:
	ret

pell_iter:
	li	t0, 2
	blt	a0, t0, pi_retour
	li	t1, 1
	li	t2, 0
	addi	a0, a0, -1
pi_boucle:
	slli	t3, t1, 1
	add	t3, t3, t2		# temp = 2 * f_moins1 + f_moins2
	mv	t2, t1
	mv	t1, t3
	addi	a0, a0, -1
	bnez	a0, pi_boucle
	mv	a0, t1
pi_retour:
	ret

# fib_recur / pell_recur ####################################################
	# IN : a0 = f   OUT : a0 = terme f
	# Le cas f < 2 retourne avant le prologue : pas de cadre pour les feuilles
	# de l'arbre des appels. Cadre : ra, s0 = f, s1 = premier resultat.
fib_recur:
	li	t0, 2
	blt	a0, t0, fr_retour
	addi	sp, sp, -32
	sd	ra, 16(sp)
	sd	s0, 8(sp)
	sd	s1, 0(sp)
	mv	s0, a0
	addi	a0, s0, -1
	call	fib_recur
	mv	s1, a0			# s1 = fib(f-1)
	addi	a0, s0, -2
	call	fib_recur
	add	a0, s1, a0		# fib(f-1) + fib(f-2)
	ld	s1, 0(sp)
	ld	s0, 8(sp)
	ld	ra, 16(sp)
	addi	sp, sp, 32
fr_retour:
	ret

pell_recur:
	li	t0, 2
	blt	a0, t0, pr_retour
	addi	sp, sp, -32
	sd	ra, 16(sp)
	sd	s0, 8(sp)
	sd	s1, 0(sp)
	mv	s0, a0
	addi	a0, s0, -2
	call	pell_recur
	mv	s1, a0			# s1 = pell(f-2)
	addi	a0, s0, -1
	call	pell_recur
	slli	a0, a0, 1
	add	a0, s1, a0		# pell(f-2) + 2 * pell(f-1)
	ld	s1, 0(sp)
	ld	s0, 8(sp)
	ld	ra, 16(sp)
	addi	sp, sp, 32
pr_retour:
	ret

# Arbre binaire de recherche ################################################

# bst_alloc
	# IN  : a0 = bst **n (case qui recevra le noeud), a1 = k, a2 = f
	# OUT : a0 = adresse du nouveau noeud, sans enfant. Routine feuille.
bst_alloc:
	mv	t0, a0
	li	a0, BST_TAILLE
	li	a7, Sbrk
	ecall				# a0 = nouveau noeud
	sd	a0, 0(t0)		# *n = noeud
	sd	zero, BST_G(a0)
	sd	zero, BST_D(a0)
	sw	a1, BST_K(a0)
	sw	a2, BST_F(a0)
	ret

# bst_recherche
	# IN  : a0 = racine, a1 = cle   OUT : a0 = noeud de cle a1, ou 0
	# Routine feuille.
bst_recherche:
	beqz	a0, br_retour		# arbre (ou sous-arbre) vide : absente
	lw	t0, BST_K(a0)
	beq	t0, a1, br_retour	# trouvee
	blt	a1, t0, br_gauche
	ld	a0, BST_D(a0)		# cle plus grande : a droite
	j	bst_recherche
br_gauche:
	ld	a0, BST_G(a0)		# cle plus petite : a gauche
	j	bst_recherche
br_retour:
	ret

# bst_inserer
	# IN  : a0 = bst **racine, a1 = k, a2 = f
	# OUT : a0 = nouveau noeud
	# Descend jusqu'a la case vide ou doit aller la cle, puis termine par un
	# appel terminal a bst_alloc (j : bst_alloc retourne directement a
	# l'appelant d'inserer). Pas de cadre : ra n'est jamais ecrase.
bst_inserer:
	ld	t0, 0(a0)		# t0 = *racine
	beqz	t0, bst_alloc		# case vide trouvee : appel terminal
	lw	t1, BST_K(t0)
	blt	a1, t1, bi_gauche
	addi	a0, t0, BST_D		# racine = &(*racine)->d
	j	bst_inserer
bi_gauche:
	addi	a0, t0, BST_G		# racine = &(*racine)->g
	j	bst_inserer

# fib_memo_bst / pell_memo_bst ##############################################
	# IN  : a0 = bst **racine, a1 = f   OUT : a0 = terme f
	# Cherche les deux termes precedents dans l'arbre ; un terme absent est
	# calcule recursivement puis insere. Cadre : ra, s0 = racine, s1 = f,
	# s2 = noeud du premier terme.
	# Pell : pell(f) = pell(f-2) + 2 * pell(f-1). Le pseudo-code de l'enonce
	# retourne 2 * g->f + d->f (le 2 sur le mauvais terme) : corrige ici,
	# comme dans pell_memo_arr.
fib_memo_bst:
	li	t0, 2
	blt	a1, t0, fmb_base
	addi	sp, sp, -32
	sd	ra, 24(sp)
	sd	s0, 16(sp)
	sd	s1, 8(sp)
	sd	s2, 0(sp)
	mv	s0, a0
	mv	s1, a1
	# g = noeud de f-1
	ld	a0, 0(s0)
	addi	a1, s1, -1
	call	bst_recherche
	mv	s2, a0
	bnez	s2, fmb_cherche_d
	mv	a0, s0
	addi	a1, s1, -1
	call	fib_memo_bst
	mv	a2, a0
	mv	a0, s0
	addi	a1, s1, -1
	call	bst_inserer
	mv	s2, a0
fmb_cherche_d:
	# d = noeud de f-2
	ld	a0, 0(s0)
	addi	a1, s1, -2
	call	bst_recherche
	bnez	a0, fmb_somme
	mv	a0, s0
	addi	a1, s1, -2
	call	fib_memo_bst
	mv	a2, a0
	mv	a0, s0
	addi	a1, s1, -2
	call	bst_inserer
fmb_somme:
	lw	t0, BST_F(s2)
	lw	t1, BST_F(a0)
	add	a0, t0, t1		# g->f + d->f
	ld	s2, 0(sp)
	ld	s1, 8(sp)
	ld	s0, 16(sp)
	ld	ra, 24(sp)
	addi	sp, sp, 32
	ret
fmb_base:
	mv	a0, a1			# f < 2 : retour f
	ret

pell_memo_bst:
	li	t0, 2
	blt	a1, t0, pmb_base
	addi	sp, sp, -32
	sd	ra, 24(sp)
	sd	s0, 16(sp)
	sd	s1, 8(sp)
	sd	s2, 0(sp)
	mv	s0, a0
	mv	s1, a1
	# g = noeud de f-2
	ld	a0, 0(s0)
	addi	a1, s1, -2
	call	bst_recherche
	mv	s2, a0
	bnez	s2, pmb_cherche_d
	mv	a0, s0
	addi	a1, s1, -2
	call	pell_memo_bst
	mv	a2, a0
	mv	a0, s0
	addi	a1, s1, -2
	call	bst_inserer
	mv	s2, a0
pmb_cherche_d:
	# d = noeud de f-1
	ld	a0, 0(s0)
	addi	a1, s1, -1
	call	bst_recherche
	bnez	a0, pmb_somme
	mv	a0, s0
	addi	a1, s1, -1
	call	pell_memo_bst
	mv	a2, a0
	mv	a0, s0
	addi	a1, s1, -1
	call	bst_inserer
pmb_somme:
	lw	t0, BST_F(s2)		# t0 = pell(f-2)
	lw	t1, BST_F(a0)		# t1 = pell(f-1)
	slli	t1, t1, 1
	add	a0, t0, t1		# pell(f-2) + 2 * pell(f-1)
	ld	s2, 0(sp)
	ld	s1, 8(sp)
	ld	s0, 16(sp)
	ld	ra, 24(sp)
	addi	sp, sp, 32
	ret
pmb_base:
	mv	a0, a1
	ret

# allouer_cache
	# IN  : a0 = n   OUT : a0 = tableau de n dword (a zero : tas neuf)
	# Routine feuille.
allouer_cache:
	slli	a0, a0, DECALAGE_CASE
	li	a7, Sbrk
	ecall
	ret

# fib_memo_arr / pell_memo_arr ##############################################
	# IN  : a0 = cache, a1 = f   OUT : a0 = terme f
	# cache[i] == 0 : terme i pas encore calcule. Cadre : ra, s0 = cache,
	# s1 = f, s2 = &cache[f] (cache[f-1] a -8, cache[f-2] a -16).
fib_memo_arr:
	li	t0, 2
	blt	a1, t0, fma_base
	addi	sp, sp, -32
	sd	ra, 24(sp)
	sd	s0, 16(sp)
	sd	s1, 8(sp)
	sd	s2, 0(sp)
	mv	s0, a0
	mv	s1, a1
	slli	t0, s1, DECALAGE_CASE
	add	s2, s0, t0
	ld	t0, -8(s2)
	bnez	t0, fma_test_2		# cache[f-1] deja calcule
	mv	a0, s0
	addi	a1, s1, -1
	call	fib_memo_arr
	sd	a0, -8(s2)
fma_test_2:
	ld	t0, -16(s2)
	bnez	t0, fma_somme		# cache[f-2] deja calcule
	mv	a0, s0
	addi	a1, s1, -2
	call	fib_memo_arr
	sd	a0, -16(s2)
fma_somme:
	ld	t0, -8(s2)
	ld	t1, -16(s2)
	add	a0, t0, t1		# cache[f-1] + cache[f-2]
	ld	s2, 0(sp)
	ld	s1, 8(sp)
	ld	s0, 16(sp)
	ld	ra, 24(sp)
	addi	sp, sp, 32
	ret
fma_base:
	mv	a0, a1
	ret

pell_memo_arr:
	li	t0, 2
	blt	a1, t0, pma_base
	addi	sp, sp, -32
	sd	ra, 24(sp)
	sd	s0, 16(sp)
	sd	s1, 8(sp)
	sd	s2, 0(sp)
	mv	s0, a0
	mv	s1, a1
	slli	t0, s1, DECALAGE_CASE
	add	s2, s0, t0
	ld	t0, -16(s2)
	bnez	t0, pma_test_1		# cache[f-2] deja calcule
	mv	a0, s0
	addi	a1, s1, -2
	call	pell_memo_arr
	sd	a0, -16(s2)
pma_test_1:
	ld	t0, -8(s2)
	bnez	t0, pma_somme		# cache[f-1] deja calcule
	mv	a0, s0
	addi	a1, s1, -1
	call	pell_memo_arr
	sd	a0, -8(s2)
pma_somme:
	ld	t0, -16(s2)		# t0 = pell(f-2)
	ld	t1, -8(s2)		# t1 = pell(f-1)
	slli	t1, t1, 1
	add	a0, t0, t1		# cache[f-2] + 2 * cache[f-1]
	ld	s2, 0(sp)
	ld	s1, 8(sp)
	ld	s0, 16(sp)
	ld	ra, 24(sp)
	addi	sp, sp, 32
	ret
pma_base:
	mv	a0, a1
	ret

# afficher_arbre ############################################################
	# IN : a0 = racine. Affiche (cle-valeur(gauche)(droit)), "()" si vide.
	# Cadre : ra, s0 = noeud.
afficher_arbre:
	addi	sp, sp, -16
	sd	ra, 8(sp)
	sd	s0, 0(sp)
	mv	s0, a0
	afficher_car(PAR_OUVRANTE)
	beqz	s0, aa_fermer
	lw	a0, BST_K(s0)
	li	a7, PrintInt
	ecall
	afficher_car(TIRET)
	lw	a0, BST_F(s0)
	li	a7, PrintInt
	ecall
	ld	a0, BST_G(s0)
	call	afficher_arbre
	ld	a0, BST_D(s0)
	call	afficher_arbre
aa_fermer:
	afficher_car(PAR_FERMANTE)
	ld	s0, 0(sp)
	ld	ra, 8(sp)
	addi	sp, sp, 16
	ret

# afficher_tableau ##########################################################
	# IN : a0 = cache, a1 = n. Affiche les n cases separees par un espace,
	# puis une fin de ligne. Routine feuille.
afficher_tableau:
	mv	t0, a0			# t0 = case courante
	slli	t1, a1, DECALAGE_CASE
	add	t1, t0, t1		# t1 = fin du tableau
	beq	t0, t1, at_fin
	j	at_valeur		# pas d'espace avant la premiere case
at_boucle:
	afficher_car(ESPACE)
at_valeur:
	ld	a0, 0(t0)
	li	a7, PrintInt
	ecall
	addi	t0, t0, 8
	bne	t0, t1, at_boucle
at_fin:
	afficher_car(FIN_LIGNE)
	ret

	.data
	.align	3
racine_fib:	.dword	0	# racines des deux BST (pointeurs, vides au depart)
racine_pell:	.dword	0
str_err_args:	.string	"erreur : il faut un seul argument, un entier naturel\n"
