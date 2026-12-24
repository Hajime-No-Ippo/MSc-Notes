bool inCriticalP = false;
bool inCriticalQ = false;
bool csp = false;
bool csq = false;
int turn = 0;

active proctype P() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalQ && turn == 0;
          inCriticalP = true
        }
        csp = true;
        /* critical activity */
        csp = false;
        inCriticalP = false;
        turn = 1;
  od
}

active proctype Q() {
  do :: /* non-critical activity */
        atomic {
          !inCriticalP && turn == 1;
          inCriticalQ = true
        }
        csq = true;
        /* critical activity */
        csq = false;
        inCriticalQ = false;
        turn = 0;
  od
}

ltl pWillEnterC { <>csp }
ltl pWillEnterQ { <>csq }

/*Exercise 2: liveness1_Exer.pml
(a) Determine the verification error and fix it.

*/
