/* cap input rows for the captured run */
options obs=100;

/* what the -sysparm command-line argument carries in the original header example */
options sysparm="STUDYID=ABC001,REPORTID=R1,SUBJECTIDS=11223344,OUTPUTDIR=.,OUTPUTFILE=ABC001_11223344(test).pdf";

/* the script names an in-house ODS style, CUSTOM, that is not in the repository; stand in for it */
proc template;
    define style styles.custom;
        parent = styles.default;
    end;
run;
