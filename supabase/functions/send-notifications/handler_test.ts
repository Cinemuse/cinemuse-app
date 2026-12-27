// Run: deno test supabase/functions/send-notifications
import assert from "node:assert/strict";
import { type Deps, handle, italianTime } from "./handler.ts";
import { agendaText, type Release, updateText } from "./messages.ts";

const project = "https://project.test";
const repo = "https://api.github.com/repos/some/app";

const keys = await crypto.subtle.generateKey(
  {
    name: "RSASSA-PKCS1-v1_5",
    modulusLength: 2048,
    publicExponent: new Uint8Array([1, 0, 1]),
    hash: "SHA-256",
  },
  true,
  ["sign", "verify"],
);
const pkcs8 = new Uint8Array(
  await crypto.subtle.exportKey("pkcs8", keys.privateKey),
);
const serviceAccount = JSON.stringify({
  project_id: "some-project",
  client_email: "sender@some-project.test",
  private_key: `-----BEGIN PRIVATE KEY-----\n${
    btoa(String.fromCharCode(...pkcs8)).replace(/(.{64})/g, "$1\n")
  }\n-----END PRIVATE KEY-----\n`,
});

const bear: Release = {
  tmdb_id: 136315,
  media_type: "tv",
  title: "The Bear",
  season: 3,
  episode: 4,
  episodes: 1,
};
const film: Release = {
  tmdb_id: 603,
  media_type: "movie",
  title: "The Matrix",
  season: null,
  episode: null,
  episodes: 1,
};
const phone = { token: "phone:1", platform: "android", language: "it" };
const web = { token: "web:1", platform: "web", language: "en" };

interface Call {
  method: string;
  url: string;
  body: string;
}

/** 24 December 2026, 9:05 in Italy, unless `now` says otherwise. */
function fake({
  now = "2026-12-24T08:05:00Z",
  agenda = [] as unknown[],
  updates = null as unknown[] | null,
  fcm = () => new Response("{}"),
  githubStatus = 200,
  account = serviceAccount,
} = {}) {
  const calls: Call[] = [];
  const answer = (body: unknown, status = 200) =>
    Promise.resolve(new Response(JSON.stringify(body), { status }));
  const deps: Deps = {
    supabaseUrl: project,
    serviceKey: "service",
    serviceAccount: account,
    now: () => new Date(now),
    fetch: (input, init) => {
      const url = input.toString();
      const method = init?.method ?? "GET";
      calls.push({ method, url, body: init?.body?.toString() ?? "" });
      const path = url.replace(`${project}/rest/v1/`, "");
      if (path === "rpc/claim_agenda_pushes") return answer(agenda);
      if (path === "rpc/claim_update_pushes") return answer(updates);
      if (path.startsWith("push_devices?updates_on")) {
        return answer(updates === null ? [] : [{ platform: "web" }]);
      }
      if (path.startsWith("server_addresses?")) {
        return answer([{ address: repo }]);
      }
      if (path.startsWith("push_devices?token=")) {
        return Promise.resolve(new Response(null, { status: 204 }));
      }
      if (url === `${repo}/releases/latest`) {
        return answer({ tag_name: "v2.3.0" }, githubStatus);
      }
      if (url === "https://oauth2.googleapis.com/token") {
        return answer({ access_token: "bearer" });
      }
      if (url.startsWith("https://fcm.googleapis.com/")) {
        return Promise.resolve(fcm());
      }
      return Promise.reject(new Error(`unexpected ${url}`));
    },
  };
  const to = (part: string) => calls.filter((c) => c.url.includes(part));
  return { deps, calls, to };
}

const run = async (deps: Deps) => {
  const res = await handle(
    new Request(`${project}/functions/v1/send-notifications`, {
      method: "POST",
    }),
    deps,
  );
  return { status: res.status, body: await res.json() };
};

