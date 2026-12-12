/* -----------------------------------------------------------------------
Macro   :    cxlib_debug_details
Version :    $version$
Author  :    Magnus Mengelbier, Limelogic AB
Project :    https://github.com/limelogic/cxlibsas
-----------------------------------------------------------------------
Description

Convenience macro to provide a simple debug details view

-----------------------------------------------------------------------
Parameters

subject
    Simple subject line to provide some form of context

select
    Space delimited list of macro variables to include. Empty includes
    all local variables 

print
    Force printing debug details in the log

-----------------------------------------------------------------------
License

GNU Public License v3
----------------------------------------------------------------------- */


%macro cxlib_debug_details( subject = , select = , print = N );

    %global CXLIB_OPTIONS ;

    %local cxdebug_caller
           cxdebug_linelength;

    %* ---  determine message level  --- ;
    %if ( %sysmexecdepth = 1 ) or 
          ( ( %upcase(&print) = N ) and ( %sysfunc(indexw( %upcase(&CXLIB_OPTIONS), DEBUG, %str( ) )) = 0 ) )  %then %do;
        %*  nothing to do ... ;
        %goto macro_exit;
    %end;


    %* ---  determine name of calling macro (our scope)  --- ;
    %let cxdebug_caller = %sysmexecname( %eval( %sysmexecdepth - 1 ) ) ;


    %* --- get the log line length  --- ;
    %let cxdebug_linelength = %sysfunc(getoption(linesize));

    data _null_ ;
        set sashelp.vmacro  end = eof;
        where ( upcase(strip(scope)) = strip(upcase(symget('cxdebug_caller'))) 
    %if ( &select ^= %str() ) %then %do;
                and
                ( indexw( strip(compbl(upcase(symget('select')))), upcase(strip(name)), " " ) > 0 )
    %end;
        );

        length str_raw $ 1024 str $ &cxdebug_linelength ;

        max_length = input( symget('cxdebug_linelength'), 8. ) ;

        if ( _n_ = 1 ) then do ;
            str = substr( catx( "  ", "(DEBUG) ---", "Debug details", repeat( "-", 200) ), 1, max_length);
            put " " /
                str /
    %if ( &subject ^= %str( ) ) %then %do;
                "(DEBUG)  &subject" /
    %end;
                "(DEBUG)" ;

            call missing(str) ;
        end;

        if not missing(value) then 
            str_raw = "(DEBUG)  " || catx( " = ", upcase(name), value );
        else 
            str_raw = "(DEBUG)  " || catx( " = ", upcase(name), "[no value]" );

        if ( length(strip(str_raw)) <= max_length ) then 
            str = substr( strip(str_raw), 1, min( length(strip(str_raw)), max_length ) );
        else
            str = catx( " ", substr( strip(str_raw), 1, min( length(strip(str_raw)), max_length - 6 ) ), "[...]" );

        put str;

        if ( eof ) then do ;
            str = substr( catx( "  ", "(DEBUG) ---", "End of debug details", repeat( "-", 200) ), 1, max_length);

            put "(DEBUG)" /
                str /
                " " / ".";

            call missing(str) ;
        end;

    run;



    %* ---  macro exit point  --- ;
    %macro_exit:

%mend;
/* -----------------------------------------------------------------------
Macro   :    cxlib_throw
Version :    $version$
Author  :    Magnus Mengelbier, Limelogic AB
Project :    https://github.com/limelogic/cxlibsas
-----------------------------------------------------------------------
Description

Utility macro within error management to "throw" or trigger an error.

The current implementation relies on SAS standard error management
using SYSCC and SYSMSG 

SYSCC and SYSMSG will only be updated if no prior warning or error
condition exists as not to step on a previous error.

-----------------------------------------------------------------------
Parameters

code
    Numeric error code that is greater than 8 

message 
    Message string to describe the error

-----------------------------------------------------------------------
License

GNU Public License v3
----------------------------------------------------------------------- */


