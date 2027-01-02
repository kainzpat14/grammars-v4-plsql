import org.antlr.v4.runtime.*;
import org.antlr.v4.runtime.tree.ParseTreeWalker;

import java.nio.charset.StandardCharsets;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * Targeted regression check for #4: PL/SQL declarations and assignments named
 * REM/REMARK must remain visible after internal semicolons, while standalone
 * SQL*Plus REM/REMARK lines must stay on the hidden channel.
 *
 * Parse success alone is not enough: this checks the lexer token stream and the
 * declaration/assignment nodes in the parse tree. It also re-runs the lexer
 * after reset() so stale PL/SQL buffer state cannot leak across inputs.
 */
public final class RemarkVisibilityCheck {
    private static final class Check extends PlSqlParserBaseListener {
        final List<String> declarations = new ArrayList<>();
        final List<String> assignments = new ArrayList<>();

        @Override
        public void enterVariable_declaration(PlSqlParser.Variable_declarationContext ctx) {
            declarations.add(ctx.getText().toLowerCase(Locale.ROOT));
        }

        @Override
        public void enterAssignment_statement(PlSqlParser.Assignment_statementContext ctx) {
            assignments.add(ctx.getText().toLowerCase(Locale.ROOT));
        }
    }

    private static final class Summary {
        int remIds;
        int remarkIds;
        final List<Token> remarkComments = new ArrayList<>();
    }

    private static void require(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static Summary summarize(CommonTokenStream tokens) {
        Summary summary = new Summary();
        for (Token token : tokens.getTokens()) {
            if (token.getType() == PlSqlLexer.REMARK_COMMENT) {
                summary.remarkComments.add(token);
            }
            if (token.getChannel() == Token.DEFAULT_CHANNEL && token.getType() == PlSqlLexer.REGULAR_ID) {
                String text = token.getText();
                if ("rem".equalsIgnoreCase(text)) summary.remIds++;
                if ("remark".equalsIgnoreCase(text)) summary.remarkIds++;
            }
        }
        return summary;
    }

    private static void requireStandaloneComments(Summary summary) {
        require(summary.remarkComments.size() == 8,
                "expected exactly the 8 standalone SQL*Plus REM/REMARK comments, found "
                        + summary.remarkComments.size() + ": " + summary.remarkComments);
        for (Token token : summary.remarkComments) {
            String text = token.getText().toUpperCase(Locale.ROOT);
            require(text.startsWith("REM"), "unexpected hidden token: " + token.getText());
        }
    }

    private static void requireVisibleIdentifiers(Summary summary) {
        require(summary.remIds >= 4, "expected at least 4 visible 'rem' identifiers, found " + summary.remIds);
        require(summary.remarkIds >= 4,
                "expected at least 4 visible 'remark' identifiers, found " + summary.remarkIds);
    }

    public static void main(String[] args) throws Exception {
        String path = args.length > 0
                ? args[0]
                : "sql/plsql/examples/remark_plsql_identifiers.sql";
        CharStream cs = CharStreams.fromFileName(path, StandardCharsets.UTF_8);
        PlSqlLexer lexer = new PlSqlLexer(cs);
        List<String> diagnostics = new ArrayList<>();
        lexer.removeErrorListeners();
        lexer.addErrorListener(new BaseErrorListener() {
            @Override
            public void syntaxError(Recognizer<?, ?> recognizer, Object offendingSymbol,
                                    int line, int charPositionInLine, String msg, RecognitionException e) {
                diagnostics.add("lexer " + line + ":" + charPositionInLine + " " + msg);
            }
        });

        CommonTokenStream tokens = new CommonTokenStream(lexer);
        tokens.fill();
        Summary summary = summarize(tokens);

        PlSqlParser parser = new PlSqlParser(tokens);
        parser.removeErrorListeners();
        parser.addErrorListener(new BaseErrorListener() {
            @Override
            public void syntaxError(Recognizer<?, ?> recognizer, Object offendingSymbol,
                                    int line, int charPositionInLine, String msg, RecognitionException e) {
                diagnostics.add("parser " + line + ":" + charPositionInLine + " " + msg);
            }
        });
        PlSqlParser.Sql_scriptContext tree = parser.sql_script();
        require(tokens.LA(1) == Token.EOF, "sql_script did not consume the whole token stream");
        require(diagnostics.isEmpty(), "lexer/parser diagnostics: " + diagnostics);
        require(tree != null, "sql_script produced no parse tree");

        Check check = new Check();
        ParseTreeWalker.DEFAULT.walk(check, tree);

        requireVisibleIdentifiers(summary);
        requireStandaloneComments(summary);

        long remDeclarations = check.declarations.stream().filter(s -> s.contains("rem")).count();
        long remarkDeclarations = check.declarations.stream().filter(s -> s.contains("remark")).count();
        require(remDeclarations >= 2, "expected 'rem' variable declarations in both units, found " + remDeclarations);
        require(remarkDeclarations >= 2,
                "expected 'remark' variable declarations in both units, found " + remarkDeclarations);

        long remAssignments = check.assignments.stream().filter(s -> s.contains("rem:=")).count();
        long remarkAssignments = check.assignments.stream().filter(s -> s.contains("remark:=")).count();
        require(remAssignments >= 4, "expected 'rem' assignments in both units and nested routine, found " + remAssignments);
        require(remarkAssignments >= 4,
                "expected 'remark' assignments in both units and nested routine, found " + remarkAssignments);
        require(check.assignments.stream().anyMatch(s -> s.contains("rem:=5")),
                "nested subroutine 'rem' assignment is missing from the parse tree");
        require(check.assignments.stream().anyMatch(s -> s.contains("remark:=8")),
                "package-body 'remark' assignment is missing from the parse tree");

        // reset() must clear the PL/SQL buffer and all command-boundary state.
        lexer.reset();
        CommonTokenStream resetTokens = new CommonTokenStream(lexer);
        resetTokens.fill();
        Summary afterReset = summarize(resetTokens);
        requireVisibleIdentifiers(afterReset);
        requireStandaloneComments(afterReset);

        System.out.println("PASS " + Paths.get(path).toAbsolutePath());
        System.out.println("  visible rem identifiers=" + summary.remIds
                + ", remark identifiers=" + summary.remarkIds);
        System.out.println("  declarations=" + check.declarations);
        System.out.println("  assignments=" + check.assignments);
        System.out.println("  standalone SQL*Plus comments=" + summary.remarkComments.size());
        System.out.println("  reset re-lex: rem=" + afterReset.remIds
                + ", remark=" + afterReset.remarkIds
                + ", standalone comments=" + afterReset.remarkComments.size());
    }
}
