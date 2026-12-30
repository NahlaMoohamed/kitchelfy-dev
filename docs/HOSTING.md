# Hosting and testing (browser only)

## Put the app online

Do this once, after the app shell pull request is merged. Cloudflare Pages is free for this.

1. Sign in at [dash.cloudflare.com](https://dash.cloudflare.com) and open **Workers & Pages**.
2. Choose **Create application**. At the bottom of the page, follow the link to **Pages**, then choose **Import an existing Git repository**. Don't choose a Worker.
3. Connect GitHub, allow access to the Kitchelfy repository only, select it, and press **Begin setup**.
4. Fill in:
   - Project name: this becomes the address, such as `your-name.pages.dev`. It can't easily be changed later.
   - Production branch: `main`
   - Build command: `npm run build`
   - Build output directory: `dist`
   - Environment variable: `NODE_VERSION` with the value `22`
5. Press **Save and Deploy**, and open the address when it finishes.

After this, every merge to `main` updates the app. Every pull request also gets its own preview address, posted on the pull request, so you can try a change before merging it.

No Supabase settings are needed yet. They come with the login step.

## Test the app shell

1. Open the address on your phone. You should see a greeting, and Home, Pantry and Account at the bottom.
2. In Account, change the language to العربية. The layout should mirror, with Home on the right.
3. Change the appearance to dark, then light. Close and reopen the app. Your choices should be kept.
4. Install it. On iPhone, open it in Safari, press Share, then **Add to Home Screen**. On Android, open it in Chrome, open the menu, then **Install app** or **Add to Home screen**.
5. Open the installed app once, turn on airplane mode, and open it again. It should open and say there is no internet connection.

When a new version is out, the app shows a bar with a Refresh button.
