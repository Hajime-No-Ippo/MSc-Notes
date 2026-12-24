/* Copyright 2007 by Moti Ben-Ari under the GNU GPL; see readme.txt */

active proctype P() {
  int x = 15, y = 20;
  int a, b;
  a = x; b = y;
  do
    :: a > b -> a = a - b
    :: b > a -> b = b - a; 
    :: a == b -> break
  od

  assert a==b;

  printf("The GCD of %d and %d = %d\n", x, y, a);

  assert (x % a == 0 && y % a == 0);


}

/* Exercise 4. gcd_exer.pml
(a) Run simulation spin - p gcd_exer.pml. Explain the output. 
(b) Fix the problem. Explain. 


(a): The given output below means the simulation ended on line 9, 
    means the assertion of a == b  failed:

➜  Simulations spin -p gcd_exer.pml    
  0:    proc  - (:root:) creates proc  0 (P)
  1:    proc  0 (P:1) gcd_exer.pml:6 (state 1)  [a = x]
  2:    proc  0 (P:1) gcd_exer.pml:6 (state 2)  [b = y]
  3:    proc  0 (P:1) gcd_exer.pml:14 (state 11)        [.(goto)]
  4:    proc  0 (P:1) gcd_exer.pml:9 (state 5)  [((b>a))]
  5:    proc  0 (P:1) gcd_exer.pml:9 (state 6)  [b = (b-a)]
spin: gcd_exer.pml:9, Error: assertion violated
spin: text of failed assertion: assert((a==b))
#processes: 1
  6:    proc  0 (P:1) gcd_exer.pml:9 (state 7)
1 process created

(b): To fix it, we cannot assert the a == b when we apply the minus on a
    instead, we should check after the if condition, if the process actually make the a == b
    in order to do that, we need to move the assertion into another line:


➜  Simulations spin -a gcd_exer.pml
➜  Simulations gcc -o pan pan.c    
➜  Simulations ./pan               

(Spin Version 6.5.2 -- 6 December 2019)
        + Partial Order Reduction

Full statespace search for:
        never claim             - (none specified)
        assertion violations    +
        acceptance   cycles     - (not selected)
        invalid end states      +

State-vector 28 byte, depth reached 6, errors: 0
        7 states, stored
        0 states, matched
        7 transitions (= stored+matched)
        0 atomic steps
hash conflicts:         0 (resolved)

Stats on memory usage (in Megabytes):
    0.000       equivalent memory usage for states (stored*(State-vector + overhead))
    0.291       actual memory usage for states
  128.000       memory used for hash table (-w24)
    0.534       memory used for DFS stack (-m10000)
  128.730       total actual memory usage


unreached in proctype P
        (0 of 15 states)

pan: elapsed time 0 seconds
➜  Simulations 

*/

