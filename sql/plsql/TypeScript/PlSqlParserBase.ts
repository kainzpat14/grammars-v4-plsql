import { Parser, TokenStream, Token, ParserRuleContext } from "antlr4";
import PlSqlLexer from './PlSqlLexer.js';
import PlSqlParser from './PlSqlParser.js';

/** Generated contexts set ruleIndex even though the runtime base declaration omits it. */
interface GeneratedRuleContext extends ParserRuleContext {
  ruleIndex: number;
}

// BEGIN STANDARD OPERATOR INVENTORY
const STANDARD_OPERATOR_NAMES = new Set([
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
]);
// END STANDARD OPERATOR INVENTORY

// BEGIN STANDARD INTERFACE INVENTORY
const STANDARD_INTERFACE_KEYWORDS = new Set([
  "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
]);
// END STANDARD INTERFACE INVENTORY

export default abstract class PlSqlParserBase extends Parser {

  _isVersion10: boolean;
  _isVersion11: boolean;
  _isVersion12: boolean;
  _lastUnitWasPlsql: boolean;
  _trustedStandardSpecOwner: string | null;
  self: PlSqlParserBase;

  constructor(input: TokenStream) {
    super(input);
    this._isVersion10 = false;
    this._isVersion11 = true;
    this._isVersion12 = true;
    this._lastUnitWasPlsql = false;
    this._trustedStandardSpecOwner = null;
    this.self = this;
  }

  reset(): void {
    this._lastUnitWasPlsql = false;
    this._trustedStandardSpecOwner = null;
    super.reset();
  }

  /**
   * Trusts an unqualified STANDARD package spec for the current token stream.
   * The canonical owner is uppercase, unquoted, with no surrounding whitespace;
   * only the exact, case-sensitive value "SYS" enables the protected forms.
   * Cleared by reset() (and therefore by setTokenStream); set it afterwards.
   */
  setTrustedStandardSpecOwner(canonicalOwner: string | null): void {
    this._trustedStandardSpecOwner = canonicalOwner;
  }

  getTrustedStandardSpecOwner(): string | null {
    return this._trustedStandardSpecOwner;
  }

  clearTrustedStandardSpecOwner(): void {
    this._trustedStandardSpecOwner = null;
  }

  setLastUnitPlsql(): void { this._lastUnitWasPlsql = true; }
  setLastUnitSql(): void   { this._lastUnitWasPlsql = false; }
  isLastUnitSql(): boolean { return !this._lastUnitWasPlsql; }
  isLastUnitPlsql(): boolean { return this._lastUnitWasPlsql; }

  isSolidusSeparator(): boolean {
    const stream = this.getTokenStream();
    const solidus = stream.LT(1);
    if (solidus == null || solidus!.type !== PlSqlLexer.SOLIDUS)
      return false;

    const solidusLine = solidus!.line;

    const prev = stream.LT(-1);
    if (prev != null && prev!.type !== Token.EOF && prev!.line === solidusLine)
      return false;

    const next = stream.LT(2);
    if (next != null && next!.type !== Token.EOF && next!.line === solidusLine)
      return false;

    return true;
  }

  /** True when the current token is the first significant token on its line. */
  isLineStart(): boolean {
    const stream = this.getTokenStream();
    const token = stream.LT(1);
    if (token == null) {
      return false;
    }

    const prev = stream.LT(-1);
    if (prev == null || prev.type === Token.EOF) {
      return true;
    }

    return prev.line < token.line;
  }

  /** Newline-scoped script separation; delegates to the portable line check. */
  isNewlineSeparator(): boolean {
    return this.isLineStart();
  }

  isVersion10(): boolean {
    return this._isVersion10;
  }

  isVersion11(): boolean {
    return this._isVersion11;
  }

