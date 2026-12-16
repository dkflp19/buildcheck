# Rules that apply

BuildCheck does not need to be fully compliant as a course project, but these
are the rules that would apply to a public release, and what the app already
does about them.

| Rule | What it requires | Status in BuildCheck |
|---|---|---|
| **GDPR** | Legal basis, data minimisation, right to erasure, security | See [PRIVACY.md](PRIVACY.md): minimal data, in-app deletion, row-level security |
| **Riot Games developer policies** | Register every product that serves players; no unfair advantage; may highlight decisions but must not dictate them; no game information the player could not otherwise know; no API key in a distributed app; show the legal notice | Notes and verdicts explain and say "fits this game better", never "buy"; live game returns only champions the player sees on the loading screen; key only on the server; notice on the About screen and in the README. **Registration in the Riot Developer Portal is still needed before a public release.** |
| **Riot API keys** | A development key expires every 24 hours and is rate-limited; a production key needs an application | Fine for the course demo; the collector stays within 80 requests per 3 minutes. A production key is needed for real users |
| **Showing statistics** | Win rates are allowed; they must not dictate a choice | The app shows win rate, sample size and whether a gap is larger than chance, and says that a win rate is not proof of cause |
| **Google Play** | Data safety form; account deletion in the app and on the web; target the current API level | In-app deletion done; data safety answers follow from the data inventory; a web deletion page is still to do |
| **Apple App Store** | Privacy labels; account deletion in the app | Same data inventory; in-app deletion done |
| **Accessibility** (European Accessibility Act for some services) | Usable with screen readers, large text, contrast | See [ACCESSIBILITY.md](ACCESSIBILITY.md) |
| **Trademarks** | Riot's names and images belong to Riot | Used only through Data Dragon, with the required notice |
