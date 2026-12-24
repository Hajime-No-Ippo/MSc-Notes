bool inCriticalP = false;
bool inCriticalQ = false;
byte critical = 0;

active proctype P() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalQ;
          inCriticalP = true
        }
        critical++;
        /* critical activity */
        critical--;
        inCriticalP = false
  od
}

active proctype Q() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalP;
          inCriticalQ = true
        }
        critical++;
        /* critical activity */
        critical--;
        inCriticalQ = false
  od
}

//ltl alwaysZero { COMPLETE THIS }
//ltl atMostOne { COMPLETE THIS }

/* Exercise:
Express ltl formulae above where 
- alwaysZero states that the variable critical is always 0.
- atMostOne states that the variable critical is always less that on equal to 1. 
Verify the two ltl formulae and explain your results.
*/