  isMleStatementStart(): boolean {
    const token = this.getTokenStream().LT(1);
    if (token == null || token.type === Token.EOF) return true;
    if (token.column !== 0) return false;
    return ["CREATE", "ALTER", "DROP", "SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "WITH", "BEGIN", "DECLARE", "CALL", "COMMENT", "GRANT", "REVOKE", "TRUNCATE", "EXPLAIN", "LOCK"].includes((token.text ?? "").toUpperCase());
  }

  isNotMleStatementStart(): boolean {
    return !this.isMleStatementStart();
  }

  isVersion12(): boolean {
    return this._isVersion12;
  }

  setVersion10(value: boolean): void {
    this._isVersion10 = value;
  }

  setVersion11(value: boolean): void {
    this._isVersion11 = value;
  }

  setVersion12(value: boolean): void {
    this._isVersion12 = value;
  }

  IsNotNumericFunction(): boolean {
    const lt1 = this.getTokenStream().LT(1);
    const lt2 = this.getTokenStream().LT(2);
    if ((lt1!.type === PlSqlLexer.SUM ||
      lt1!.type === PlSqlLexer.COUNT ||
      lt1!.type === PlSqlLexer.AVG ||
      lt1!.type === PlSqlLexer.MIN ||
      lt1!.type === PlSqlLexer.MAX ||
      lt1!.type === PlSqlLexer.ROUND ||
      lt1!.type === PlSqlLexer.LEAST ||
      lt1!.type === PlSqlLexer.GREATEST) && lt2!.type === PlSqlLexer.LEFT_PAREN)
      return false;
    return true;
  }

  isNotStartOfJoin(): boolean {
    const lt1 = this.getTokenStream().LT(1);
    if (lt1!.type == PlSqlLexer.JOIN ||
        lt1!.type == PlSqlLexer.INNER ||
        lt1!.type == PlSqlLexer.CROSS ||
        lt1!.type == PlSqlLexer.NATURAL ||
        lt1!.type == PlSqlLexer.PARTITION ||
        lt1!.type == PlSqlLexer.FULL ||
        lt1!.type == PlSqlLexer.LEFT ||
        lt1!.type == PlSqlLexer.RIGHT ||
        lt1!.type == PlSqlLexer.OUTER)
      return false;
    return true
  }

  isNotBulkCollect(): boolean {
    const lt1 = this.getTokenStream().LT(1);
    const lt2 = this.getTokenStream().LT(2);
    return lt1!.type !== PlSqlLexer.BULK || lt2!.type !== PlSqlLexer.COLLECT;
  }

  /** Stateless check for a quoted EXCEPTION_INIT code in a SYS.STANDARD spec. */
  isProtectedStandardExceptionInit(): boolean {
    return this.isProtectedStandardSpecPragma();
  }

  isProtectedStandardSpecPragma(): boolean {
    return this.isProtectedStandardSpec(PlSqlParser.RULE_pragma_declaration);
  }

  isProtectedStandardSpecRoutine(): boolean {
    return this.isProtectedStandardSpec(PlSqlParser.RULE_function_spec) ||
      this.isProtectedStandardSpec(PlSqlParser.RULE_procedure_spec);
  }

  isProtectedStandardOperatorName(): boolean {
    if (!this.isProtectedStandardSpecRoutine() && !this.isProtectedStandardSpecPragma())
      return false;
    const token = this.getTokenStream().LT(1);
    return token != null && this.isStandardOperatorName(token.text);
  }

  isProtectedStandardInterfaceName(): boolean {
    if (!this.isProtectedStandardSpecPragma())
      return false;
    const token = this.getTokenStream().LT(1);
    if (token == null)
      return false;
    const text = token.text;
    return this.isStandardOperatorName(text) || this.isStandardInterfaceKeyword(text);
  }

  isProtectedStandardCollectionParameter(): boolean {
    const ctx = this._ctx as GeneratedRuleContext | null;
    if (ctx == null || ctx.ruleIndex !== PlSqlParser.RULE_parameter_name)
      return false;
    let parent = ctx.parentCtx as GeneratedRuleContext | undefined;
    let formal = false;
    while (parent != null) {
      const rule = parent.ruleIndex;
      if (rule === PlSqlParser.RULE_parameter) {
        formal = true;
        parent = parent.parentCtx as GeneratedRuleContext | undefined;
        continue;
      }
      if (rule === PlSqlParser.RULE_conditional_parameter_spec ||
          rule === PlSqlParser.RULE_conditional_parameter_parameter_list_tail ||
          rule === PlSqlParser.RULE_conditional_parameter_function_spec_tail ||
          rule === PlSqlParser.RULE_conditional_parameter_procedure_spec_tail ||
          rule === PlSqlParser.RULE_conditional_parameter_function_spec_tail_directive ||
          rule === PlSqlParser.RULE_conditional_parameter_procedure_spec_tail_directive) {
        if (rule === PlSqlParser.RULE_conditional_parameter_spec)
          formal = true;
        parent = parent.parentCtx as GeneratedRuleContext | undefined;
        continue;
      }
      if (rule === PlSqlParser.RULE_function_spec ||
          rule === PlSqlParser.RULE_procedure_spec)
        return formal && this.isInsideProtectedStandardSpec(parent);
      return false;
    }
    return false;
  }

  private isProtectedStandardSpec(expectedRule: number): boolean {
    const ctx = this._ctx as GeneratedRuleContext | null;
    if (ctx == null || ctx.ruleIndex !== expectedRule)
      return false;
    return this.isInsideProtectedStandardSpec(ctx);
  }

  private isInsideProtectedStandardSpec(ctx: GeneratedRuleContext): boolean {
    let child: GeneratedRuleContext = ctx;
    let parent = ctx.parentCtx as GeneratedRuleContext | undefined;
    while (parent != null) {
      const rule = parent.ruleIndex;
      if (rule === PlSqlParser.RULE_package_obj_spec ||
          rule === PlSqlParser.RULE_package_spec_selection_directive_body ||
          rule === PlSqlParser.RULE_package_spec_selection_directive) {
        child = parent;
        parent = parent.parentCtx as GeneratedRuleContext | undefined;
        continue;
      }
      if (rule === PlSqlParser.RULE_create_package)
        return child.ruleIndex === PlSqlParser.RULE_package_obj_spec &&
          this.isSysStandardCreatePackage(parent);
      return false;
    }
    return false;
  }

  private isSysStandardCreatePackage(createPackage: GeneratedRuleContext): boolean {
    const start = createPackage.start;
    if (start == null)
      return false;
    const limit = this.getTokenStream().index;
    let packageIndex = -1;
    for (let i = this.nextDefaultTokenIndex(start.tokenIndex, limit); i >= 0; i = this.nextDefaultTokenIndex(i + 1, limit)) {
      if (this.getTokenStream().get(i).type === PlSqlParser.PACKAGE) {
        packageIndex = i;
        break;
      }
    }
    if (packageIndex < 0)
      return false;
    let nameIndex = this.nextDefaultTokenIndex(packageIndex + 1, limit);
    if (nameIndex < 0)
      return false;
    if (this.getTokenStream().get(nameIndex).type === PlSqlParser.IF) {
      nameIndex = this.nextDefaultTokenIndex(nameIndex + 1, limit);
      if (nameIndex >= 0 && this.getTokenStream().get(nameIndex).type === PlSqlParser.NOT)
        nameIndex = this.nextDefaultTokenIndex(nameIndex + 1, limit);
      if (nameIndex >= 0 && this.getTokenStream().get(nameIndex).type === PlSqlParser.EXISTS)
        nameIndex = this.nextDefaultTokenIndex(nameIndex + 1, limit);
    }
    if (nameIndex < 0)
      return false;
    const nextIndex = this.nextDefaultTokenIndex(nameIndex + 1, limit);
    if (nextIndex < 0)
      return false;
    const name = this.getTokenStream().get(nameIndex);
    if (this.getTokenStream().get(nextIndex).type === PlSqlParser.PERIOD) {
      const packageNameIndex = this.nextDefaultTokenIndex(nextIndex + 1, limit);
      if (packageNameIndex < 0)
        return false;
      return this.isOracleName(name.text, "SYS") &&
        this.isOracleName(this.getTokenStream().get(packageNameIndex).text, "STANDARD");
    }
    return this._trustedStandardSpecOwner === "SYS" &&
      this.isOracleName(name.text, "STANDARD");
  }

  private isStandardOperatorName(text: string | null | undefined): boolean {
    if (text == null || text.length < 3)
      return false;
    if (text.charAt(0) !== "'" || text.charAt(text.length - 1) !== "'")
      return false;
    const inner = text.substring(1, text.length - 1);
    return STANDARD_OPERATOR_NAMES.has(inner);
  }

  private isStandardInterfaceKeyword(text: string | null | undefined): boolean {
    if (text == null || text.length < 3)
      return false;
    if (text.charAt(0) !== "'" || text.charAt(text.length - 1) !== "'")
      return false;
    const inner = text.substring(1, text.length - 1);
    return STANDARD_INTERFACE_KEYWORDS.has(inner);
  }

  /** Index of the next default-channel token before {@code limit}, or -1. */
  private nextDefaultTokenIndex(from: number, limit: number): number {
    for (let i = from; i < limit; i++) {
      const token = this.getTokenStream().get(i);
      if (token.type === Token.EOF)
        return -1;
      if (token.channel === Token.DEFAULT_CHANNEL)
        return i;
    }
    return -1;
  }

  /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
  private isOracleName(text: string | null | undefined, expected: string): boolean {
    if (text == null || text.length === 0)
      return false;
    if (text.length >= 2 && text.charAt(0) === '"' && text.charAt(text.length - 1) === '"')
      return text.substring(1, text.length - 1) === expected;
    return text.toUpperCase() === expected;
  }

  /** Accepts only a quoted ASCII negative integer literal, e.g. '-6511'. */
  isQuotedNegativeInteger(): boolean {
    const token = this.getTokenStream().LT(1);
    const text = token == null ? null : token.text;
    if (text == null || text.length < 4)
      return false;
    if (text.charAt(0) !== "'" || text.charAt(text.length - 1) !== "'")
      return false;
    if (text.charAt(1) !== "-")
      return false;
    const firstDigit = 2;
    const end = text.length - 1;
    for (let i = firstDigit; i < end; i++) {
      const c = text.charCodeAt(i);
      if (c < 48 || c > 57)
        return false;
    }
    return end > firstDigit;
  }

}
