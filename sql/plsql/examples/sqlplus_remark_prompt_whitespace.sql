SET SERVEROUTPUT ON
REMARK ! SQL*Plus comment following a command without a semicolon
REM space-separated remark
REM	tab-separated remark
REMARK space-separated remark in long form
REMARK	tab-separated remark in long form
PROMPT space-separated prompt
PROMPT	tab-separated prompt
SELECT 1 FROM dual;
/

SELECT
remark
FROM (SELECT 1 AS remark FROM dual);

UPDATE t
SET x =
remark
WHERE id = 1;
