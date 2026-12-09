import { generateDaily } from "../_shared/daily_generator.ts";
import {
  ChallengeError,
  digest,
  replay,
  validateActions,
} from "../_shared/replay.ts";
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
Deno.serve(async (req: Request) => {
  const base = Deno.env.get("SUPABASE_URL")!,
    key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  async function rpc(name: string, params: unknown) {
    const r = await fetch(base + "/rest/v1/rpc/" + name, {
      method: "POST",
      headers: {
        apikey: key,
        authorization: "Bearer " + key,
        "content-type": "application/json",
      },
      body: JSON.stringify(params),
      signal: AbortSignal.timeout(10000),
    });
    const data = await r.json();
    if (!r.ok) {
      throw new ChallengeError(r.status, data.message ?? "SERVER_ERROR");
    }
    return data;
  }
  try {
    if (req.method !== "POST") {
      throw new ChallengeError(405, "METHOD_NOT_ALLOWED");
    }
    const reader = req.body?.getReader();
    if (!reader) throw new ChallengeError(400, "INVALID_ARGUMENT");
    const chunks: Uint8Array[] = [];
    let size = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > 262144) {
        await reader.cancel();
        throw new ChallengeError(413, "PAYLOAD_TOO_LARGE");
      }
      chunks.push(value);
    }
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const c of chunks) {
      bytes.set(c, offset);
      offset += c.length;
    }
    let body;
    try {
      body = JSON.parse(new TextDecoder().decode(bytes));
    } catch {
      throw new ChallengeError(400, "INVALID_ARGUMENT");
    }
    if (!body || typeof body !== "object") {
      throw new ChallengeError(400, "INVALID_ARGUMENT");
    }
    let context = await rpc("daily_context", { p_day: body.day ?? null });
    if (body.operation === "get") {
      if (!context.map) {
        if (context.day !== context.server_day) {
          throw new ChallengeError(404, "DAILY_NOT_FOUND");
        }
        for (let nonce = 0; nonce < 20; nonce++) {
          const board = generateDaily(context.day, nonce);
          const bytes = await crypto.subtle.digest(
            "SHA-256",
            new TextEncoder().encode(board.map.join("\n")),
          );
          const hash = [...new Uint8Array(bytes)].map((b) =>
            b.toString(16).padStart(2, "0")
          ).join("");
          try {
            context = await rpc("publish_daily", {
              p_day: context.day,
              p_map: board.map,
              p_fingerprint: hash,
            });
            break;
          } catch (e) {
            if (nonce === 19) throw e;
          }
        }
      }
      return Response.json({
        ...context,
        server_now: new Date().toISOString(),
        leaderboard: await rpc("get_daily_leaderboard", { p_day: context.day }),
      });
    }
    if (
      body.operation !== "submit" || !context.map ||
      !uuid.test(body.submission_id)
    ) throw new ChallengeError(400, "INVALID_ARGUMENT");
    const authorization = req.headers.get("authorization");
    if (!authorization?.startsWith("Bearer ")) {
      throw new ChallengeError(401, "AUTH_REQUIRED");
    }
    const auth = await fetch(base + "/auth/v1/user", {
      headers: { authorization, apikey: Deno.env.get("SUPABASE_ANON_KEY")! },
      signal: AbortSignal.timeout(10000),
    });
    if (!auth.ok) throw new ChallengeError(401, "AUTH_REQUIRED");
    const user = await auth.json();
    if (!uuid.test(user.id) || user.role !== "authenticated") {
      throw new ChallengeError(401, "AUTH_REQUIRED");
    }
    if (
      !Number.isInteger(body.elapsed_ms) || body.elapsed_ms < 0 ||
      body.elapsed_ms > 86400000
    ) throw new ChallengeError(400, "INVALID_ARGUMENT");
    const actions = validateActions(body.actions),
      steps = replay(context.map, actions),
      hash = await digest(context.day, actions);
    return Response.json(
      await rpc("accept_daily", {
        p_actor: user.id,
        p_submission_id: body.submission_id,
        p_day: context.day,
        p_digest: hash,
        p_steps: steps,
        p_elapsed_ms: body.elapsed_ms,
      }),
    );
  } catch (e) {
    return Response.json({
      message: e instanceof ChallengeError ? e.code : "SERVER_ERROR",
    }, { status: e instanceof ChallengeError ? e.status : 503 });
  }
});
