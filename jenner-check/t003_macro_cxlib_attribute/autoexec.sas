/* cap input rows for the captured run */
options obs=100;

/* libraries and attribute store that cxlib_init would otherwise set up */
%global CXLIB_OPTIONS;
%let CXLIB_OPTIONS = ;
libname _cxlib_ "%sysfunc(pathname(work))";
libname _cxwrk_ "%sysfunc(pathname(work))";
proc sql noprint;
    create table _cxlib_.attr (
        name         char(256),
        value        char(1024)
    );
quit;
