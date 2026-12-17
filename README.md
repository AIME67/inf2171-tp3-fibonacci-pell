# Fibonacci / Pell benchmark in RISC-V assembly — INF2171 TP3

RISC-V 64-bit assembly program (`perf.s`, for the RARS simulator) written for the course
*Organisation des ordinateurs et assembleur* (INF2171, UQÀM, fall 2026).

It computes term `n` of the **Fibonacci** and **Pell** sequences with 4 algorithms and measures the number of
executed instructions of each one with the `instret` counter:

| Algorithm | Idea | Cost |
|---|---|---|
| iterative | simple loop | linear, very small constant |
| recursive | double recursion | exponential (242 785 calls for fib(25)) |
| memo BST | recursion + cache in a binary search tree (allocated with `Sbrk`) | ~n² (the tree degenerates into a list) |
| memo array | recursion + cache in a dynamically allocated array | linear |

## Run

```
java -jar rars.jar rv64 perf.s pa 15
```

Output for n = 15 (value, then number of instructions; the BST and the cache are printed after each memo version):

```
610 80
610 22684
610 1854
(1-1(0-0()())(2-1()(3-2()(4-3()(5-5()...
610 422
0 1 1 2 3 5 8 13 21 34 55 89 144 233 377
195025 94
...
```

## Files

| File | Content |
|---|---|
| `perf.s` | source program (RV64, RARS) |
| `sorties_fibonacci.txt`, `sorties_pell.txt` | outputs for n = 2, 5, 10, 15, 20, 25 |
| `perf_TP3.xlsx` | tables and log₂ charts of the instruction counts |
| `perf.md` | report (in French): program structure, results, discussion |
