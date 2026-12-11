import antlr4 from 'antlr4';
import JavaScriptLexer from './PlSqlParser.js';
import PlSqlParser from './PlSqlParser.js';
import PlSqlLexer from './PlSqlLexer.js';

export default class PlSqlParserBase extends antlr4.Parser {
  _isVersion10;
  _isVersion11;
  _isVersion12;
  _lastUnitWasPlsql;

  constructor(input) {
    super(input);
    this._isVersion10 = true;
    this._isVersion11 = true;
    this._isVersion12 = true;
    this._lastUnitWasPlsql = false;
  }

  reset() {
    this._lastUnitWasPlsql = false;
    super.reset();
  }

  setLastUnitPlsql() { this._lastUnitWasPlsql = true; }
  setLastUnitSql()   { this._lastUnitWasPlsql = false; }
  isLastUnitSql()    { return !this._lastUnitWasPlsql; }
  isLastUnitPlsql()  { return this._lastUnitWasPlsql; }

  isSolidusSeparator() {
    const stream = this.getTokenStream();
    const solidus = stream.LT(1);
    if (solidus == null || solidus.type !== PlSqlLexer.SOLIDUS)
      return false;

    const solidusLine = solidus.line;

    const prev = stream.LT(-1);
    if (prev != null && prev.type !== antlr4.Token.EOF && prev.line === solidusLine)
      return false;

    const next = stream.LT(2);
    if (next != null && next.type !== antlr4.Token.EOF && next.line === solidusLine)
      return false;

    return true;
  }

  /** True when the current token is the first significant token on its line. */
  isLineStart() {
    const stream = this.getTokenStream();
    const token = stream.LT(1);
    if (token == null)
      return false;

    const prev = stream.LT(-1);
    if (prev == null || prev.type === antlr4.Token.EOF)
      return true;

    return prev.line < token.line;
  }

  /** Newline-scoped script separation; delegates to the portable line check. */
  isNewlineSeparator() {
    return this.isLineStart();
  }

  isVersion10() {
    return this._isVersion10;
  }

  isVersion11() {
    return this._isVersion11;
  }

  isMleStatementStart() {
    const token = this._input.LT(1);
    if (token == null || token.type === -1) return true;
    if (token.column !== 0) return false;
    return ["CREATE", "ALTER", "DROP", "SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "WITH", "BEGIN", "DECLARE", "CALL", "COMMENT", "GRANT", "REVOKE", "TRUNCATE", "EXPLAIN", "LOCK"].includes((token.text || "").toUpperCase());
  }

  isNotMleStatementStart() {
    return !this.isMleStatementStart();
  }

  isVersion12() {
    return this._isVersion12;
  }

  setVersion10(value) {
    this._isVersion10 = value;
  }

  setVersion11(value) {
    this._isVersion11 = value;
  }

  setVersion12(value) {
    this._isVersion12 = value;
  }

  IsNotNumericFunction() {
    const lt1 = this.getTokenStream().LT(1);
    const lt2 = this.getTokenStream().LT(2);
    if ((lt1.type === PlSqlLexer.SUM ||
      lt1.type === PlSqlLexer.COUNT ||
      lt1.type === PlSqlLexer.AVG ||
      lt1.type === PlSqlLexer.MIN ||
      lt1.type === PlSqlLexer.MAX ||
      lt1.type === PlSqlLexer.ROUND ||
      lt1.type === PlSqlLexer.LEAST ||
      lt1.type === PlSqlLexer.GREATEST) && lt2.type === PlSqlLexer.LEFT_PAREN)
      return false;
    return true;
  }

  isNotStartOfJoin() {
    const lt1 = this.getTokenStream().LT(1);
    if (lt1.type == PlSqlLexer.JOIN ||
        lt1.type == PlSqlLexer.INNER ||
        lt1.type == PlSqlLexer.CROSS ||
        lt1.type == PlSqlLexer.NATURAL ||
        lt1.type == PlSqlLexer.PARTITION ||
        lt1.type == PlSqlLexer.FULL ||
        lt1.type == PlSqlLexer.LEFT ||
        lt1.type == PlSqlLexer.RIGHT ||
        lt1.type == PlSqlLexer.OUTER)
        return false;
    return true;
  }

  isNotBulkCollect() {
    const lt1 = this.getTokenStream().LT(1);
    const lt2 = this.getTokenStream().LT(2);
    return lt1.type !== PlSqlLexer.BULK || lt2.type !== PlSqlLexer.COLLECT;
  }

  /** Stateless check for a quoted EXCEPTION_INIT code in a SYS.STANDARD spec. */
  isProtectedStandardExceptionInit() {
    const ctx = this._ctx;
    if (ctx == null || ctx.ruleIndex !== PlSqlParser.RULE_pragma_declaration)
      return false;
    let child = ctx;
    let parent = ctx.parentCtx;
    while (parent != null) {
      const rule = parent.ruleIndex;
      if (rule === PlSqlParser.RULE_package_obj_spec ||
          rule === PlSqlParser.RULE_package_spec_selection_directive_body ||
          rule === PlSqlParser.RULE_package_spec_selection_directive) {
        child = parent;
        parent = parent.parentCtx;
        continue;
      }
      if (rule === PlSqlParser.RULE_create_package)
        return child.ruleIndex === PlSqlParser.RULE_package_obj_spec &&
          this.isSysStandardCreatePackage(parent);
      return false;
    }
    return false;
  }

  isSysStandardCreatePackage(createPackage) {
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
    const dotIndex = this.nextDefaultTokenIndex(nameIndex + 1, limit);
    if (dotIndex < 0 || this.getTokenStream().get(dotIndex).type !== PlSqlParser.PERIOD)
      return false;
    const packageNameIndex = this.nextDefaultTokenIndex(dotIndex + 1, limit);
    if (packageNameIndex < 0)
      return false;
    return this.isOracleName(this.getTokenStream().get(nameIndex).text, "SYS") &&
      this.isOracleName(this.getTokenStream().get(packageNameIndex).text, "STANDARD");
  }

  /** Index of the next default-channel token before `limit`, or -1. */
  nextDefaultTokenIndex(from, limit) {
    for (let i = from; i < limit; i++) {
      const token = this.getTokenStream().get(i);
      if (token.type === antlr4.Token.EOF)
        return -1;
      if (token.channel === antlr4.Token.DEFAULT_CHANNEL)
        return i;
    }
    return -1;
  }

  /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
  isOracleName(text, expected) {
    if (text == null || text.length === 0)
      return false;
    if (text.length >= 2 && text.charAt(0) === '"' && text.charAt(text.length - 1) === '"')
      return text.substring(1, text.length - 1) === expected;
    return text.toUpperCase() === expected;
  }

  /** Accepts only a quoted ASCII negative integer literal, e.g. '-6511'. */
  isQuotedNegativeInteger() {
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
