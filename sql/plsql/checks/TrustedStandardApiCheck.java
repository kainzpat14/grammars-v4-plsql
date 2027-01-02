import org.antlr.v4.runtime.*;
import org.antlr.v4.runtime.atn.PredictionMode;

/**
 * API regression for the trusted SYS.STANDARD specification context.
 * Covers the caller-supplied owner, fail-closed defaults, explicit source owner
 * precedence, reset/setTokenStream lifecycle, parser reuse, mixed scripts,
 * LL/SLL prediction, and tree building on/off.
 */
public final class TrustedStandardApiCheck {
    static final class Diagnostics extends BaseErrorListener {
        int count;
        @Override
        public void syntaxError(Recognizer<?, ?> recognizer, Object symbol, int line,
                int column, String message, RecognitionException error) {
            count++;
        }
    }

    static final class Streams {
        final CommonTokenStream tokens;
        final Diagnostics lexer;
        Streams(CommonTokenStream tokens, Diagnostics lexer) {
            this.tokens = tokens;
            this.lexer = lexer;
        }
    }

    static Streams stream(String sql) {
        CharStream chars = CharStreams.fromString(sql);
        PlSqlLexer lexer = new PlSqlLexer(chars);
        Diagnostics diagnostics = new Diagnostics();
        lexer.removeErrorListeners();
        lexer.addErrorListener(diagnostics);
        return new Streams(new CommonTokenStream(lexer), diagnostics);
    }

    static boolean accepted(PlSqlParser parser, Streams input,
            PredictionMode mode, boolean buildTree) {
        Diagnostics diagnostics = new Diagnostics();
        parser.removeErrorListeners();
        parser.addErrorListener(diagnostics);
        parser.setBuildParseTree(buildTree);
        parser.getInterpreter().setPredictionMode(mode);
        parser.sql_script();
        int errors = input.lexer.count + diagnostics.count;
        return errors == 0 && input.tokens.LA(1) == Token.EOF;
    }

    static void require(boolean condition, String message) {
        if (!condition)
            throw new AssertionError(message);
    }

    static final String TRUSTED = String.join("\n",
            "CREATE PACKAGE STANDARD AS",
            "  e EXCEPTION;",
            "  PRAGMA EXCEPTION_INIT(e, '-6511');",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "  FUNCTION 'IS NULL'(a BOOLEAN) RETURN BOOLEAN;",
            "  FUNCTION CARDINALITY(collection IN NUMBER) RETURN NUMBER;",
            "  PRAGMA BUILTIN(CARDINALITY,1,1,1);",
            "  PRAGMA FIPSFLAG(CARDINALITY,1452);",
            "  FUNCTION demo_fn RETURN NUMBER;",
            "  PRAGMA INTERFACE(C,demo_fn,\"demo_symbol\");",
            "  PRAGMA INTERFACE(C,demo_fn,\"demo_symbol\",1);",
            "  PRAGMA INTERFACE(C,'=',\"demo_symbol\",1);",
            "  PRAGMA INTERFACE(C,'CURRENT_DATE',\"demo_symbol\",1);",
            "  PRAGMA INTERFACE(C,'CURRENT_TIME',\"demo_symbol\",1);",
            "  PRAGMA INTERFACE(C,'CURRENT_TIMESTAMP',\"demo_symbol\",1);",
            "  TYPE TIME IS NEW DATE_BASE;",
            "  PRAGMA NEW_NAMES('8.1.5',TIME);",
            "  PRAGMA NEW_NAMES('8.1.5',TIME,second_name);",
            "  PRAGMA NEW_NAMES('8.1.5',TIME,\"mixed_name\");",
            "END;",
            "/");

    static final String TRUSTED_QUOTED = String.join("\n",
            "CREATE PACKAGE \"STANDARD\" AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/");

    static final String TRUSTED_LOWER = String.join("\n",
            "CREATE PACKAGE standard AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/");

    static final String WRONG_CASE_NAME = String.join("\n",
            "CREATE PACKAGE \"Standard\" AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/");

    static final String EXPLICIT_SYS = TRUSTED.replace("CREATE PACKAGE STANDARD AS",
            "CREATE PACKAGE SYS.STANDARD AS");

