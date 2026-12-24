	switch (t->back) {
	default: Uerror("bad return move");
	case  0: goto R999; /* nothing to undo */

		 /* PROC P */
;
		;
		
	case 4: // STATE 2
		;
		((P0 *)_this)->p = trpt->bup.oval;
		;
		goto R999;

	case 5: // STATE 3
		;
		((P0 *)_this)->p = trpt->bup.oval;
		;
		goto R999;

	case 6: // STATE 6
		;
		((P0 *)_this)->q = trpt->bup.oval;
		;
		goto R999;

	case 7: // STATE 7
		;
		((P0 *)_this)->q = trpt->bup.oval;
		;
		goto R999;

	case 8: // STATE 14
		;
		((P0 *)_this)->result = trpt->bup.ovals[1];
		((P0 *)_this)->r = trpt->bup.ovals[0];
		;
		ungrab_ints(trpt->bup.ovals, 2);
		goto R999;

	case 9: // STATE 14
		;
		((P0 *)_this)->result = trpt->bup.ovals[1];
		((P0 *)_this)->r = trpt->bup.ovals[0];
		;
		ungrab_ints(trpt->bup.ovals, 2);
		goto R999;

	case 10: // STATE 14
		;
		((P0 *)_this)->result = trpt->bup.oval;
		;
		goto R999;

	case 11: // STATE 17
		;
		p_restor(II);
		;
		;
		goto R999;
	}

