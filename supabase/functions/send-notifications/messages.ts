/** One title out today, as `claim_agenda_pushes` returns it. */
export interface Release {
  tmdb_id: number;
  media_type: "movie" | "tv";
  title: string;
  season: number | null;
  episode: number | null;
  /** How many of the season's episodes come out that day. */
  episodes: number;
}

export interface Device {
  token: string;
  platform: "android" | "web";
  language: "en" | "it";
}

/** What the notification says, and the app page a tap opens. */
export interface Text {
  title: string;
  body: string;
  path: string;
}

/** Names the first title and counts the others. One title opens its page,
 * several open the Library. */
export function agendaText(
  releases: Release[],
  language: Device["language"],
): Text {
  const italian = language === "it";
  const titles = new Set(releases.map((r) => `${r.media_type}/${r.tmdb_id}`));
  const others = titles.size - 1;
  let body = releaseName(releases[0], italian);
  if (others === 1) body += italian ? " e un altro titolo" : " and 1 more";
  if (others > 1) {
    body += italian ? ` e altri ${others} titoli` : ` and ${others} more`;
  }
  return {
    title: italian ? "Esce oggi" : "Out today",
    body,
    path: others === 0 ? `/${[...titles][0]}` : "/library",
  };
}

function releaseName(release: Release, italian: boolean): string {
  if (release.media_type === "movie") return release.title;
  if (release.episodes === 1) {
    return `${release.title} S${release.season} E${release.episode}`;
  }
  const word = italian ? "episodi" : "episodes";
  return `${release.title} S${release.season}, ${release.episodes} ${word}`;
}

/** Android opens the update page; the web app updates itself when opened. */
export function updateText(tag: string, device: Device): Text {
  const version = tag.replace(/^v/, "").replace(/^(\d+\.\d+)\.0$/, "$1");
  const android = device.platform === "android";
  const path = android ? "/settings/updates" : "/";
  return device.language === "it"
    ? {
      title: `È uscito Cinemuse ${version}`,
      body: android ? "Tocca per aggiornare" : "Apri l'app per usarlo",
      path,
    }
    : {
      title: `Cinemuse ${version} is out`,
      body: android ? "Tap to update" : "Open the app to use it",
      path,
    };
}
