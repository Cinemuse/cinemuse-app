import { accessToken, send, type ServiceAccount } from "./firebase.ts";
import {
  agendaText,
  type Device,
  type Release,
  type Text,
  updateText,
} from "./messages.ts";

export interface Deps {
  supabaseUrl: string;
  serviceKey: string;
  /** The Firebase service account file, as text. */
  serviceAccount: string;
  fetch: typeof fetch;
  now: () => Date;
}

export function defaultDeps(): Deps {
  return {
    supabaseUrl: Deno.env.get("SUPABASE_URL") ?? "",
    serviceKey: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    serviceAccount: Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "",
    fetch: globalThis.fetch,
    now: () => new Date(),
  };
}

/** One notification to send, and the column to put back if it fails. */
interface Job {
  device: Device;
  text: Text;
  undo: Record<string, string | null>;
}

/** Tells the devices what came out today (from 9, with two more tries if a
 * run fails) and that a new app version is out (from 9 to 21), Italian time.
 * Takes no input and each message is marked in the database as it is
 * claimed, so an outside caller can't make it send anything twice: it needs
 * no sign-in (`verify_jwt = false`, like the other functions). */
export async function handle(req: Request, deps: Deps): Promise<Response> {
  if (req.method !== "POST") return json(405, { error: "Only POST" });

  const { day, hour } = italianTime(deps.now());
  if (hour < 9 || hour >= 21) return json(200, { sent: 0, gone: 0, failed: 0 });

  let account: ServiceAccount;
  try {
    account = JSON.parse(deps.serviceAccount);
  } catch {
    // The parser's message could quote the key.
    console.error("FIREBASE_SERVICE_ACCOUNT is missing or not JSON");
    return json(500, { error: "No Firebase account" });
  }

  const jobs: Job[] = [];
  let failed = 0;
  for (
    const claim of [
      ...(hour < 12 ? [() => agendaJobs(deps, day)] : []),
      () => updateJobs(deps),
    ]
  ) {
    try {
      jobs.push(...await claim());
    } catch (e) {
      console.error("Not claimed", e);
      failed++;
    }
  }

  let sent = 0, gone = 0;
  let bearer: Promise<string> | undefined;
  for (const { device, text, undo } of jobs) {
    try {
      bearer ??= accessToken(account, deps.fetch, deps.now());
      const result = await send(
        device,
        text,
        account.project_id,
        await bearer,
        deps.fetch,
      );
      if (result === "sent") {
        sent++;
      } else {
        gone++;
        await changeDevice(deps, device, "DELETE");
      }
    } catch (e) {
      failed++;
      console.error("Not sent", e);
      try {
        await changeDevice(deps, device, "PATCH", undo);
      } catch (e) {
        console.error("Not put back: this message is lost", e);
      }
    }
  }
  return json(failed === 0 ? 200 : 500, { sent, gone, failed });
}

async function agendaJobs(deps: Deps, day: string): Promise<Job[]> {
  const rows = await database(deps, "rpc/claim_agenda_pushes", "POST", {
    p_day: day,
  }) as (Device & { releases: Release[] })[];
  return rows.map(({ releases, ...device }) => ({
    device,
    text: agendaText(releases, device.language),
    undo: { agenda_sent_on: null },
  }));
}

/** Asks GitHub for the latest release only if someone wants to know. */
async function updateJobs(deps: Deps): Promise<Job[]> {
  const wanted = await database(
    deps,
    "push_devices?updates_on=is.true&select=platform&limit=1",
  ) as unknown[];
  if (wanted.length === 0) return [];

  const [repo] = await database(
    deps,
    "server_addresses?key=eq.update_repo&select=address",
  ) as { address: string }[];
  if (!repo) throw new Error("No update_repo address");
  const res = await deps.fetch(`${repo.address}/releases/latest`, {
    headers: {
      Accept: "application/vnd.github+json",
      "User-Agent": "Cinemuse",
    },
  });
  if (!res.ok) {
    await res.body?.cancel();
    throw new Error(`GitHub answered ${res.status}`);
  }
  const tag = (await res.json()).tag_name;
  if (typeof tag !== "string" || tag === "") throw new Error("No release tag");

  const rows = await database(deps, "rpc/claim_update_pushes", "POST", {
    p_version: tag,
  }) as (Device & { previous: string })[];
  return rows.map(({ previous, ...device }) => ({
    device,
    text: updateText(tag, device),
    undo: { update_sent: previous },
  }));
}

async function changeDevice(
  deps: Deps,
  device: Device,
  method: "PATCH" | "DELETE",
  body?: unknown,
): Promise<void> {
  const token = encodeURIComponent(device.token);
  await database(deps, `push_devices?token=eq.${token}`, method, body);
}

/** Calls the database as the service role. */
async function database(
  deps: Deps,
  path: string,
  method = "GET",
  body?: unknown,
): Promise<unknown> {
  const res = await deps.fetch(`${deps.supabaseUrl}/rest/v1/${path}`, {
    method,
    headers: {
      apikey: deps.serviceKey,
      Authorization: `Bearer ${deps.serviceKey}`,
      "Content-Type": "application/json",
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  // Without the path: it can hold a device's address.
  if (!res.ok) throw new Error(`Database answered ${res.status} ${text}`);
  return text === "" ? null : JSON.parse(text);
}

/** The day (`yyyy-MM-dd`) and hour in Italy, summer time included. */
export function italianTime(now: Date): { day: string; hour: number } {
  const text = now.toLocaleString("sv-SE", { timeZone: "Europe/Rome" });
  return { day: text.slice(0, 10), hour: Number(text.slice(11, 13)) };
}

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
