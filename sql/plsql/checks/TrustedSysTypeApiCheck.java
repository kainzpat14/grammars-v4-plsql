import org.antlr.v4.runtime.*;
import org.antlr.v4.runtime.atn.PredictionMode;
import org.antlr.v4.runtime.tree.ParseTreeWalker;

import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.ArrayList;
import java.util.List;

/**
 * API and regression matrix for the narrow trusted SYS type identity used by
 * protected top-level OPAQUE VARYING (*) USING LIBRARY specifications, plus
 * SQL type formal DEFAULT/:= expression coverage.
 */
public final class TrustedSysTypeApiCheck {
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

    static final String EXPLICIT = String.join("\n",
            "CREATE TYPE SYS.ANYDATA AS OPAQUE VARYING (*)",
            "USING LIBRARY SYS.demo_lib (",
            "  STATIC FUNCTION f(p NUMBER DEFAULT 1 + 2) RETURN NUMBER,",
            "  MEMBER FUNCTION g RETURN NUMBER,",
            "  MEMBER PROCEDURE h(p VARCHAR2 DEFAULT demo_fn(1)),",
            "  CONSTRUCTOR FUNCTION ANYDATA RETURN SELF AS RESULT",
            ");",
            "/");

    static final String UNQUALIFIED = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE ANYDATA");

