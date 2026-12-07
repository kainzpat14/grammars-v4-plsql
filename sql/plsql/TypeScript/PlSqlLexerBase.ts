import { CommonToken, Lexer, CharStream, Token } from "antlr4";

const defaultTokenChannel = 0;

export default abstract class PlSqlLexerBase extends Lexer {
  private _lastDefaultTokenLine: number = -1;
  private _atSqlPlusCommandBoundary: boolean = true;
  private _pendingSetLine: number = -1;
  private _sqlPlusCommandLine: number = -1;
  nextToken(): Token {
    const token = super.nextToken();
    if (token.channel === defaultTokenChannel) {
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
        } else if (text === ";" || text === "/") {
          boundary = true;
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
        boundary = token.text === ";";
      }
      this._atSqlPlusCommandBoundary = boundary;
      this._lastDefaultTokenLine = line;
    }
    return token;
  }
  reset(): void {
    this._lastDefaultTokenLine = -1;
    this._atSqlPlusCommandBoundary = true;
    this._pendingSetLine = -1;
    this._sqlPlusCommandLine = -1;
    super.reset();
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
