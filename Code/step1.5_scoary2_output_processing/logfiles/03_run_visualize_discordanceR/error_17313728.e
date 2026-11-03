Warning messages:
1: Unknown or uninitialised column: `evaluation`. 
2: Unknown or uninitialised column: `evaluation`. 
3: Unknown or uninitialised column: `evaluation`. 
4: Unknown or uninitialised column: `evaluation`. 
5: Unknown or uninitialised column: `evaluation`. 
6: Unknown or uninitialised column: `evaluation`. 
7: Unknown or uninitialised column: `evaluation`. 
8: Unknown or uninitialised column: `evaluation`. 
Error in `left_join()`:
! Join columns in `y` must be present in the data.
✖ Problem with `evaluation`.
Backtrace:
    ▆
 1. ├─dplyr::left_join(...)
 2. └─dplyr:::left_join.data.frame(...)
 3.   └─dplyr:::join_mutate(...)
 4.     └─dplyr:::join_cols(...)
 5.       └─dplyr:::check_join_vars(by$y, y_names, by$condition, "y", error_call = error_call)
 6.         └─rlang::abort(bullets, call = error_call)
Execution halted