    static final String QUOTED_NAME = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE SYS.\"ANYDATA\"");

    static final String FOLDED = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE sys.anydata");

    static final String QUOTED_LOWER = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE SYS.\"anydata\"");

    static final String WRONG_OWNER = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE APP.ANYDATA");

    static final String QUOTED_LOWER_OWNER = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE \"sys\".ANYDATA");

    static final String WRONG_NAME = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE SYS.OTHER_T");

    static final String BODY = String.join("\n",
            "CREATE TYPE BODY SYS.ANYDATA AS OPAQUE VARYING (*)",
            "USING LIBRARY demo_lib (",
            "  STATIC FUNCTION f RETURN NUMBER",
            ");",
            "END;",
            "/");

    static final String EMBEDDED = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE SYS.\"A\"\"B\"");

    static final String EMBEDDED_WRONG = EXPLICIT.replace(
            "CREATE TYPE SYS.ANYDATA", "CREATE TYPE SYS.\"A\"\"C\"");

    static final String SIBLING = EXPLICIT + "\n" + String.join("\n",
            "CREATE TYPE demo_t AS OPAQUE VARYING (*)",
            "USING LIBRARY demo_lib (",
            "  STATIC FUNCTION f RETURN NUMBER",
            ");",
            "/");

    static final String DOUBLE_TRUSTED = EXPLICIT + "\n" + EXPLICIT;

    static final String DEFAULT_EXPR = String.join("\n",
            "CREATE TYPE demo_t AS OBJECT (",
            "  n NUMBER,",
            "  MEMBER FUNCTION f(p NUMBER DEFAULT 1 + n) RETURN NUMBER,",
            "  MEMBER FUNCTION g(p NUMBER := n * 2) RETURN NUMBER,",
            "  MEMBER PROCEDURE h(p VARCHAR2 DEFAULT demo_pkg.fn(1, 2), q NUMBER := 0),",
            "  CONSTRUCTOR FUNCTION demo_t(x NUMBER DEFAULT 1) RETURN SELF AS RESULT",
            ");",
            "/");

    static final String DEFAULT_MISSING = String.join("\n",
            "CREATE TYPE demo_t AS OBJECT (",
            "  MEMBER FUNCTION f(p NUMBER DEFAULT) RETURN NUMBER",
            ");",
            "/");

    static final String ASSIGN_MISSING = String.join("\n",
            "CREATE TYPE demo_t AS OBJECT (",
            "  MEMBER FUNCTION f(p NUMBER :=) RETURN NUMBER",
            ");",
            "/");

    static final String PACKAGE_OPAQUE = String.join("\n",
            "CREATE PACKAGE demo_pkg AS",
            "  TYPE \"<OPAQUE_1>\" AS OPAQUE FIXED(1)",
            "    USING LIBRARY dummy_lib (STATIC FUNCTION dummy RETURN NUMBER);",
            "END;",
            "/");

    static final String PACKAGE_OPAQUE_VARYING = String.join("\n",
            "CREATE PACKAGE demo_pkg AS",
            "  TYPE demo_t AS OPAQUE VARYING (*)",
            "    USING LIBRARY dummy_lib (STATIC FUNCTION f RETURN NUMBER);",
            "END;",
            "/");

    static String fixture(String root, String name) throws Exception {
        return Files.readString(Paths.get(root,
                "sql/plsql/more-examples", name), StandardCharsets.UTF_8);
    }

    static boolean acceptedTrusted(String sql, String owner, String name,
            PredictionMode mode, boolean buildTree) {
        Streams input = stream(sql);
        PlSqlParser parser = new PlSqlParser(input.tokens);
        parser.reset();
        parser.setTrustedSysTypeIdentity(owner, name);
        return accepted(parser, input, mode, buildTree);
    }

    static boolean acceptedUntrusted(String sql, PredictionMode mode, boolean buildTree) {
        Streams input = stream(sql);
        PlSqlParser parser = new PlSqlParser(input.tokens);
        return accepted(parser, input, mode, buildTree);
    }

    static final class TypeParams extends PlSqlParserBaseListener {
        final List<PlSqlParser.Type_elements_parameterContext> params = new ArrayList<>();
        @Override public void enterType_elements_parameter(PlSqlParser.Type_elements_parameterContext ctx) {
            params.add(ctx);
        }
    }

    static PlSqlParser.Type_elements_parameterContext typeParam(String sql)
            throws Exception {
        Streams input = stream(sql);
        PlSqlParser parser = new PlSqlParser(input.tokens);
        Diagnostics diagnostics = new Diagnostics();
        parser.removeErrorListeners();
        parser.addErrorListener(diagnostics);
        PlSqlParser.Sql_scriptContext tree = parser.sql_script();
        require(diagnostics.count == 0 && input.lexer.count == 0,
                "accessor fixture did not parse cleanly");
        TypeParams params = new TypeParams();
        ParseTreeWalker.DEFAULT.walk(params, tree);
        require(params.params.size() == 1, "expected one type formal, got " + params.params.size());
        return params.params.get(0);
    }

    static String typeWithParam(String parameterTail) {
        return String.join("\n",
                "CREATE TYPE demo_t AS OBJECT (",
                "  MEMBER FUNCTION f(p NUMBER " + parameterTail + ") RETURN NUMBER",
                ");",
                "/");
    }

    static final class Shape extends PlSqlParserBaseListener {
        int opaque;
        int element;
        int subprogram;
        int typeFunction;
        int typeProcedure;
        int constructor;
        int library;
        @Override public void enterOpaque_type_def(PlSqlParser.Opaque_type_defContext ctx) { opaque++; }
        @Override public void enterElement_spec(PlSqlParser.Element_specContext ctx) { element++; }
        @Override public void enterSubprogram_spec(PlSqlParser.Subprogram_specContext ctx) { subprogram++; }
        @Override public void enterType_function_spec(PlSqlParser.Type_function_specContext ctx) { typeFunction++; }
        @Override public void enterType_procedure_spec(PlSqlParser.Type_procedure_specContext ctx) { typeProcedure++; }
        @Override public void enterConstructor_spec(PlSqlParser.Constructor_specContext ctx) { constructor++; }
        @Override public void enterLibrary_name(PlSqlParser.Library_nameContext ctx) { library++; }
    }

    static void checkShape(String root) throws Exception {
        Path fixture = Paths.get(root, "sql/plsql/more-examples/opaque_varying_type_spec.sql");
        Path golden = Paths.get(root, "sql/plsql/more-examples/opaque_varying_type_spec.sql.tree");
        String sql = Files.readString(fixture, StandardCharsets.UTF_8);
        Streams input = stream(sql);
        PlSqlParser parser = new PlSqlParser(input.tokens);
        parser.reset();
        parser.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        Diagnostics diagnostics = new Diagnostics();
        parser.removeErrorListeners();
        parser.addErrorListener(diagnostics);
        parser.getInterpreter().setPredictionMode(PredictionMode.LL);
        PlSqlParser.Sql_scriptContext tree = parser.sql_script();
        require(diagnostics.count == 0 && input.lexer.count == 0,
                "trusted fixture did not parse cleanly");
        Shape shape = new Shape();
        ParseTreeWalker.DEFAULT.walk(shape, tree);
        require(shape.opaque == 1, "opaque_type_def count=" + shape.opaque);
        require(shape.element >= 4, "element_spec count=" + shape.element);
        require(shape.subprogram >= 3, "subprogram_spec count=" + shape.subprogram);
        require(shape.typeFunction >= 1, "type_function_spec count=" + shape.typeFunction);
        require(shape.typeProcedure >= 1, "type_procedure_spec count=" + shape.typeProcedure);
        require(shape.constructor >= 1, "constructor_spec count=" + shape.constructor);
        require(shape.library == 1, "library_name count=" + shape.library);
        String actual = tree.toStringTree(parser).trim();
        String expected = Files.readString(golden, StandardCharsets.UTF_8).trim();
        require(actual.equals(expected), "golden tree mismatch for trusted opaque fixture");
    }

    public static void main(String[] args) throws Exception {
        String root = args.length > 0 ? args[0] : ".";
        int acceptedChecks = 0;
        int rejectedChecks = 0;
        int lifecycleChecks = 0;

        // Full prediction/tree matrix for explicit and unqualified trusted sources.
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                require(acceptedTrusted(EXPLICIT, "SYS", "ANYDATA", mode, buildTree),
                        "explicit trusted opaque rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
                require(acceptedTrusted(UNQUALIFIED, "SYS", "ANYDATA", mode, buildTree),
                        "unqualified trusted opaque rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
                require(acceptedTrusted(QUOTED_NAME, "SYS", "ANYDATA", mode, buildTree),
                        "quoted trusted opaque rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
                require(acceptedTrusted(FOLDED, "SYS", "ANYDATA", mode, buildTree),
                        "folded trusted opaque rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
            }
        }

        // Metadata is required even for explicitly SYS-qualified source.
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                require(!acceptedUntrusted(EXPLICIT, mode, buildTree),
                        "untrusted explicit opaque accepted buildTree=" + buildTree + " mode=" + mode);
                rejectedChecks++;
            }
        }

        // Source owner and name stay authoritative.
        require(!acceptedTrusted(WRONG_OWNER, "SYS", "ANYDATA", PredictionMode.LL, false),
                "trust accepted APP owner");
        rejectedChecks++;
        require(!acceptedTrusted(QUOTED_LOWER_OWNER, "SYS", "ANYDATA", PredictionMode.LL, false),
                "trust accepted \"sys\" owner");
        rejectedChecks++;
        require(!acceptedTrusted(WRONG_NAME, "SYS", "ANYDATA", PredictionMode.LL, false),
                "trust accepted wrong source name");
        rejectedChecks++;
        require(!acceptedTrusted(EXPLICIT, "SYS", "OTHER_T", PredictionMode.LL, false),
                "wrong canonical name accepted");
        rejectedChecks++;
        require(!acceptedTrusted(QUOTED_LOWER, "SYS", "ANYDATA", PredictionMode.SLL, true),
                "quoted lower-case name accepted");
        rejectedChecks++;
        require(!acceptedTrusted(BODY, "SYS", "ANYDATA", PredictionMode.LL, false),
                "opaque form accepted in type body");
        rejectedChecks++;
        require(!acceptedTrusted(SIBLING, "SYS", "ANYDATA", PredictionMode.SLL, true),
                "sibling type inherited trust");
        rejectedChecks++;

        // Malformed committed fixtures still reject with matching trust, so the
        // failure is syntax rather than merely absent identity.
        String[] malformed = {
            "opaque_varying_type_missing_asterisk_invalid.sql",
            "opaque_varying_type_missing_method_invalid.sql",
            "opaque_varying_type_missing_using_invalid.sql"
        };
        for (String name : malformed) {
            String sql = fixture(root, name);
            require(!acceptedTrusted(sql, "SYS", "ANYDATA", PredictionMode.LL, true),
                    "trusted malformed fixture accepted (LL): " + name);
            rejectedChecks++;
            require(!acceptedTrusted(sql, "SYS", "ANYDATA", PredictionMode.SLL, false),
                    "trusted malformed fixture accepted (SLL): " + name);
            rejectedChecks++;
        }

        // The package-local form cannot acquire the top-level opaque permission.
        require(!acceptedTrusted(PACKAGE_OPAQUE_VARYING, "SYS", "ANYDATA", PredictionMode.LL, false),
                "package-local OPAQUE VARYING accepted with trust");
        rejectedChecks++;

        // Trust is per parser instance, never global or inherited.
        Streams isolatedTrusted = stream(EXPLICIT);
        PlSqlParser isolatedA = new PlSqlParser(isolatedTrusted.tokens);
        isolatedA.reset();
        isolatedA.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        require(accepted(isolatedA, isolatedTrusted, PredictionMode.LL, false),
                "isolated trusted instance rejected");
        acceptedChecks++;
        Streams isolatedPlain = stream(EXPLICIT);
        PlSqlParser isolatedB = new PlSqlParser(isolatedPlain.tokens);
        require(!accepted(isolatedB, isolatedPlain, PredictionMode.LL, false),
                "separate untrusted instance inherited trust");
        rejectedChecks++;
        Streams isolatedWrong = stream(EXPLICIT);
        PlSqlParser isolatedC = new PlSqlParser(isolatedWrong.tokens);
        isolatedC.reset();
        isolatedC.setTrustedSysTypeIdentity("SYS", "OTHER_T");
        require(!accepted(isolatedC, isolatedWrong, PredictionMode.LL, false),
                "separate differently-named instance inherited trust");
        rejectedChecks++;

        // Delimited catalog names decode doubled quotes exactly.
        require(acceptedTrusted(EMBEDDED, "SYS", "A\"B", PredictionMode.LL, true),
                "quoted embedded-quote catalog name rejected");
        acceptedChecks++;
        require(!acceptedTrusted(EMBEDDED_WRONG, "SYS", "A\"B", PredictionMode.LL, false),
                "wrong embedded-quote catalog name accepted");
        rejectedChecks++;

        // Same parser, two matching units: trust is per identity, not per file.
        require(acceptedTrusted(DOUBLE_TRUSTED, "SYS", "ANYDATA", PredictionMode.LL, false),
                "two matching units rejected");
        acceptedChecks++;

        // Fail-closed trust inputs clear both fields.
        String[][] invalid = {
            { "sys", "ANYDATA" }, { "Sys", "ANYDATA" }, { "SYS ", "ANYDATA" },
            { " SYS", "ANYDATA" }, { "\"SYS\"", "ANYDATA" },
            { "SYS", "" }, { null, "ANYDATA" }, { "SYS", null }
        };
        for (String[] pair : invalid) {
            PlSqlParser parser = new PlSqlParser(stream(EXPLICIT).tokens);
            parser.setTrustedSysTypeIdentity(pair[0], pair[1]);
            require(parser.getTrustedSysTypeOwner() == null, "invalid owner stored: " + pair[0]);
            require(parser.getTrustedSysTypeName() == null, "invalid name stored: " + pair[1]);
            lifecycleChecks++;
        }

        // Getter/clear contract.
        PlSqlParser api = new PlSqlParser(stream(EXPLICIT).tokens);
        api.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        require("SYS".equals(api.getTrustedSysTypeOwner()), "owner getter lost value");
        require("ANYDATA".equals(api.getTrustedSysTypeName()), "name getter lost value");
        api.clearTrustedSysTypeIdentity();
        require(api.getTrustedSysTypeOwner() == null && api.getTrustedSysTypeName() == null,
                "clear did not clear both fields");
        lifecycleChecks++;

        // reset() clears trust and seeks the existing stream back to the start.
        Streams reuseInput = stream(EXPLICIT);
        PlSqlParser reuse = new PlSqlParser(reuseInput.tokens);
        reuse.reset();
        reuse.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        require(accepted(reuse, reuseInput, PredictionMode.LL, false), "reuse setup rejected");
        lifecycleChecks++;
        reuse.reset();
        require(reuse.getTrustedSysTypeOwner() == null && reuse.getTrustedSysTypeName() == null,
                "reset did not clear getters");
        require(!accepted(reuse, reuseInput, PredictionMode.LL, false),
                "reset on same stream leaked trust");
        lifecycleChecks++;
        reuse.reset();
        reuse.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        require(accepted(reuse, reuseInput, PredictionMode.SLL, true),
                "reapply after reset rejected");
        lifecycleChecks++;

        // Token-stream replacement is another trust boundary.
        reuse.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        Streams afterStream = stream(EXPLICIT);
        reuse.setTokenStream(afterStream.tokens);
        require(reuse.getTrustedSysTypeOwner() == null && reuse.getTrustedSysTypeName() == null,
                "setTokenStream did not clear getters");
        require(!accepted(reuse, afterStream, PredictionMode.LL, false),
                "setTokenStream leaked trust");
        lifecycleChecks++;

        // The existing STANDARD package identity is independent.
        Streams standardInput = stream(String.join("\n",
                "CREATE PACKAGE SYS.STANDARD AS",
                "  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;",
                "END;",
                "/"));
        PlSqlParser standard = new PlSqlParser(standardInput.tokens);
        standard.setTrustedSysTypeIdentity("SYS", "ANYDATA");
        require(accepted(standard, standardInput, PredictionMode.LL, false),
                "type identity interfered with explicit STANDARD");
        acceptedChecks++;
        Streams ordinaryInput = stream(EXPLICIT);
        PlSqlParser ordinary = new PlSqlParser(ordinaryInput.tokens);
        ordinary.setTrustedStandardSpecOwner("SYS");
        require(!accepted(ordinary, ordinaryInput, PredictionMode.LL, false),
                "STANDARD trust enabled opaque type");
        rejectedChecks++;

        // SQL type formal DEFAULT/:= expressions, including non-literals.
        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                require(acceptedUntrusted(DEFAULT_EXPR, mode, buildTree),
                        "DEFAULT/:= type formals rejected buildTree=" + buildTree + " mode=" + mode);
                acceptedChecks++;
            }
        }
        require(!acceptedUntrusted(DEFAULT_MISSING, PredictionMode.LL, false),
                "DEFAULT without expression accepted");
        rejectedChecks++;
        require(!acceptedUntrusted(ASSIGN_MISSING, PredictionMode.SLL, true),
                ":= without expression accepted");
        rejectedChecks++;

        // Preserve the generated ASSIGN_OP()/constant() children for literal
        // defaults while routing non-literals and DEFAULT through expression().
        PlSqlParser.Type_elements_parameterContext literal =
                typeParam(typeWithParam(":= 1"));
        require(literal.ASSIGN_OP() != null && literal.constant() != null
                        && literal.expression() == null,
                ":= 1 lost ASSIGN_OP/constant shape");
        PlSqlParser.Type_elements_parameterContext assignExpr =
                typeParam(typeWithParam(":= 1 + 2"));
        require(assignExpr.ASSIGN_OP() != null && assignExpr.constant() == null
                        && assignExpr.expression() != null,
                ":= 1 + 2 did not use expression()");
        PlSqlParser.Type_elements_parameterContext defaultExpr =
                typeParam(typeWithParam("DEFAULT 1 + 2"));
        require(defaultExpr.ASSIGN_OP() == null && defaultExpr.constant() == null
                        && defaultExpr.expression() != null,
                "DEFAULT expression did not use expression()");
        acceptedChecks += 3;

        // Existing package-local OPAQUE FIXED form is unchanged by either trust mode.
        require(acceptedUntrusted(PACKAGE_OPAQUE, PredictionMode.LL, false),
                "package-local OPAQUE FIXED form regressed");
        acceptedChecks++;
        require(acceptedTrusted(PACKAGE_OPAQUE, "SYS", "ANYDATA", PredictionMode.LL, false),
                "package-local OPAQUE FIXED rejected with type trust");
        acceptedChecks++;

        checkShape(root);

        System.out.println("TRUSTED SYS TYPE API OK: accepted=" + acceptedChecks
                + " rejected=" + rejectedChecks + " lifecycle=" + lifecycleChecks
                + " shape=opaque/element/subprogram/function/procedure/constructor/library");
    }
}
