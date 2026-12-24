int a,b,c;

active proctype P() {
  a = 2;
  b = 6;
  if
    :: a != 0 -> c = b / a
    :: else -> c = b
  fi
}

active proctype Q() {
  a = 0
}



/* To simulate type 
spin -p zero_eg.pml
The output is a simuation showing processes P ad Q executing */
