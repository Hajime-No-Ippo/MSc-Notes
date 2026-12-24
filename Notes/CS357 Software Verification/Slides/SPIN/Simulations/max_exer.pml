active proctype P() {
  byte a, b, max;

  /* non-deterministically choose
     a and b from {1, 2, 3} */
  if
    :: a = 1
    :: a = 2
    :: a = 3
  fi;
  if
    :: b = 1
    :: b = 2
    :: b = 3
  fi;

  /* compute max */
  if
    :: a >= b -> max = a; 
    :: a <= b -> max = b
  fi;
  printf("the maximum of %d and %d is %d\n", a, b, max);


  assert(max == (a < b -> b : a))
}

/* Exercise 1. max_exer
.pml
(a) Run simulation spin - p max_exer.pml. Explain the output.
(b) Add the assertion assert (max == (a < b -> a : b)) above and run the simulation spin - p max_exer.pml. Explain the output.
(c) Fix any errors in the file.

➜  Simulations spin -p max_exer.pml      
  0:    proc  - (:root:) creates proc  0 (P)
  1:    proc  0 (P:1) max_exer.pml:7 (state 1)  [a = 1]
  2:    proc  0 (P:1) max_exer.pml:11 (state 5) [.(goto)]
  3:    proc  0 (P:1) max_exer.pml:13 (state 7) [b = 2]
  4:    proc  0 (P:1) max_exer.pml:18 (state 10)        [.(goto)]
  5:    proc  0 (P:1) max_exer.pml:20 (state 13)        [((a<=b))]
  6:    proc  0 (P:1) max_exer.pml:20 (state 14)        [max = b]
  7:    proc  0 (P:1) max_exer.pml:22 (state 16)        [.(goto)]
      the maximum of 1 and 2 is 2
  8:    proc  0 (P:1) max_exer.pml:22 (state 17)        [printf('the maximum of %d and %d is %d\\n',a,b,max)]
spin: max_exer.pml:25, Error: assertion violated
spin: text of failed assertion: assert((max==( ((a<b)) -> (a) : (b) )))
#processes: 1
  9:    proc  0 (P:1) max_exer.pml:25 (state 18)
1 process created

(a): Simulations runs complete
(b): assertion failed on line 9, the assertion means take the smaller value between two values
    but the max_exer.pml aimed to get the larger one, so it fails when test case 2, 1
    on 2 != 1
*/
