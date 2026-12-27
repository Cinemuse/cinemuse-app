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

/** One title gets its own sentence and opens its page; several are named
 * together and open the Library. */
export function agendaText(
  releases: Release[],
  language: Device["language"],
): Text {
  const italian = language === "it";
  // By title: a show can come out with two seasons on one day.
  const titles = new Map(
    releases.map((r) => [`${r.media_type}/${r.tmdb_id}`, r.title]),
  );
  if (titles.size === 1) {
    const [path] = titles.keys();
    return { ...releaseText(releases[0], italian), path: `/${path}` };
  }
  return {
    title: italian
      ? `🍿 Che giornata: ${titles.size} nuove uscite`
      : `🍿 Big day: ${titles.size} new releases`,
    body: titleList([...titles.values()], italian),
    path: "/library",
  };
}

/** The first two titles, and how many more. */
function titleList(titles: string[], italian: boolean): string {
  const [first, second] = titles;
  const others = titles.length - 2;
  if (italian) {
    if (others === 0) return `${first} e ${second}.`;
    const rest = others === 1 ? "un altro titolo" : `altri ${others} titoli`;
    return `${first}, ${second} e ${rest}.`;
  }
  return others === 0
    ? `${first} and ${second}.`
    : `${first}, ${second} and ${others} more.`;
}

function releaseText(
  { media_type, title, season, episode, episodes }: Release,
  italian: boolean,
): Omit<Text, "path"> {
  if (media_type === "movie") {
    return italian
      ? {
        title: `🎬 È il giorno di ${title}`,
        body: "L'attesa è finita: esce oggi.",
      }
      : {
        title: `🎬 ${title} is here`,
        body: "The wait is over: it's out today.",
      };
  }
  // TMDB keeps the specials in season 0.
  const special = season === 0;
  if (episodes > 1) {
    const [of, di] = special
      ? ["special episodes", "episodi speciali"]
      : [`episodes of season ${season}`, `episodi della stagione ${season}`];
    return italian
      ? {
        title: `🛋️ Maratona di ${title}?`,
        body: `Oggi escono ${episodes} ${di}.`,
      }
      : {
        title: `🛋️ ${title} marathon?`,
        body: `${episodes} ${of} are out today.`,
      };
  }
  if (episode === 1 && season === 1) {
    return italian
      ? {
        title: `🎉 Oggi comincia ${title}`,
        body: "Il primo episodio ti aspetta.",
      }
      : {
        title: `🎉 ${title} starts today`,
        body: "The first episode is waiting for you.",
      };
  }
  if (episode === 1 && !special) {
    return italian
      ? {
        title: `🎉 Torna ${title}!`,
        body: `La stagione ${season} comincia oggi.`,
      }
      : {
        title: `🎉 ${title} returns!`,
        body: `Season ${season} starts today.`,
      };
  }
  if (italian) {
    return {
      title: `🍿 Oggi c'è ${title}`,
      body: special
        ? "Un episodio speciale ti aspetta."
        : `L'episodio ${episode} della stagione ${season} ti aspetta.`,
    };
  }
  return {
    title: `🍿 New ${title} today`,
    body: special
      ? "A special episode is waiting for you."
      : `Episode ${episode} of season ${season} is waiting for you.`,
  };
}

/** Android opens the update page; the web app updates itself when opened. */
export function updateText(tag: string, device: Device): Text {
  const version = tag.replace(/^v/, "").replace(/^(\d+\.\d+)\.0$/, "$1");
  const android = device.platform === "android";
  const path = android ? "/settings/updates" : "/";
  return device.language === "it"
    ? {
      title: `✨ È arrivato Cinemuse ${version}`,
      body: android
        ? "Tocca per scoprire le novità."
        : "Apri l'app per usarlo.",
      path,
    }
    : {
      title: `✨ Cinemuse ${version} is here`,
      body: android ? "Tap to see what's new." : "Open the app to use it.",
      path,
    };
}