%macro cxlib_throw( message = , code = &syscc );


    %global CXLIB_OPTIONS ;

    %local tfthrow_code 
           tfthrow_severity 
           tfthrow_message 
           tfthrow_calling
    ;


    %* ---  debug header  --- ;
    %if ( %sysfunc(indexw( %upcase(&CXLIB_OPTIONS), DEBUG, %str( ) )) > 0 ) %then %do;

        %put %str(NO)TE:  Macro cxlib_throw ;
        %put %str(NO)TE:  Version $version$ ;

    %end;


    %* ---  identify calling macro  --- ;
    %if ( %eval( %sysmexecdepth - 1 ) > 0 ) %then %do;
        %let tfthrow_calling = %sysmexecname( %eval( %sysmexecdepth - 1 ) ) ;
    %end; %else %do;
        %let tfthrow_calling = program;
    %end;


    %* ---  establish status code  --- ;
    %if ( &code ^= %str( ) ) %then %do;
        %* if we are provided a code ... use that ;

        %let tfthrow_code = &code;

    %end; %else %do;
        %* if we are not provided a code ... look at SYSCC ;

        %if ( &syscc ^= 0 ) %then %do; 
            %let tfthrow_code = &syscc;    
        %end; %else %do;
            %*  some default code if SYSCC = 0 ;
            %let tfthrow_code = 1024;
        %end;

    %end;


    %*  use SAS convention with SYSCC ... 8 or less it is a w.a.r.n.i.n.g  ;
    %if ( &tfthrow_code <= 8 ) %then %do; 
        %let tfthrow_severity = %str(Wa)rning;
    %end; %else %do;
        %let tfthrow_severity = %str(Er)ror;
    %end;


    %* ---  the status code  --- ;
    %if ( %str(&message) ^= %str() ) %then %do;
        %let tfthrow_message = &message;
    %end; %else %do;
        %let tfthrow_message = &tfthrow_severity occurred in macro &tfthrow_calling;
    %end;



    %* ---  update SYSCC and SYSMSG  --- ;
    %if ( &syscc = 0 ) %then %do;
        %let syscc = &tfthrow_code ;
        %let sysmsg = &tfthrow_message ;
    %end;


    %* ---  main log entry ;
    %put %upcase(&tfthrow_severity): &tfthrow_message (CODE=&tfthrow_code);
 
    %* ---  add information about the calling macro  --- ;
    %if ( %str(&message) ^= %str() ) %then %do;
        %* -- avoid duplicating information in the log ;
        %put %upcase(&tfthrow_severity): Thrown by macro &tfthrow_calling ;
    %end;
   

%mend;
/* -----------------------------------------------------------------------
Macro   :    cxlib_attribute_set
Version :    $version$
Author  :    Magnus Mengelbier, Limelogic AB
Project :    https://github.com/limelogic/cxlibsas
-----------------------------------------------------------------------
Description

Utility macro to create/update a cxLib attribute value

-----------------------------------------------------------------------
Parameters

name
    Attribute name/reference

value
    Attribute value


-----------------------------------------------------------------------
License

GNU Public License v3
----------------------------------------------------------------------- */


%macro cxlib_attribute_set( name = , value = );

    %global CXLIB_OPTIONS ;

    %local cxattr_sighup ;

    %* ---  debug header  --- ;
    %if ( %sysmexecdepth = 1 ) or ( %sysfunc(indexw( %upcase(&CXLIB_OPTIONS), DEBUG, %str( ) )) > 0 ) %then %do;

        %put %str(NO)TE:  Macro cxlib_attribute_set ;
        %put %str(NO)TE:  Version $version$ ;

        %cxlib_debug_details( subject = Macro parameters, select = name value, print = N );
    %end;


    %* ---  verify attribute store exists  --- ;

    %if ( %sysfunc(exist( _cxlib_.attr )) = 0 ) %then %do;

        %cxlib_throw( message = The attribute data set does not exist, code = 10021 );
        %goto macro_exit ;

    %end;

    %* ---  end of verify attribute store exists  --- ;



    %* ---  get parameters in data set format  --- ;

    %let cxattr_sighup = 0 ;

    data _cxwrk_.cxattr_inputs;
        
        length name $ 256 value $ 1024 ;

        name = lowcase( strip(symget( 'name' )) );
        value = strip(symget( 'value' ))  ;

        *  simple check that name is characters, digits and specials ._/ ; 
        if not missing(compress( name, "._/", "ad")) then do;
            call symput( 'cxattr_sighup', '1' );
            stop;
        end;

        output;
    run;

    %if ( &syscc > 0 ) %then %do;

        %cxlib_throw( message = Could not read attribute macro inputs );
        %goto macro_exit ;

    %end;

    %if ( &cxattr_sighup = 1 ) %then %do;
        %*  attribute name invalid ;

        %cxlib_throw( message = The attribute name is not valid, code = 10024);
        %goto macro_exit ;

    %end;



    %* ---  update attribute store  --- ;
    proc sql noprint;

        delete from _cxlib_.attr 
            where lowcase(strip(name)) in ( select distinct name from _cxwrk_.cxattr_inputs )
        ;

        insert into _cxlib_.attr (name, value)
            select name, value from _cxwrk_.cxattr_inputs
        ;

    quit;


    %if ( &syscc > 0 ) %then %do;

        %cxlib_throw( message = Could not update attribute );
        %goto macro_exit ;

    %end;




    %* ---  macro exit point  --- ;
    %macro_exit:


    %if ( %sysfunc(indexw( %upcase(&CXLIB_OPTIONS), DEBUG, %str( ) )) = 0 ) and 
        ( %sysfunc(libref(_CXWRK_)) = 0 ) %then %do;

        proc datasets  library = _cxwrk_  nolist nodetails ;
            delete cxattr_: ;  run;
        quit;

    %end;