    static final String EXPLICIT_WRONG_OWNER = TRUSTED.replace("CREATE PACKAGE STANDARD AS",
            "CREATE PACKAGE APP.STANDARD AS");

    static final String EXPLICIT_QUOTED_LOWER_OWNER = TRUSTED.replace("CREATE PACKAGE STANDARD AS",
            "CREATE PACKAGE \"sys\".STANDARD AS");

    static final String BODY = String.join("\n",
            "CREATE PACKAGE BODY SYS.STANDARD AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN IS BEGIN RETURN a; END;",
            "END;",
            "/");

    static final String ORDINARY_OPERATOR = String.join("\n",
            "CREATE PACKAGE demo_pkg AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/");

    static final String ORDINARY_COLLECTION = String.join("\n",
            "CREATE PACKAGE demo_pkg AS",
            "  FUNCTION f(collection IN NUMBER) RETURN NUMBER;",
            "END;",
            "/");

    static final String MIXED = String.join("\n",
            "CREATE PACKAGE SYS.STANDARD AS",
            "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/",
            "CREATE PACKAGE STANDARD AS",
            "  FUNCTION 'IS NULL'(a BOOLEAN) RETURN BOOLEAN;",
            "END;",
            "/");

    // Synthetic inventory control; names only, no Oracle source text.
    static final String[] STANDARD_OPERATOR_NAMES = {
            "(+)", "!=", "!=ALL", "!=ANY",
            "!=SOME", "*", "**", "+",
            "-", "/", "<", "<=",
            "<=ALL", "<=ANY", "<=SOME", "<ALL",
            "<ANY", "<SOME", "=", "=ALL",
            "=ANY", "=SOME", ">", ">=",
            ">=ALL", ">=ANY", ">=SOME", ">ALL",
            ">ANY", ">SOME", "IS A SET", "IS DANGLING",
            "IS EMPTY", "IS INFINITE", "IS NAN", "IS NOT A SET",
            "IS NOT DANGLING", "IS NOT EMPTY", "IS NOT INFINITE", "IS NOT NAN",
            "IS NOT NULL", "IS NULL", "LIKE", "LIKE2",
            "LIKE4", "LIKEC", "MOD", "MULTISET_EXCEPT_ALL",
            "MULTISET_EXCEPT_DISTINCT", "MULTISET_INTERSECT_ALL", "MULTISET_INTERSECT_DISTINCT", "MULTISET_UNION_ALL",
            "MULTISET_UNION_DISTINCT", "NOT", "NOT_LIKE", "NOT_LIKE2",
            "NOT_LIKE4", "NOT_LIKEC", "PRIOR", "REM",
            "REMAINDER", "SUBMULTISET", "||"
    };

    static final String[] STANDARD_INTERFACE_KEYWORDS = {
            "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
    };

    static final String[] STANDARD_INTERFACE_NAMES = buildInterfaceNames();

    static String[] buildInterfaceNames() {
        String[] names = new String[STANDARD_OPERATOR_NAMES.length
                + STANDARD_INTERFACE_KEYWORDS.length];
        System.arraycopy(STANDARD_OPERATOR_NAMES, 0, names, 0,
                STANDARD_OPERATOR_NAMES.length);
        System.arraycopy(STANDARD_INTERFACE_KEYWORDS, 0, names,
                STANDARD_OPERATOR_NAMES.length, STANDARD_INTERFACE_KEYWORDS.length);
        return names;
    }

    static String inventory(String header) {
        StringBuilder sql = new StringBuilder(header).append('\n');
        sql.append("  FUNCTION demo_fn RETURN NUMBER;\n");
        for (String name : STANDARD_OPERATOR_NAMES)
            sql.append("  FUNCTION '").append(name)
                    .append("'(a BOOLEAN) RETURN BOOLEAN;\n");
        for (String name : STANDARD_INTERFACE_NAMES)
            sql.append("  PRAGMA INTERFACE(C,'").append(name)
                    .append("',\"demo_symbol\",1);\n");
        sql.append("END;\n/\n");
        return sql.toString();
    }

