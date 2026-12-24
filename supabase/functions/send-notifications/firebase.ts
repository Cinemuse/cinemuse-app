import type { Device, Text } from "./messages.ts";

/** The parts of the Firebase service account file that sending needs. */
export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

/** `gone`: the app was removed or its permission taken back. */
export type SendResult = "sent" | "gone";

const webApp = "https://cinemuse.github.io";
const tokenUrl = "https://oauth2.googleapis.com/token";

/** A message nobody could receive for this long is dropped, so a phone
 * switched on days later doesn't get old news. */
const lifeSeconds = 12 * 60 * 60;

/** Signs in to Google as the service account; the answer lasts an hour. */
export async function accessToken(
  account: ServiceAccount,
  fetcher: typeof fetch,
  now: Date,
): Promise<string> {
  const issued = Math.floor(now.getTime() / 1000);
  const unsigned = [
    { alg: "RS256", typ: "JWT" },
    {
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: tokenUrl,
      iat: issued,
      exp: issued + 3600,
    },
  ].map((part) => base64Url(new TextEncoder().encode(JSON.stringify(part))))
    .join(".");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemBytes(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const res = await fetcher(tokenUrl, {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64Url(new Uint8Array(signature))}`,
    }),
  });
  if (!res.ok) {
    await res.body?.cancel();
    throw new Error(`Google sign-in answered ${res.status}`);
  }
  const token = (await res.json()).access_token;
  if (typeof token !== "string") throw new Error("Google gave no token");
  return token;
}

/** Sends one notification. Throws when it should be tried again. */
export async function send(
  device: Device,
  text: Text,
  projectId: string,
  bearer: string,
  fetcher: typeof fetch,
): Promise<SendResult> {
  const res = await fetcher(
    `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${bearer}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token: device.token,
          notification: { title: text.title, body: text.body },
          data: { path: text.path },
          ...(device.platform === "android"
            ? { android: { ttl: `${lifeSeconds}s` } }
            : {
              webpush: {
                headers: { TTL: `${lifeSeconds}` },
                fcm_options: { link: webApp + text.path },
              },
            }),
        },
      }),
    },
  );
  if (res.ok) {
    await res.body?.cancel();
    return "sent";
  }
  const answer = await res.text();
  if (res.status === 404 && answer.includes("UNREGISTERED")) return "gone";
  throw new Error(`Firebase answered ${res.status}`);
}

function pemBytes(pem: string): Uint8Array<ArrayBuffer> {
  const base64 = pem.replace(/-----[^-]+-----/g, "").replace(/\s/g, "");
  return Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
}

function base64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}
