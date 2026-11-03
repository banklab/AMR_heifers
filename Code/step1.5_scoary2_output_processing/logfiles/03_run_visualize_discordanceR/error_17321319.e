There were 50 or more warnings (use warnings() to see the first 50)
There were 27 warnings (use warnings() to see them)
There were 27 warnings (use warnings() to see them)
There were 27 warnings (use warnings() to see them)
There were 27 warnings (use warnings() to see them)
Error in `select()`:
! Can't subset columns that don't exist.
✖ Column `eval_label` doesn't exist.
Backtrace:
     ▆
  1. ├─global make_bar_isolate_tsv(...)
  2. │ ├─dplyr::arrange(...)
  3. │ ├─dplyr::select(...)
  4. │ └─dplyr:::select.data.frame(...)
  5. │   └─tidyselect::eval_select(expr(c(...)), data = .data, error_call = error_call)
  6. │     └─tidyselect:::eval_select_impl(...)
  7. │       ├─tidyselect:::with_subscript_errors(...)
  8. │       │ └─rlang::try_fetch(...)
  9. │       │   └─base::withCallingHandlers(...)
 10. │       └─tidyselect:::vars_select_eval(...)
 11. │         └─tidyselect:::walk_data_tree(expr, data_mask, context_mask)
 12. │           └─tidyselect:::eval_c(expr, data_mask, context_mask)
 13. │             └─tidyselect:::reduce_sels(node, data_mask, context_mask, init = init)
 14. │               └─tidyselect:::walk_data_tree(new, data_mask, context_mask)
 15. │                 └─tidyselect:::as_indices_sel_impl(...)
 16. │                   └─tidyselect:::as_indices_impl(...)
 17. │                     └─tidyselect:::chr_as_locations(x, vars, call = call, arg = arg)
 18. │                       └─vctrs::vec_as_location(...)
 19. └─vctrs (local) `<fn>`()
 20.   └─vctrs:::stop_subscript_oob(...)
 21.     └─vctrs:::stop_subscript(...)
 22.       └─rlang::abort(...)
Execution halted
