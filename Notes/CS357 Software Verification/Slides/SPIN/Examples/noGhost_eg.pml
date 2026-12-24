bool inCriticalP = false;
bool inCriticalQ = false;

active proctype P() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalQ;
          inCriticalP = true
        }
cs:     /* critical activity */
        inCriticalP = false
  od
}

active proctype Q() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalP;
          inCriticalQ = true
        }
cs:     /* critical activity */
        inCriticalQ = false
  od
}

ltl   { []!(P@cs && Q@cs) }

/* 
To simulate: spin -p noGhost_eg.pml
You see that the processes keep executing. 

Verification takes 3 steps:
To generate a verifier for the ltl expression mutualExcl: spin -a noGhost_eg.pml
To comile the verifier: gcc -o pan pan.c
To verify: ./pan (no error should be reported)
*/


