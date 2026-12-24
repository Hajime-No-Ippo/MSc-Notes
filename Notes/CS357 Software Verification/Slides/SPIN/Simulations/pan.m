#define rand	pan_rand
#define pthread_equal(a,b)	((a)==(b))
#if defined(HAS_CODE) && defined(VERBOSE)
	#ifdef BFS_PAR
		bfs_printf("Pr: %d Tr: %d\n", II, t->forw);
	#else
		cpu_printf("Pr: %d Tr: %d\n", II, t->forw);
	#endif
#endif
	switch (t->forw) {
	default: Uerror("bad forward move");
	case 0:	/* if without executable clauses */
		continue;
	case 1: /* generic 'goto' or 'skip' */
		IfNotBlocked
		_m = 3; goto P999;
	case 2: /* generic 'else' */
		IfNotBlocked
		if (trpt->o_pm&1) continue;
		_m = 3; goto P999;

		 /* PROC P */
	case 3: // STATE 1 - gcd_exer.pml:6 - [a = x] (0:9:2 - 1)
		IfNotBlocked
		reached[0][1] = 1;
		(trpt+1)->bup.ovals = grab_ints(2);
		(trpt+1)->bup.ovals[0] = ((P0 *)_this)->a;
		((P0 *)_this)->a = ((P0 *)_this)->x;
#ifdef VAR_RANGES
		logval("P:a", ((P0 *)_this)->a);
#endif
		;
		/* merge: b = y(9, 2, 9) */
		reached[0][2] = 1;
		(trpt+1)->bup.ovals[1] = ((P0 *)_this)->b;
		((P0 *)_this)->b = ((P0 *)_this)->y;
#ifdef VAR_RANGES
		logval("P:b", ((P0 *)_this)->b);
#endif
		;
		/* merge: .(goto)(0, 10, 9) */
		reached[0][10] = 1;
		;
		_m = 3; goto P999; /* 2 */
	case 4: // STATE 3 - gcd_exer.pml:8 - [((a>b))] (9:0:1 - 1)
		IfNotBlocked
		reached[0][3] = 1;
		if (!((((P0 *)_this)->a>((P0 *)_this)->b)))
			continue;
		/* merge: a = (a-b)(0, 4, 9) */
		reached[0][4] = 1;
		(trpt+1)->bup.oval = ((P0 *)_this)->a;
		((P0 *)_this)->a = (((P0 *)_this)->a-((P0 *)_this)->b);
#ifdef VAR_RANGES
		logval("P:a", ((P0 *)_this)->a);
#endif
		;
		/* merge: .(goto)(0, 10, 9) */
		reached[0][10] = 1;
		;
		_m = 3; goto P999; /* 2 */
	case 5: // STATE 5 - gcd_exer.pml:9 - [((b>a))] (9:0:1 - 1)
		IfNotBlocked
		reached[0][5] = 1;
		if (!((((P0 *)_this)->b>((P0 *)_this)->a)))
			continue;
		/* merge: b = (b-a)(0, 6, 9) */
		reached[0][6] = 1;
		(trpt+1)->bup.oval = ((P0 *)_this)->b;
		((P0 *)_this)->b = (((P0 *)_this)->b-((P0 *)_this)->a);
#ifdef VAR_RANGES
		logval("P:b", ((P0 *)_this)->b);
#endif
		;
		/* merge: .(goto)(0, 10, 9) */
		reached[0][10] = 1;
		;
		_m = 3; goto P999; /* 2 */
	case 6: // STATE 7 - gcd_exer.pml:10 - [((a==b))] (15:0:0 - 1)
		IfNotBlocked
		reached[0][7] = 1;
		if (!((((P0 *)_this)->a==((P0 *)_this)->b)))
			continue;
		/* merge: goto :b0(15, 8, 15) */
		reached[0][8] = 1;
		;
		/* merge: assert((a==b))(15, 12, 15) */
		reached[0][12] = 1;
		spin_assert((((P0 *)_this)->a==((P0 *)_this)->b), "(a==b)", II, tt, t);
		/* merge: printf('The GCD of %d and %d = %d\\n',x,y,a)(15, 13, 15) */
		reached[0][13] = 1;
		Printf("The GCD of %d and %d = %d\n", ((P0 *)_this)->x, ((P0 *)_this)->y, ((P0 *)_this)->a);
		/* merge: assert((((x%a)==0)&&((y%a)==0)))(15, 14, 15) */
		reached[0][14] = 1;
		spin_assert((((((P0 *)_this)->x%((P0 *)_this)->a)==0)&&((((P0 *)_this)->y%((P0 *)_this)->a)==0)), "(((x%a)==0)&&((y%a)==0))", II, tt, t);
		_m = 3; goto P999; /* 4 */
	case 7: // STATE 12 - gcd_exer.pml:13 - [assert((a==b))] (0:15:0 - 3)
		IfNotBlocked
		reached[0][12] = 1;
		spin_assert((((P0 *)_this)->a==((P0 *)_this)->b), "(a==b)", II, tt, t);
		/* merge: printf('The GCD of %d and %d = %d\\n',x,y,a)(15, 13, 15) */
		reached[0][13] = 1;
		Printf("The GCD of %d and %d = %d\n", ((P0 *)_this)->x, ((P0 *)_this)->y, ((P0 *)_this)->a);
		/* merge: assert((((x%a)==0)&&((y%a)==0)))(15, 14, 15) */
		reached[0][14] = 1;
		spin_assert((((((P0 *)_this)->x%((P0 *)_this)->a)==0)&&((((P0 *)_this)->y%((P0 *)_this)->a)==0)), "(((x%a)==0)&&((y%a)==0))", II, tt, t);
		_m = 3; goto P999; /* 2 */
	case 8: // STATE 15 - gcd_exer.pml:20 - [-end-] (0:0:0 - 1)
		IfNotBlocked
		reached[0][15] = 1;
		if (!delproc(1, II)) continue;
		_m = 3; goto P999; /* 0 */
	case  _T5:	/* np_ */
		if (!((!(trpt->o_pm&4) && !(trpt->tau&128))))
			continue;
		/* else fall through */
	case  _T2:	/* true */
		_m = 3; goto P999;
#undef rand
	}

