import org.antlr.v4.runtime.*;
import org.antlr.v4.runtime.atn.PredictionMode;

import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;

/**
 * Regression for the stateless EXCEPTION_INIT context predicate:
 * tree building on/off, LL/SLL prediction, lazy and filled streams, and
 * parser reuse after errors. Lexer and parser errors are both counted.
 */
public final class ContextStateCheck {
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

    static Streams stream(String path, boolean fill) throws Exception {
        CharStream chars = CharStreams.fromFileName(path, StandardCharsets.UTF_8);
        PlSqlLexer lexer = new PlSqlLexer(chars);
        Diagnostics lexerDiagnostics = new Diagnostics();
        lexer.removeErrorListeners();
        lexer.addErrorListener(lexerDiagnostics);
        CommonTokenStream tokens = new CommonTokenStream(lexer);
        if (fill)
            tokens.fill();
        return new Streams(tokens, lexerDiagnostics);
    }

    static final class Result {
        final boolean accepted;
        final int errors;
        Result(boolean accepted, int errors) {
            this.accepted = accepted;
            this.errors = errors;
        }
    }

    static Result parse(PlSqlParser parser, Streams input,
            PredictionMode mode, boolean buildTree) {
        Diagnostics parserDiagnostics = new Diagnostics();
        parser.removeErrorListeners();
        parser.addErrorListener(parserDiagnostics);
        parser.setBuildParseTree(buildTree);
        parser.getInterpreter().setPredictionMode(mode);
        parser.sql_script();
        int errors = input.lexer.count + parserDiagnostics.count;
        return new Result(errors == 0 && input.tokens.LA(1) == Token.EOF, errors);
    }

    static void require(boolean condition, String message) {
        if (!condition)
            throw new AssertionError(message);
    }

    public static void main(String[] args) throws Exception {
        require(args.length >= 2, "usage: ContextStateCheck <accepted.sql> <rejected.sql>...");
        String accepted = args[0];
        List<String> rejected = Arrays.asList(args).subList(1, args.length);
        int acceptedChecks = 0;
        int rejectedChecks = 0;
        int reuseChecks = 0;

        for (boolean buildTree : new boolean[] { true, false }) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                // Tree-enabled paths fill the stream; tree-disabled paths stay lazy.
                Streams input = stream(accepted, buildTree);
                PlSqlParser parser = new PlSqlParser(input.tokens);
                Result result = parse(parser, input, mode, buildTree);
                require(result.accepted, "accepted fixture failed buildTree=" + buildTree
                        + " mode=" + mode + " errors=" + result.errors);
                acceptedChecks++;
            }
        }

        for (String path : rejected) {
            for (PredictionMode mode : new PredictionMode[] { PredictionMode.LL, PredictionMode.SLL }) {
                Streams input = stream(path, false);
                PlSqlParser parser = new PlSqlParser(input.tokens);
                Result result = parse(parser, input, mode, false);
                require(!result.accepted, "rejected fixture parsed buildTree=false mode="
                        + mode + " errors=" + result.errors + ": " + path);
                rejectedChecks++;
            }
        }

        // Reuse one parser after an error, then after a success, without leakage.
        String firstRejected = rejected.get(0);
        Streams bad = stream(firstRejected, false);
        PlSqlParser parser = new PlSqlParser(bad.tokens);
        require(!parse(parser, bad, PredictionMode.LL, false).accepted,
                "reuse setup: expected rejection");
        reuseChecks++;

        Streams good = stream(accepted, false);
        parser.setTokenStream(good.tokens);
        parser.reset();
        Result reused = parse(parser, good, PredictionMode.SLL, true);
        require(reused.accepted, "reuse after error lost protected context errors=" + reused.errors);
        reuseChecks++;

        Streams bad2 = stream(firstRejected, false);
        parser.setTokenStream(bad2.tokens);
        parser.reset();
        require(!parse(parser, bad2, PredictionMode.LL, true).accepted,
                "context leaked after protected parse");
        reuseChecks++;

        System.out.println("CONTEXT STATE OK: accepted=" + acceptedChecks
                + " rejected=" + rejectedChecks + " reuse=" + reuseChecks
                + " fixtures=" + (rejected.size() + 1));
    }
}
