Error in `left_join()`:
! Can't join `x$isolate` with `y$isolate` due to incompatible types.
ℹ `x$isolate` is a <character>.
ℹ `y$isolate` is a <double>.
Backtrace:
     ▆
  1. ├─dplyr::left_join(...)
  2. ├─dplyr:::left_join.data.frame(...)
  3. │ └─dplyr:::join_mutate(...)
  4. │   └─dplyr:::join_cast_common(x_key, y_key, vars, error_call = error_call)
  5. │     ├─rlang::try_fetch(...)
  6. │     │ └─base::withCallingHandlers(...)
  7. │     └─vctrs::vec_ptype2(x, y, x_arg = "", y_arg = "", call = error_call)
  8. ├─vctrs (local) `<fn>`()
  9. │ └─vctrs::vec_default_ptype2(...)
 10. │   ├─base::withRestarts(...)
 11. │   │ └─base (local) withOneRestart(expr, restarts[[1L]])
 12. │   │   └─base (local) doWithOneRestart(return(expr), restart)
 13. │   └─vctrs::stop_incompatible_type(...)
 14. │     └─vctrs:::stop_incompatible(...)
 15. │       └─vctrs:::stop_vctrs(...)
 16. │         └─rlang::abort(message, class = c(class, "vctrs_error"), ..., call = call)
 17. │           └─rlang:::signal_abort(cnd, .file)
 18. │             └─base::signalCondition(cnd)
 19. └─rlang (local) `<fn>`(`<vctrs__2>`)
 20.   └─handlers[[1L]](cnd)
 21.     └─dplyr:::rethrow_error_join_incompatible_type(cnd, vars, error_call)
 22.       └─dplyr:::stop_join(...)
 23.         └─dplyr:::stop_dplyr(...)
 24.           └─rlang::abort(...)
Execution halted
