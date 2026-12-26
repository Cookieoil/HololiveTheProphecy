// Shared HTTP contract for the telemetry-ingest edge gateway and Edge Function.
//
// Both layers enforce the same body cap, header token shapes, content-type and
// content-encoding guards, JSON response envelope and address hashing. Keeping one copy
// here is what stops the two from drifting apart; the behaviour is pinned by
// Server/gateway/parity.test.ts.

/** Matches the largest request body either layer will read, in bytes. */
export const MAX_BODY_BYTES = 1_048_576;

/** Allowed shape of a header that reaches a log line (cap + character class stop log injection). */
export const SAFE_REQUEST_ID = /^[A-Za-z0-9._-]{1,64}$/;
export const SAFE_CLIENT_VERSION = /^[A-Za-z0-9._+-]{1,32}$/;

/** The outcome of draining a byte stream under MAX_BODY_BYTES. */
export type StreamResult =
  | { ok: true; bytes: Uint8Array }
  | { ok: false; reason: "too_large" | "unreadable" };

/** The one JSON response shape; every answer is uncacheable and cannot be sniffed. */
export const json = (body: unknown, status = 200, headers: Record<string, string> = {}): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
      ...headers,
    },
  });

/** Whether a request declares a JSON body (charset parameter allowed, case-insensitive). */
export const isJsonContentType = (raw: string | null): boolean => {
  if (raw === null) return false;
  return (raw.split(";", 1)[0] ?? "").trim().toLowerCase() === "application/json";
};

/** Whether a Content-Encoding is one the ingest understands (plain, identity or gzip). */
export const isSupportedContentEncoding = (raw: string | null): boolean => {
  const encoding = (raw ?? "").trim().toLowerCase();
  return encoding === "" || encoding === "identity" || encoding === "gzip";
};

/** A header value when it matches the safe token shape, else "". */
export const sanitizedRequestId = (raw: string | null): string => {
  if (!raw) return "";
  const trimmed = raw.trim();
  return SAFE_REQUEST_ID.test(trimmed) ? trimmed : "";
};

/** The build that sent the batch: sanitised X-Client-Version, else the User-Agent token. */
export const clientVersionFromHeaders = (headers: Headers): string => {
  const declared = headers.get("x-client-version");
  if (declared) {
    const trimmed = declared.trim();
    if (SAFE_CLIENT_VERSION.test(trimmed)) return trimmed;
  }
  const agent = headers.get("user-agent") ?? "";
  const match = /(?:HololiveTheProphecy|GodotEngine)\/([A-Za-z0-9._+-]{1,32})/i.exec(agent);
  return match === null ? "" : match[1];
};

/**
 * Drains a byte stream while counting bytes, so a chunked body with no Content-Length
 * cannot be buffered past MAX_BODY_BYTES. The same reader caps a decompressed stream, so a
 * gzip bomb stops at the bound it would have had without gzip.
 */
export const readStreamCapped = async (stream: ReadableStream<Uint8Array>): Promise<StreamResult> => {
  const reader = stream.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!value) continue;
      total += value.byteLength;
      if (total > MAX_BODY_BYTES) {
        await reader.cancel();
        return { ok: false, reason: "too_large" };
      }
      chunks.push(value);
    }
  } catch {
    return { ok: false, reason: "unreadable" };
  }

  const merged = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return { ok: true, bytes: merged };
};

/** SHA-256 hex digest of a string, used for the salted client-address bucket keys. */
export const sha256Hex = async (text: string): Promise<string> => {
  const digest = await globalThis.crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(text),
  );
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
};
