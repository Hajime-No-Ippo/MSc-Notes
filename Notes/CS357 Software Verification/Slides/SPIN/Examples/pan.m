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
	case 3: // STATE 1 - sat_eg.pml:6 - [printf('p = %d, q = %d, r =%d\\n',p,q,r)] (0:0:0 - 1)
		IfNotBlocked
		reached[0][1] = 1;
		Printf("p = %d, q = %d, r =%d\n", ((int)((P0 *)_this)->p), ((int)((P0 *)_this)->q), ((int)((P0 *)_this)->r));
		_m = 3; goto P999; /* 0 */
	case 4: // STATE 2 - sat_eg.pml:7 - [p = 1] (0:0:1 - 1)
		IfNotBlocked
		reached[0][2] = 1;
		(trpt+1)->bup.oval = ((int)((P0 *)_this)->p);
		((P0 *)_this)->p = 1;
#ifdef VAR_RANGES
		logval("P:p", ((int)((P0 *)_this)->p));
#endif
		;
		_m = 3; goto P999; /* 0 */
	case 5: // STATE 3 - sat_eg.pml:7 - [p = 0] (0:0:1 - 1)
		IfNotBlocked
		reached[0][3] = 1;
		(trpt+1)->bup.oval = ((int)((P0 *)_this)->p);
		((P0 *)_this)->p = 0;
#ifdef VAR_RANGES
		logval("P:p", ((int)((P0 *)_this)->p));
#endif
		;
		_m = 3; goto P999; /* 0 */
	case 6: // STATE 6 - sat_eg.pml:8 - [q = 1] (0:0:1 - 1)
		IfNotBlocked
		reached[0][6] = 1;
		(trpt+1)->bup.oval = ((int)((P0 *)_this)->q);
		((P0 *)_this)->q = 1;
#ifdef VAR_RANGES
		logval("P:q", ((int)((P0 *)_this)->q));
#endif
		;
		_m = 3; goto P999; /* 0 */
	case 7: // STATE 7 - sat_eg.pml:8 - [q = 0] (0:0:1 - 1)
		IfNotBlocked
		reached[0][7] = 1;
		(trpt+1)->bup.oval = ((int)((P0 *)_this)->q);
		((P0 *)_this)->q = 0;
#ifdef VAR_RANGES
		logval("P:q", ((int)((P0 *)_this)->q));
#endif
		;
		_m = 3; goto P999; /* 0 */
	case 8: // STATE 10 - sat_eg.pml:9 - [r = 1] (0:17:2 - 1)
		IfNotBlocked
		reached[0][10] = 1;
		(trpt+1)->bup.ovals = grab_ints(2);
		(trpt+1)->bup.ovals[0] = ((int)((P0 *)_this)->r);
		((P0 *)_this)->r = 1;
#ifdef VAR_RANGES
		logval("P:r", ((int)((P0 *)_this)->r));
#endif
		;
		/* merge: .(goto)(17, 13, 17) */
		reached[0][13] = 1;
		;
		/* merge: result = ((((((p||r)&&(!(p)||!(r)))&&(p||!(q)))&&(!(p)||q))&&(q||!(r)))&&(!(q)||!(r)))(17, 14, 17) */
		reached[0][14] = 1;
		(trpt+1)->bup.ovals[1] = ((int)((P0 *)_this)->result);
		((P0 *)_this)->result = ((((((((int)((P0 *)_this)->p)||((int)((P0 *)_this)->r))&&( !(((int)((P0 *)_this)->p))|| !(((int)((P0 *)_this)->r))))&&(((int)((P0 *)_this)->p)|| !(((int)((P0 *)_this)->q))))&&( !(((int)((P0 *)_this)->p))||((int)((P0 *)_this)->q)))&&(((int)((P0 *)_this)->q)|| !(((int)((P0 *)_this)->r))))&&( !(((int)((P0 *)_this)->q))|| !(((int)((P0 *)_this)->r))));
#ifdef VAR_RANGES
		logval("P:result", ((int)((P0 *)_this)->result));