%mend;
/* -----------------------------------------------------------------------
Macro   :    cxlib_attribute
Version :    $version$
Author  :    Magnus Mengelbier, Limelogic AB
Project :    https://github.com/limelogic/cxlibsas
-----------------------------------------------------------------------
Description

Utility macro to get the value for a cxLib attribute

-----------------------------------------------------------------------
Parameters

name
    Attribute name/reference

return
    Macro variable to assign return value to


-----------------------------------------------------------------------
License

GNU Public License v3
----------------------------------------------------------------------- */


%macro cxlib_attribute( name = , return = );

    %global CXLIB_OPTIONS ;


    %local cxattr_return_scope 
           cxattr_chkvar 
    ;

    %* ---  debug header  --- ;
    %if ( %sysmexecdepth = 1 ) or ( %sysfunc(indexw( %upcase(&CXLIB_OPTIONS), DEBUG, %str( ) )) > 0 ) %then %do;

        %put %str(NO)TE:  Macro cxlib_attribute ;
        %put %str(NO)TE:  Version $version$ ;

        %cxlib_debug_details( subject = Macro parameters, select = name return, print = N );
    %end;


    %* ---  verify attribute store exists  --- ;

    %if ( %sysfunc(exist( _cxlib_.attr )) = 0 ) %then %do;

        %cxlib_throw( message = The attribute data set does not exist, code = 10021 );
        %goto macro_exit ;

    %end;

    %* ---  end of verify attribute store exists  --- ;


    %* ---  validate return variable exists  --- ;

    %let cxattr_return_scope = ;

    %if ( %sysmexecdepth > 1 ) %then %do;
        %* ---  called from a macro  --- ;

        %let cxattr_return_scope = %sysmexecname( %eval( %sysmexecdepth - 1 ) ) ;

        proc sql noprint;
            select distinct name into :cxattr_chkvar separated by " " 
                from dictionary.macros
                where strip(scope) = strip("&cxattr_return_scope") and
                      upcase(strip(name)) = upcase(strip("&return"))
            ;
        quit;

        %if ( &sqlobs ^= 1 ) %then %do;

            %cxlib_throw( message = The specified return variable does not exist, code = 10021 );
            %goto macro_exit ;

        %end;

    %end;

    %* ---  end of validate return variable exists  --- ;


    %* ---  assign return variable  --- ;

    data _null_ ;
        set _cxlib_.attr end = eof ;

        length return_value $ 2048 ;

        *  initialize as an empty string value ;
        if ( _n_ = 1 ) then 
            call missing( return_value );

        *  only use the first value found ;
        if not missing( return_value ) then 
            return;

        *  on match ... pick up the value ;
        if ( strip(lowcase(name)) = strip(lowcase(symget( 'name' ))) ) then 
            return_value = strip(value);

        *  assign the value ... we do this at the end to capture empty string as a return ;
        if eof then do;
            
            if missing(symget('cxattr_return_scope')) then 
                call symputx( symget('return'), return_value, 'G' );
            else
                call symputx( symget('return'), return_value, 'F' );

        end;

    run;

    %if ( &syscc ^= 0 ) %then %do;

        %cxlib_throw( message = Failed to retrieve value for attribute with specified name );
        %goto macro_exit ;

    %end;


    %* ---  end of assign return variable  --- ;


    %* ---  macro exit point  --- ;
    %macro_exit:


%mend;

%cxlib_attribute_set( name = study/id, value = ABC-001 );
%cxlib_attribute_set( name = study/phase, value = II );
%cxlib_attribute_set( name = study/id, value = ABC-002 );

proc print data=_cxlib_.attr; run;

%global rv;
%cxlib_attribute( name = study/id, return = rv );
%put RV=&rv;
