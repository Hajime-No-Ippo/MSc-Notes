/* Copyright 2007 by Moti Ben-Ari under the GNU GPL; see readme.txt */

active proctype P() {
  int dividend = 2;
  int divisor = 2;
  int quotient, remainder;

  /* non-deterministically choose
     dividend and divisor from [2,...,10]
  */
  select(dividend : 2..10);
  select(divisor : 4..14);

  assert( dividend <= 10 && divisor >= 4 && divisor <= 14 );

  quotient = 0;
  remainder = dividend;
  do
    :: remainder > divisor ->
       quotient++;
       remainder = remainder - divisor
    :: else ->
       break
  od;
  printf("%d divided by %d = %d, remainder = %d\n",
         dividend, divisor, quotient, remainder);

  
}
/* Exercise 3. divide2_exer.pml
(a) Run simulation spin - p divide2_exer.pml. Explain the output.
(b) Edit the line select(divisor : 2..10); to become select(divisor : 4..14

➜  Simulations spin -p divide2_exer.pml 
  0:    proc  - (:root:) creates proc  0 (P)
  1:    proc  0 (P:1) divide2_exer.pml:11 (state 3)     [dividend = 4]
  2:    proc  0 (P:1) divide2_exer.pml:12 (state 11)    [.(goto)]
  3:    proc  0 (P:1) divide2_exer.pml:12 (state 13)    [divisor = 3]
  4:    proc  0 (P:1) divide2_exer.pml:14 (state 22)    [.(goto)]
  5:    proc  0 (P:1) divide2_exer.pml:14 (state 23)    [assert(((dividend<=10)&&(divisor<=10)))]
  6:    proc  0 (P:1) divide2_exer.pml:16 (state 24)    [quotient = 0]
  7:    proc  0 (P:1) divide2_exer.pml:17 (state 25)    [remainder = dividend]
  8:    proc  0 (P:1) divide2_exer.pml:25 (state 32)    [.(goto)]
  9:    proc  0 (P:1) divide2_exer.pml:19 (state 26)    [((remainder>divisor))]
 10:    proc  0 (P:1) divide2_exer.pml:20 (state 27)    [quotient = (quotient+1)]
 11:    proc  0 (P:1) divide2_exer.pml:21 (state 28)    [remainder = (remainder-divisor)]
 12:    proc  0 (P:1) divide2_exer.pml:25 (state 32)    [.(goto)]
 13:    proc  0 (P:1) divide2_exer.pml:22 (state 29)    [else]
 14:    proc  0 (P:1) divide2_exer.pml:23 (state 30)    [goto :b0]
      4 divided by 3 = 1, remainder = 1
 15:    proc  0 (P:1) divide2_exer.pml:25 (state 34)    [printf('%d divided by %d = %d, remainder = %d\\n',dividend,divisor,quotient,remainder)]
 15:    proc  0 (P:1)       terminates
1 process created


(a): The simulation complete with no error message
      we checked `assert(dividend <= 10 && divisor <= 10);` successfully
      which is input constraints

(b): After change select from 2..10 to 4..14 new input range contradicts assertion:
      ➜  Simulations ./pan                        
      pan:1: assertion violated ((dividend<=10)&&(divisor<=10)) (at depth 1)
      pan: wrote divide2_exer.pml.trail

      (Spin Version 6.5.2 -- 6 December 2019)
      Warning: Search not completed
              + Partial Order Reduction

      Full statespace search for:
              never claim             - (none specified)
              assertion violations    +
              acceptance   cycles     - (not selected)
              invalid end states      +

      State-vector 28 byte, depth reached 5, errors: 1
            24 states, stored
              6 states, matched
            30 transitions (= stored+matched)
              0 atomic steps
      hash conflicts:         0 (resolved)

      Stats on memory usage (in Megabytes):
          0.001       equivalent memory usage for states (stored*(State-vector + overhead))
          0.287       actual memory usage for states
        128.000       memory used for hash table (-w24)
          0.534       memory used for DFS stack (-m10000)
        128.730       total actual memory usage



      pan: elapsed time 0 seconds

  (b): After updating assertion:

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
            331 states, stored
            98 states, matched
            429 transitions (= stored+matched)
              0 atomic steps
      hash conflicts:         0 (resolved)

      Stats on memory usage (in Megabytes):
          0.018       equivalent memory usage for states (stored*(State-vector + overhead))
          0.287       actual memory usage for states
        128.000       memory used for hash table (-w24)
          0.534       memory used for DFS stack (-m10000)
        128.730       total actual memory usage


      unreached in proctype P
              (0 of 37 states)

      pan: elapsed time 0 seconds
*/