Deno.test("sends today's releases, signed in as the service account", async () => {
  const { deps, to } = fake({
    agenda: [{ ...phone, releases: [bear] }, {
      ...web,
      releases: [bear, film],
    }],
  });

  assert.deepEqual(await run(deps), {
    status: 200,
    body: { sent: 2, gone: 0, failed: 0 },
  });

  assert.deepEqual(JSON.parse(to("claim_agenda")[0].body), {
    p_day: "2026-12-24",
  });
  const signIns = to("oauth2");
  assert.equal(signIns.length, 1);
  const jwt = new URLSearchParams(signIns[0].body).get("assertion")!;
  const [head, claims, signature] = jwt.split(".");
  const bytes = (s: string) =>
    Uint8Array.from(
      atob(s.replaceAll("-", "+").replaceAll("_", "/")),
      (c) => c.charCodeAt(0),
    );
  assert.ok(
    await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      keys.publicKey,
      bytes(signature),
      new TextEncoder().encode(`${head}.${claims}`),
    ),
  );
  assert.equal(
    JSON.parse(atob(claims)).iss,
    "sender@some-project.test",
  );

  const sent = to("fcm.googleapis.com");
  assert.ok(sent[0].url.includes("/projects/some-project/"));
  assert.deepEqual(sent.map((c) => JSON.parse(c.body).message), [
    {
      token: "phone:1",
      notification: {
        title: "🍿 Oggi c'è The Bear",
        body: "L'episodio 4 della stagione 3 ti aspetta.",
      },
      data: { path: "/tv/136315" },
      android: { ttl: "43200s" },
    },
    {
      token: "web:1",
      notification: {
        title: "🍿 Big day: 2 new releases",
        body: "The Bear and The Matrix.",
      },
      data: { path: "/library" },
      webpush: {
        headers: { TTL: "43200" },
        fcm_options: { link: "https://cinemuse.github.io/library" },
      },
    },
  ]);
});

Deno.test("announces the latest release", async () => {
  const { deps, to } = fake({
    now: "2026-12-24T17:05:00Z",
    updates: [{ ...phone, previous: "v2.2.0" }],
  });

  assert.deepEqual((await run(deps)).body, { sent: 1, gone: 0, failed: 0 });

  assert.deepEqual(JSON.parse(to("claim_update")[0].body), {
    p_version: "v2.3.0",
  });
  // Past the morning: no agenda.
  assert.equal(to("claim_agenda").length, 0);
  assert.equal(
    JSON.parse(to("fcm.")[0].body).message.notification.title,
    "✨ È arrivato Cinemuse 2.3",
  );
});

Deno.test("GitHub is not asked when nobody wants updates", async () => {
  const { deps, to } = fake();
  assert.equal((await run(deps)).status, 200);
  assert.equal(to("api.github.com").length, 0);
});

Deno.test("a GitHub failure doesn't stop the agenda", async () => {
  const { deps } = fake({
    agenda: [{ ...phone, releases: [bear] }],
    updates: [],
    githubStatus: 403,
  });
  assert.deepEqual(await run(deps), {
    status: 500,
    body: { sent: 1, gone: 0, failed: 1 },
  });
});

Deno.test("a device that is gone leaves the table", async () => {
  const { deps, to } = fake({
    agenda: [{ ...phone, releases: [bear] }],
    fcm: () =>
      new Response(
        '{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}',
        { status: 404 },
      ),
  });
  assert.deepEqual((await run(deps)).body, { sent: 0, gone: 1, failed: 0 });
  const [change] = to("push_devices?token=");
  assert.equal(change.method, "DELETE");
  assert.ok(change.url.endsWith("token=eq.phone%3A1"));
});

Deno.test("a failed message is put back for the next run", async () => {
  const { deps, to } = fake({
    agenda: [{ ...phone, releases: [bear] }],
    updates: [{ ...web, previous: "v2.2.0" }],
    fcm: () => new Response("", { status: 503 }),
  });
  assert.deepEqual(await run(deps), {
    status: 500,
    body: { sent: 0, gone: 0, failed: 2 },
  });
  assert.deepEqual(
    to("push_devices?token=").map((c) => [c.method, JSON.parse(c.body)]),
    [
      ["PATCH", { agenda_sent_on: null }],
      ["PATCH", { update_sent: "v2.2.0" }],
    ],
  );
});

Deno.test("does nothing at night", async () => {
  for (const now of ["2026-12-24T07:59:00Z", "2026-12-24T20:00:00Z"]) {
    const { deps, calls } = fake({ now });
    assert.equal((await run(deps)).status, 200);
    assert.equal(calls.length, 0);
  }
});