#endif
		;
		/* merge: printf('Result = %d\\n',result)(17, 15, 17) */
		reached[0][15] = 1;
		Printf("Result = %d\n", ((int)((P0 *)_this)->result));
		/* merge: assert(!(result))(17, 16, 17) */
		reached[0][16] = 1;
		spin_assert( !(((int)((P0 *)_this)->result)), " !(result)", II, tt, t);
		_m = 3; goto P999; /* 4 */
	case 9: // STATE 11 - sat_eg.pml:9 - [r = 0] (0:17:2 - 1)
		IfNotBlocked
		reached[0][11] = 1;
		(trpt+1)->bup.ovals = grab_ints(2);
		(trpt+1)->bup.ovals[0] = ((int)((P0 *)_this)->r);
		((P0 *)_this)->r = 0;
#ifdef VAR_RANGES
		logval("P:r", ((int)((P0 *)_this)->r));
#endif
		;
		/* merge: .(goto)(17, 13, 17) */
		reached[0][13] = 1;
		;
		/* merge: result = ((((((p||r)&&(!(p)||!(r)))&&(p||!(q)))&&(!(p)||q))&&(q||!(r)))&&(!(q)||!(r)))(17, 14, 17) */
		reached[0][14] = 1;
		(trpt+1)->bup.ovals[1] = ((int)((P0 *)_this)->result);
		((P0 *)_this)->result = ((((((((int)((P0 *)_this)->p)||((int)((P0 *)_this)->r))&&( !(((int)((P0 *)_this)->p))|| !(((int)((P0 *)_this)->r))))&&(((int)((P0 *)_this)->p)|| !(((int)((P0 *)_this)->q))))&&( !(((int)((P0 *)_this)->p))||((int)((P0 *)_this)->q)))&&(((int)((P0 *)_this)->q)|| !(((int)((P0 *)_this)->r))))&&( !(((int)((P0 *)_this)->q))|| !(((int)((P0 *)_this)->r))));
#ifdef VAR_RANGES
		logval("P:result", ((int)((P0 *)_this)->result));
#endif
		;
		/* merge: printf('Result = %d\\n',result)(17, 15, 17) */
		reached[0][15] = 1;
		Printf("Result = %d\n", ((int)((P0 *)_this)->result));
		/* merge: assert(!(result))(17, 16, 17) */
		reached[0][16] = 1;
		spin_assert( !(((int)((P0 *)_this)->result)), " !(result)", II, tt, t);
		_m = 3; goto P999; /* 4 */
	case 10: // STATE 14 - sat_eg.pml:11 - [result = ((((((p||r)&&(!(p)||!(r)))&&(p||!(q)))&&(!(p)||q))&&(q||!(r)))&&(!(q)||!(r)))] (0:17:1 - 3)
		IfNotBlocked
		reached[0][14] = 1;
		(trpt+1)->bup.oval = ((int)((P0 *)_this)->result);
		((P0 *)_this)->result = ((((((((int)((P0 *)_this)->p)||((int)((P0 *)_this)->r))&&( !(((int)((P0 *)_this)->p))|| !(((int)((P0 *)_this)->r))))&&(((int)((P0 *)_this)->p)|| !(((int)((P0 *)_this)->q))))&&( !(((int)((P0 *)_this)->p))||((int)((P0 *)_this)->q)))&&(((int)((P0 *)_this)->q)|| !(((int)((P0 *)_this)->r))))&&( !(((int)((P0 *)_this)->q))|| !(((int)((P0 *)_this)->r))));
#ifdef VAR_RANGES
		logval("P:result", ((int)((P0 *)_this)->result));
#endif
		;
		/* merge: printf('Result = %d\\n',result)(17, 15, 17) */
		reached[0][15] = 1;
		Printf("Result = %d\n", ((int)((P0 *)_this)->result));
		/* merge: assert(!(result))(17, 16, 17) */
		reached[0][16] = 1;
		spin_assert( !(((int)((P0 *)_this)->result)), " !(result)", II, tt, t);
		_m = 3; goto P999; /* 2 */
	case 11: // STATE 17 - sat_eg.pml:32 - [-end-] (0:0:0 - 1)
		IfNotBlocked
		reached[0][17] = 1;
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