    static String declaration(String header, String name) {
        return header + "\n  FUNCTION '" + name
                + "'(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;\nEND;\n/\n";
    }

    static String bodyDeclaration(String name) {
        return "CREATE PACKAGE BODY SYS.STANDARD AS\n  FUNCTION '" + name
                + "'(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN IS BEGIN RETURN a; END;\n"
                + "END;\n/\n";
    }

    static String interfacePragma(String header, String name) {
        return header + "\n  FUNCTION demo_fn RETURN NUMBER;\n"
                + "  PRAGMA INTERFACE(C,'" + name
                + "',\"demo_symbol\",1);\nEND;\n/\n";
    }

    static String bodyInterface(String name) {
        return "CREATE PACKAGE BODY SYS.STANDARD AS\n"
                + "  FUNCTION demo_fn RETURN NUMBER IS BEGIN RETURN 1; END;\n"
                + "  PRAGMA INTERFACE(C,'" + name
                + "',\"demo_symbol\",1);\nEND;\n/\n";
    }

    static boolean rejected(String sql, boolean trust) {
        Streams input = stream(sql);
        PlSqlParser parser = new PlSqlParser(input.tokens);
        if (trust) {
            parser.reset();
            parser.setTrustedStandardSpecOwner("SYS");
        }
        return !accepted(parser, input, PredictionMode.LL, false);
    }

    public static void main(String[] args) {
        int acceptedChecks = 0;
        int rejectedChecks = 0;
        int lifecycleChecks = 0;

        // Trusted unqualified spec in the full matrix.
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                Streams input = stream(TRUSTED);
                PlSqlParser parser = new PlSqlParser(input.tokens);
                parser.reset();
                parser.setTrustedStandardSpecOwner("SYS");
                require(accepted(parser, input, mode, buildTree),
                        "trusted STANDARD rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
            }
        }

        // Full inventory in trusted-unqualified and explicit-SYS contexts.
        String trustedInventory = inventory("CREATE PACKAGE STANDARD AS");
        String explicitInventory = inventory("CREATE PACKAGE SYS.STANDARD AS");
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                Streams trustedInput = stream(trustedInventory);
                PlSqlParser trustedParser = new PlSqlParser(trustedInput.tokens);
                trustedParser.reset();
                trustedParser.setTrustedStandardSpecOwner("SYS");
                require(accepted(trustedParser, trustedInput, mode, buildTree),
                        "trusted inventory rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;

                Streams explicitInput = stream(explicitInventory);
                PlSqlParser explicitParser = new PlSqlParser(explicitInput.tokens);
                require(accepted(explicitParser, explicitInput, mode, buildTree),
                        "explicit inventory rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
            }
        }

        // Every inventory name stays rejected outside the protected spec context.
        for (String name : STANDARD_OPERATOR_NAMES) {
            require(rejected(declaration("CREATE PACKAGE demo_pkg AS", name), true),
                    "ordinary declaration accepted: " + name);
            rejectedChecks++;
            require(rejected(declaration("CREATE PACKAGE APP.STANDARD AS", name), true),
                    "wrong-owner declaration accepted: " + name);
            rejectedChecks++;
            require(rejected(bodyDeclaration(name), true),
                    "body declaration accepted: " + name);
            rejectedChecks++;
        }
        for (String name : STANDARD_INTERFACE_NAMES) {
            require(rejected(interfacePragma("CREATE PACKAGE demo_pkg AS", name), true),
                    "ordinary INTERFACE accepted: " + name);
            rejectedChecks++;
            require(rejected(interfacePragma("CREATE PACKAGE APP.STANDARD AS", name), true),
                    "wrong-owner INTERFACE accepted: " + name);
            rejectedChecks++;
            require(rejected(bodyInterface(name), true),
                    "body INTERFACE accepted: " + name);
            rejectedChecks++;
        }

