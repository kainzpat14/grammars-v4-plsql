import { CommonToken, Lexer, CharStream, Token } from "antlr4";

const defaultTokenChannel = 0;

export default abstract class PlSqlLexerBase extends Lexer {
  private _lastDefaultTokenLine: number = -1;
  private _atSqlPlusCommandBoundary: boolean = true;
  private _pendingSetLine: number = -1;
  private _sqlPlusCommandLine: number = -1;
  private _plsqlBuffer: boolean = false;
  private _createHeader: number = 0;
  private _withHeader: number = 0;
  private _compoundTrigger: number = 0;
  private _labelState: number = 0;
  private _keepCommandBoundary: boolean = false;
  nextToken(): Token {
    const token = super.nextToken();
    if (token.channel === defaultTokenChannel) {
      this.UpdatePlsqlBuffer(token);
      const line = token.line;
      let boundary = false;
      if (line !== this._lastDefaultTokenLine) {
        const text = token.text || "";
        this._pendingSetLine = -1;
        this._sqlPlusCommandLine = -1;
        const upper = text.toUpperCase();
        if (this._atSqlPlusCommandBoundary && upper === "SET") {
          this._pendingSetLine = line;
          boundary = true;
        } else if ((this._atSqlPlusCommandBoundary &&
                   ["SHOW", "WHENEVER", "TIMING", "START", "@", "CLEAR", "EXEC", "EXECUTE", "EXIT"].includes(upper)) || text.endsWith("\n")) {
          this._sqlPlusCommandLine = line;
          boundary = true;
        } else if (text === ";") {
          boundary = !this._plsqlBuffer;
        } else if (text === "/") {
          boundary = this.IsStandaloneSlash(token);
        }
      } else if (this._pendingSetLine === line) {
        const text = token.text || "";
        this._pendingSetLine = -1;
        const upper = text.toUpperCase();
        if (upper === "TRANSACTION" || upper === "CONSTRAINT" ||
            upper === "CONSTRAINTS" || upper === "ROLE") {
          boundary = false;
        } else {
          this._sqlPlusCommandLine = line;
          boundary = true;
        }
      } else if (this._sqlPlusCommandLine === line) {
        boundary = true;
      } else if (token.start === token.stop) {
        boundary = token.text === ";" && !this._plsqlBuffer;
      }
      this._atSqlPlusCommandBoundary = boundary || this._keepCommandBoundary;
      this._lastDefaultTokenLine = line;
    }
    return token;
  }
  reset(): void {
    this._lastDefaultTokenLine = -1;
    this._atSqlPlusCommandBoundary = true;
    this._pendingSetLine = -1;
    this._sqlPlusCommandLine = -1;
    this._plsqlBuffer = false;
    this._createHeader = 0;
    this._withHeader = 0;
    this._compoundTrigger = 0;
    this._labelState = 0;
    this._keepCommandBoundary = false;
    super.reset();
  }
  private static IsKeyword(text: string | null | undefined, keyword: string): boolean {
    return text != null && text.length === keyword.length &&
      text.toLowerCase() === keyword;
  }
  private static IsUnitKeyword(text: string): boolean {
    return PlSqlLexerBase.IsKeyword(text, "procedure") ||
      PlSqlLexerBase.IsKeyword(text, "function") ||
      PlSqlLexerBase.IsKeyword(text, "package") ||
      PlSqlLexerBase.IsKeyword(text, "trigger");
  }
  /**
   * Keep a confirmed SQL*Plus PL/SQL unit buffered until a standalone slash, so
   * internal semicolons do not start a SQL*Plus command. Outside the buffer,
   * only a CREATE unit-header prefix can arm a candidate; keyword matching is
   * bounded by the keyword length.
   */
  private UpdatePlsqlBuffer(token: Token): void {
    this._keepCommandBoundary = false;
    if (this.IsStandaloneSlash(token)) {
      this._plsqlBuffer = false;
      this._createHeader = 0;
      this._withHeader = 0;
      this._compoundTrigger = 0;
      this._labelState = 0;
      return;
    }
    if (token.type === Token.EOF) {
      this._plsqlBuffer = false;
      this._withHeader = 0;
      this._compoundTrigger = 0;
      return;
    }
    if (this._plsqlBuffer) {
      return;
    }

    const text = token.text || "";
    const statementStart = this._atSqlPlusCommandBoundary;

    if (this._labelState !== 0) {
      if (this._labelState === 1 && text === "<") {
        this._labelState = 2;
        this._keepCommandBoundary = true;
        return;
      }
      if (this._labelState === 2 && text !== "<" && text !== ">") {
        this._labelState = 3;
        this._keepCommandBoundary = true;
        return;
      }
      if (this._labelState === 3 && text === ">") {
        this._labelState = 4;
        this._keepCommandBoundary = true;
        return;
      }
      if (this._labelState === 4 && text === ">") {
        this._labelState = 0;
        this._keepCommandBoundary = true;
        return;
      }
      this._labelState = 0;
    }

    if (statementStart && text === "<") {
      this._labelState = 1;
      this._keepCommandBoundary = true;
      return;
    }
    if (this._withHeader === 1) {
      if (PlSqlLexerBase.IsKeyword(text, "function") ||
          PlSqlLexerBase.IsKeyword(text, "procedure")) {
        this._withHeader = 2;
        return;
      }
      // An ordinary WITH CTE is SQL, not a PL/SQL routine header.
      this._withHeader = 0;
    } else if (this._withHeader === 2) {
      if (PlSqlLexerBase.IsKeyword(text, "as") || text === "(") {
        // WITH function AS (...) is a CTE named function, not a routine.
        this._withHeader = 0;
      } else {
        this._withHeader = 3;
        return;
      }
    } else if (this._withHeader === 3) {
      if (PlSqlLexerBase.IsKeyword(text, "is") ||
          PlSqlLexerBase.IsKeyword(text, "as") ||
          PlSqlLexerBase.IsKeyword(text, "begin") ||
          PlSqlLexerBase.IsKeyword(text, "declare")) {
        this._plsqlBuffer = true;
        this._withHeader = 0;
      } else if (text === ";") {
        this._withHeader = 0;
      }
      return;
    }
    if (statementStart && PlSqlLexerBase.IsKeyword(text, "with")) {
      this._withHeader = 1;
      this._createHeader = 0;
      return;
    }
    if (statementStart && (PlSqlLexerBase.IsKeyword(text, "begin") ||
        PlSqlLexerBase.IsKeyword(text, "declare"))) {
      this._plsqlBuffer = true;
      this._createHeader = 0;
      return;
    }
    if (statementStart && PlSqlLexerBase.IsKeyword(text, "create")) {
      this._createHeader = 1;
      return;
    }

    switch (this._createHeader) {
      case 1:
        if (PlSqlLexerBase.IsKeyword(text, "or")) {
          this._createHeader = 2;
        } else if (PlSqlLexerBase.IsKeyword(text, "editionable") ||
                   PlSqlLexerBase.IsKeyword(text, "noneditionable")) {
          this._createHeader = 3;
        } else if (PlSqlLexerBase.IsUnitKeyword(text)) {
          this._createHeader = PlSqlLexerBase.IsKeyword(text, "trigger") ? 6 : 4;
        } else if (PlSqlLexerBase.IsKeyword(text, "type")) {
          this._createHeader = 5;
        } else {
          this._createHeader = 0;
        }
        break;
      case 2:
        this._createHeader = PlSqlLexerBase.IsKeyword(text, "replace") ? 3 : 0;
        break;
      case 3:
        if (PlSqlLexerBase.IsKeyword(text, "editionable") ||
            PlSqlLexerBase.IsKeyword(text, "noneditionable")) {
          this._createHeader = 3;
        } else if (PlSqlLexerBase.IsUnitKeyword(text)) {
          this._createHeader = PlSqlLexerBase.IsKeyword(text, "trigger") ? 6 : 4;
        } else if (PlSqlLexerBase.IsKeyword(text, "type")) {
          this._createHeader = 5;
        } else {
          this._createHeader = 0;
        }
        break;
      case 5:
        this._createHeader = PlSqlLexerBase.IsKeyword(text, "body") ? 4 : 0;
        break;
      case 4:
        if (PlSqlLexerBase.IsKeyword(text, "is") ||
            PlSqlLexerBase.IsKeyword(text, "as") ||
            PlSqlLexerBase.IsKeyword(text, "begin") ||
            PlSqlLexerBase.IsKeyword(text, "declare")) {
          this._plsqlBuffer = true;
          this._createHeader = 0;
        } else if (text === ";") {
          this._createHeader = 0;
        }
        break;
      case 6:
        if (PlSqlLexerBase.IsKeyword(text, "compound")) {
          this._compoundTrigger = 1;
        } else if (this._compoundTrigger === 1 &&
                   PlSqlLexerBase.IsKeyword(text, "trigger")) {
          // A compound trigger starts its declaration section right after
          // COMPOUND TRIGGER, without an IS/AS keyword.
          this._plsqlBuffer = true;
          this._createHeader = 0;
          this._compoundTrigger = 0;
        } else {
          this._compoundTrigger = 0;
          if (PlSqlLexerBase.IsKeyword(text, "is") ||
              PlSqlLexerBase.IsKeyword(text, "as") ||
              PlSqlLexerBase.IsKeyword(text, "begin") ||
              PlSqlLexerBase.IsKeyword(text, "declare")) {
            this._plsqlBuffer = true;
            this._createHeader = 0;
          } else if (text === ";") {
            this._createHeader = 0;
          }
        }
        break;
      default:
        break;
    }
  }
  private IsStandaloneSlash(token: Token): boolean {
    if (token.text !== "/") return false;
    let offset = -2;
    while (true) {
      const la = this._input.LA(offset);
      if (la === -1 || la === 10 || la === 13) break;
      if (la !== 32 && la !== 9) return false;
      offset--;
    }
    offset = 1;
    while (true) {
      const la = this._input.LA(offset);
      if (la === -1 || la === 10 || la === 13) return true;
      if (la !== 32 && la !== 9) return false;
      offset++;
    }
  }
  IsSqlPlusCommandStart(): boolean {
    return this._atSqlPlusCommandBoundary;
  }
  IsNewlineAtPos(pos: number): boolean {
    const la = this._input.LA(pos);
    return la == -1 || String.fromCharCode(la) == '\n';
  }

  IsQQuoteDelimiter(): boolean {
    const openingOffset = this._tokenStartCharIndex + 2 - this._input.index;
    let opening = this._input.LA(openingOffset);
    let closing = this._input.LA(-2);
    if (opening >= 0xD800 && opening <= 0xDBFF) {
      opening = (opening - 0xD800) * 0x400 + this._input.LA(openingOffset + 1) - 0xDC00 + 0x10000;
    }
    if (closing >= 0xDC00 && closing <= 0xDFFF) {
      closing = (this._input.LA(-3) - 0xD800) * 0x400 + closing - 0xDC00 + 0x10000;
    }
    switch (opening) {
      case 91: return closing == 93;
      case 123: return closing == 125;
      case 60: return closing == 62;
      case 40: return closing == 41;
      default: return closing == opening;
    }
  }

}