Deno.test("without the Firebase account nothing is claimed", async () => {
  const { deps, calls } = fake({ account: "" });
  assert.equal((await run(deps)).status, 500);
  assert.equal(calls.length, 0);
});

Deno.test("only POST", async () => {
  const res = await handle(new Request(project), fake().deps);
  assert.equal(res.status, 405);
});

Deno.test("Italian time follows summer time", () => {
  assert.deepEqual(italianTime(new Date("2026-07-01T07:05:00Z")), {
    day: "2026-07-01",
    hour: 9,
  });
  assert.deepEqual(italianTime(new Date("2026-12-31T23:05:00Z")), {
    day: "2027-01-01",
    hour: 0,
  });
});

Deno.test("agenda wording", () => {
  const says = (release: Release, language: "en" | "it") => {
    const { title, body } = agendaText([release], language);
    return [title, body];
  };
  assert.deepEqual(agendaText([film], "en"), {
    title: "🎬 The Matrix is here",
    body: "The wait is over: it's out today.",
    path: "/movie/603",
  });
  assert.deepEqual(says(film, "it"), [
    "🎬 È il giorno di The Matrix",
    "L'attesa è finita: esce oggi.",
  ]);
  assert.deepEqual(says(bear, "en"), [
    "🍿 New The Bear today",
    "Episode 4 of season 3 is waiting for you.",
  ]);

  const premiere = { ...bear, episode: 1 };
  assert.deepEqual(says(premiere, "en"), [
    "🎉 The Bear returns!",
    "Season 3 starts today.",
  ]);
  assert.deepEqual(says(premiere, "it"), [
    "🎉 Torna The Bear!",
    "La stagione 3 comincia oggi.",
  ]);
  // A brand new show doesn't "return".
  const debut = { ...premiere, season: 1 };
  assert.deepEqual(says(debut, "en"), [
    "🎉 The Bear starts today",
    "The first episode is waiting for you.",
  ]);
  assert.deepEqual(says(debut, "it"), [
    "🎉 Oggi comincia The Bear",
    "Il primo episodio ti aspetta.",
  ]);

  const whole = { ...premiere, episodes: 8 };
  assert.deepEqual(says(whole, "en"), [
    "🛋️ The Bear marathon?",
    "8 episodes of season 3 are out today.",
  ]);
  assert.deepEqual(says(whole, "it"), [
    "🛋️ Maratona di The Bear?",
    "Oggi escono 8 episodi della stagione 3.",
  ]);

  // Nobody calls the specials "season 0".
  for (const episodes of [1, 2]) {
    for (const language of ["en", "it"] as const) {
      const text = says({ ...premiere, season: 0, episodes }, language);
      assert.doesNotMatch(text.join(" "), /\b0\b|returns|Torna/);
      assert.match(text[1], /special/);
    }
  }
});

Deno.test("agenda wording, several titles", () => {
  const more = [604, 605].map((id) => ({
    ...film,
    tmdb_id: id,
    title: `Film ${id}`,
  }));
  assert.deepEqual(agendaText([bear, film], "it"), {
    title: "🍿 Che giornata: 2 nuove uscite",
    body: "The Bear e The Matrix.",
    path: "/library",
  });
  assert.equal(
    agendaText([bear, film, more[0]], "it").body,
    "The Bear, The Matrix e un altro titolo.",
  );
  assert.equal(
    agendaText([bear, film, ...more], "it").body,
    "The Bear, The Matrix e altri 2 titoli.",
  );
  assert.equal(
    agendaText([bear, film, ...more], "en").body,
    "The Bear, The Matrix and 2 more.",
  );
  // Two seasons of one show are still one title.
  assert.equal(
    agendaText([bear, { ...bear, season: 4 }], "en").path,
    "/tv/136315",
  );
});

Deno.test("update wording", () => {
  const device = { token: "t", platform: "web", language: "en" } as const;
  assert.deepEqual(updateText("v2.3.1", device), {
    title: "✨ Cinemuse 2.3.1 is here",
    body: "Open the app to use it.",
    path: "/",
  });
  assert.deepEqual(
    updateText("v2.3.0", { ...device, platform: "android", language: "it" }),
    {
      title: "✨ È arrivato Cinemuse 2.3",
      body: "Tocca per scoprire le novità.",
      path: "/settings/updates",
    },
  );
});