        // Joined and out-of-scope literals must never match by substring.
        require(rejected(declaration("CREATE PACKAGE SYS.STANDARD AS", "!=,!=ALL"), false),
                "joined operator declaration accepted");
        rejectedChecks++;
        require(rejected(interfacePragma("CREATE PACKAGE SYS.STANDARD AS", "!=,!=ALL"), false),
                "joined operator INTERFACE accepted");
        rejectedChecks++;
        require(rejected(interfacePragma("CREATE PACKAGE SYS.STANDARD AS",
                "CURRENT_DATE,CURRENT_TIME"), false),
                "joined CURRENT_* INTERFACE accepted");
        rejectedChecks++;
        require(rejected(declaration("CREATE PACKAGE SYS.STANDARD AS", "CURRENT_DATE"), false),
                "CURRENT_DATE function declaration accepted");
        rejectedChecks++;

        // Quoted/lowercase source name with trust, and wrong casing without.
        Streams quoted = stream(TRUSTED_QUOTED);
        PlSqlParser quotedParser = new PlSqlParser(quoted.tokens);
        quotedParser.reset();
        quotedParser.setTrustedStandardSpecOwner("SYS");
        require(accepted(quotedParser, quoted, PredictionMode.LL, false), "quoted STANDARD rejected");
        acceptedChecks++;

        Streams lower = stream(TRUSTED_LOWER);
        PlSqlParser lowerParser = new PlSqlParser(lower.tokens);
        lowerParser.reset();
        lowerParser.setTrustedStandardSpecOwner("SYS");
        require(accepted(lowerParser, lower, PredictionMode.SLL, false), "lowercase standard rejected");
        acceptedChecks++;

