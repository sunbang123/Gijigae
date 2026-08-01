import { createHash, timingSafeEqual } from "node:crypto";

export class BearerAuthenticator {
  private readonly tokenHashes: readonly Buffer[];

  constructor(tokens: readonly string[]) {
    this.tokenHashes = tokens.map(hashToken);
  }

  authenticate(header: string | undefined): string | undefined {
    if (!header?.startsWith("Bearer ")) {
      return undefined;
    }
    const candidate = hashToken(header.slice("Bearer ".length).trim());
    const matched = this.tokenHashes.some(
      (expected) =>
        expected.length === candidate.length && timingSafeEqual(expected, candidate),
    );
    return matched ? candidate.toString("hex").slice(0, 12) : undefined;
  }
}

function hashToken(token: string): Buffer {
  return createHash("sha256").update(token).digest();
}
