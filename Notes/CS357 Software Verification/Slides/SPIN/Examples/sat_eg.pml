/* Copyright 2007 by Moti Ben-Ari under the GNU GPL; see readme.txt */

active proctype P() {
        bool p, q, r;
        bool result, result1;
         printf("p = %d, q = %d, r =%d\n", p, q, r);
        if :: p = true :: p = false fi;
        if :: q = true :: q = false fi;
        if :: r = true :: r = false fi;

        result = 
                (p || r)  && (!p || !r) &&		
                (p || !q) && (!p || q)  &&
                (q || !r) && (!q || !r);

       

        //printf("p = %d, q = %d, r =%d\n", p, q, r);
        printf("Result = %d\n", result);
        assert(!result)

/* 
To simulate: spin -p sat_eg.pml

Verification takes 3 steps:
To generate a verifier: spin -a sat_eg.pml
To comile the verifier: gcc -o pan pan.c
To verify: ./pan (here one error should be reported)
*/


}