        // Default absent trust rejects all new forms.
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                Streams input = stream(TRUSTED);
                PlSqlParser parser = new PlSqlParser(input.tokens);
                require(!accepted(parser, input, mode, buildTree),
                        "untrusted STANDARD accepted buildTree=" + buildTree + " mode=" + mode);
                rejectedChecks++;
            }
        }

        // Non-canonical owner values fail closed.
        String[] invalidOwners = { "sys", "Sys", "SYS ", " SYS", "\"SYS\"", "", null };
        for (String owner : invalidOwners) {
            Streams input = stream(TRUSTED);
            PlSqlParser parser = new PlSqlParser(input.tokens);
            parser.reset();
            parser.setTrustedStandardSpecOwner(owner);
            require(!accepted(parser, input, PredictionMode.LL, false),
                    "non-canonical owner enabled: " + owner);
            rejectedChecks++;
        }

        // Quoted wrong case package name stays rejected even with trust.
        Streams wrongCase = stream(WRONG_CASE_NAME);
        PlSqlParser wrongCaseParser = new PlSqlParser(wrongCase.tokens);
        wrongCaseParser.reset();
        wrongCaseParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(wrongCaseParser, wrongCase, PredictionMode.LL, false),
                "\"Standard\" accepted as STANDARD");
        rejectedChecks++;

        // Explicit source owner remains authoritative.
        Streams explicit = stream(EXPLICIT_SYS);
        PlSqlParser explicitParser = new PlSqlParser(explicit.tokens);
        require(accepted(explicitParser, explicit, PredictionMode.LL, false),
                "explicit SYS.STANDARD rejected without trust");
        acceptedChecks++;

        Streams wrongOwner = stream(EXPLICIT_WRONG_OWNER);
        PlSqlParser wrongOwnerParser = new PlSqlParser(wrongOwner.tokens);
        wrongOwnerParser.reset();
        wrongOwnerParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(wrongOwnerParser, wrongOwner, PredictionMode.LL, false),
                "trust overrode explicit APP owner");
        rejectedChecks++;

        Streams quotedLowerOwner = stream(EXPLICIT_QUOTED_LOWER_OWNER);
        PlSqlParser quotedLowerParser = new PlSqlParser(quotedLowerOwner.tokens);
        quotedLowerParser.reset();
        quotedLowerParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(quotedLowerParser, quotedLowerOwner, PredictionMode.LL, false),
                "trust overrode explicit \"sys\" owner");
        rejectedChecks++;

        // Package body and ordinary packages never get the new forms.
        Streams body = stream(BODY);
        PlSqlParser bodyParser = new PlSqlParser(body.tokens);
        bodyParser.reset();
        bodyParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(bodyParser, body, PredictionMode.LL, false), "package body accepted operator name");
        rejectedChecks++;

        Streams ordinaryOperator = stream(ORDINARY_OPERATOR);
        PlSqlParser ordinaryOperatorParser = new PlSqlParser(ordinaryOperator.tokens);
        ordinaryOperatorParser.reset();
        ordinaryOperatorParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(ordinaryOperatorParser, ordinaryOperator, PredictionMode.LL, false),
                "ordinary package accepted operator name");
        rejectedChecks++;

        Streams ordinaryCollection = stream(ORDINARY_COLLECTION);
        PlSqlParser ordinaryCollectionParser = new PlSqlParser(ordinaryCollection.tokens);
        ordinaryCollectionParser.reset();
        ordinaryCollectionParser.setTrustedStandardSpecOwner("SYS");
        require(!accepted(ordinaryCollectionParser, ordinaryCollection, PredictionMode.LL, false),
                "ordinary package accepted COLLECTION formal");
        rejectedChecks++;

        // Mixed script: explicit unit plus trusted unqualified unit.
        Streams mixed = stream(MIXED);
        PlSqlParser mixedParser = new PlSqlParser(mixed.tokens);
        mixedParser.reset();
        mixedParser.setTrustedStandardSpecOwner("SYS");
        require(accepted(mixedParser, mixed, PredictionMode.SLL, true), "trusted mixed script rejected");
        acceptedChecks++;

        Streams mixedUntrusted = stream(MIXED);
        PlSqlParser mixedUntrustedParser = new PlSqlParser(mixedUntrusted.tokens);
        require(!accepted(mixedUntrustedParser, mixedUntrusted, PredictionMode.LL, true),
                "untrusted mixed script accepted");
        rejectedChecks++;

        // Same-parser reuse without changing the stream: reset clears trust and
        // seeks the existing stream back to the start; reapply then succeeds.
        Streams reuseInput = stream(trustedInventory);
        PlSqlParser reuse = new PlSqlParser(reuseInput.tokens);
        reuse.reset();
        reuse.setTrustedStandardSpecOwner("SYS");
        require(accepted(reuse, reuseInput, PredictionMode.LL, false), "reuse setup accepted failed");
        lifecycleChecks++;

        reuse.reset();
        require(reuse.getTrustedStandardSpecOwner() == null, "reset did not clear getter");
        require(!accepted(reuse, reuseInput, PredictionMode.LL, false),
                "reset on same stream leaked trust");
        lifecycleChecks++;

        reuse.reset();
        reuse.setTrustedStandardSpecOwner("SYS");
        require(accepted(reuse, reuseInput, PredictionMode.SLL, true),
                "reapply on same stream after reset failed");
        lifecycleChecks++;

        // Changing the stream is also a boundary and cannot carry trust.
        reuse.setTrustedStandardSpecOwner("SYS");
        Streams afterStream = stream(trustedInventory);
        reuse.setTokenStream(afterStream.tokens);
        require(reuse.getTrustedStandardSpecOwner() == null, "setTokenStream did not clear getter");
        require(!accepted(reuse, afterStream, PredictionMode.LL, false),
                "setTokenStream leaked trust");
        lifecycleChecks++;

        // Getter/clear contract.
        reuse.clearTrustedStandardSpecOwner();
        require(reuse.getTrustedStandardSpecOwner() == null, "clear did not clear");
        reuse.setTrustedStandardSpecOwner("SYS");
        require("SYS".equals(reuse.getTrustedStandardSpecOwner()), "getter lost value");
        reuse.setTrustedStandardSpecOwner(null);
        require(reuse.getTrustedStandardSpecOwner() == null, "null did not clear");
        lifecycleChecks++;

        System.out.println("STANDARD INVENTORY: declarations="
                + STANDARD_OPERATOR_NAMES.length + " interface="
                + STANDARD_INTERFACE_NAMES.length);
        System.out.println("TRUSTED STANDARD API OK: accepted=" + acceptedChecks
                + " rejected=" + rejectedChecks + " lifecycle=" + lifecycleChecks);
    }
}
