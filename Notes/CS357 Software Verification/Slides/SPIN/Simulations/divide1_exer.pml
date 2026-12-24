/* Copyright 2007 by Moti Ben-Ari under the GNU GPL; see readme.txt */

active proctype P() {
  int dividend = 19;
  int divisor  = 6;
  int quotient, remainder;

  quotient = 0;
  remainder = dividend;
  do
    :: remainder > divisor ->
       quotient++;
       remainder = remainder - divisor
    :: else ->
       break
  od;
  assert (dividend == divisor * quotient + remainder );
  assert (remainder < divisor);

  printf("%d divided by %d = %d, remainder = %d\n",
         dividend, divisor, quotient, remainder)
}

/* Exercise 2. divide1_exer.pml
(a) Add an assertion to check the relation the relationship between the divisor, the quotient and the remainder;
(b) Add an assertion that states the relationship between the remainder and the divisor
*/

