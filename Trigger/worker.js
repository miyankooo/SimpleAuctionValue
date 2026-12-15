// Starts the repo's Prices workflow a few minutes after each of Blizzard's hourly auction snapshots, EU at about :04
// and US at about :30, with two retries each, since GitHub's own schedule starts runs hours late. GITHUB_TOKEN is a
// fine-grained token that may only write Actions of miyankooo/SimpleAuctionValue
export default {
    async scheduled(controller, env) {
        const response = await fetch(
            "https://api.github.com/repos/miyankooo/SimpleAuctionValue/actions/workflows/prices.yml/dispatches",
            {
                method: "POST",
                headers: {
                    Authorization: `Bearer ${env.GITHUB_TOKEN}`,
                    Accept: "application/vnd.github+json",
                    "User-Agent": "sav-prices-trigger",
                },
                body: JSON.stringify({ ref: "main" }),
            },
        );
        if (response.status !== 204) throw new Error(`GitHub answered ${response.status}: ${await response.text()}`);
    },
};
