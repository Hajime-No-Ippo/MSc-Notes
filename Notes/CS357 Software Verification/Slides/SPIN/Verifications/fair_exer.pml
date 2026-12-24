/* Copyright 2007 by Moti Ben-Ari under the GNU GPL; see readme.txt */

int n = 0;
bool flag = false;

active proctype p() {
  do
    ::  flag -> break
    ::  else -> n = 5 - n
  od
end:
}

active proctype q() {
  flag = true
}


ltl nAlways5or0 { [] (n == 5) || (n == 0)}
ltl nAlways1 { [] (n == 1) }
ltl pTerminates { [] p@end }




/* Exercise 1: fair_exer.pml
(a) Write an ltl formula to state that the variable n is always 5 or 0
Verify this property using:

spin -a fair_exer.pml
gcc -o pan pan.c
./pan -N nAlways5or0

Explain your findings.

(b) Add an ltl formala to check if n is always 1
Verify this property. Explain the output.

(c) Change the property ltl pTerminates { <> p@end } to state that globally p@end.
Verify this property. Explain the output.


*/

