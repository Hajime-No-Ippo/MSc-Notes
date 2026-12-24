#define legal (sem <= 2)
#define empty (sem == 2)
#define full (sem == 0)

byte sem = 2;

active [4] proctype P() {
  do ::
        printf("Non critical section P\n");
        /* begin critical section */
        atomic { /* wait(sem) */
          sem > 0;
          sem-- 
        }
        printf("Critical section P\n");
        sem++    /* signal(sem) */
        /* end critical section */
  od
}

/*Exercise 
Express and verify ltl formulae which state:
(a) legal is always true
(b) It is always the case that empty will be true in the future
(c) It is always the case that full will be true in the future
(d) It is always the case that in the future empty or full will be true.
Explain your findings.
*/
ltl alwaysLegal { [] (sem <= 2) }
ltl eventuallyEmpty { [] <> (sem == 2) }
ltl eventuallyFull { [] <> (sem == 0 ) }
ltl eventuallyEmptyOrFull { [] <> ((sem == 2) || (sem == 0)) }
 /*
  * The semaphore never exceeds 2 because every increment is preceded by a successful decrement.
  * The atomic acquisition also prevents the 
  * semaphore from dropping below 0.  
  */
