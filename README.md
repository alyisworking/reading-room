# The Reading Room

A shared reading journal for a book club. It's a website that each member can add to their phone's home screen, where it works like an app. No app store is needed, and nobody needs a Claude account.

- **Shelf:** the year's finished books stand on a shelf. A book shows as the real spine once someone uploads a spine photo.
- **Book pages:** every member keeps their own journal page per book (rating, spice, tropes, review, quotes), and sees everyone else's.
- **Logins:** email and password, plus a club code so only your club can join.

It runs on two free services: **Supabase** (database, logins, photos) and **GitHub Pages** (hosting the website).

---

## Setup (about 15 minutes, once)

### 1. Make the database (Supabase)
1. Go to https://supabase.com, sign up for free, and click **New project**. Choose any name (e.g. `reading-room`), set a database password (keep it somewhere safe), pick the region nearest you, then create it.
2. When it's ready, open **SQL Editor** in the left menu and click **New query**.
3. Open `supabase/schema.sql` from this folder, copy all of it, and paste it in.
4. On the line with `CHANGE-ME-TO-A-SECRET-CODE`, replace that text with your own club code (for example `velvet-dragons-2026`). Keep the quote marks.
5. Click **Run**. It should say "Success. No rows returned".
   Then do the same with `supabase/lock-signups.sql` (only people with the club code can create an account), `supabase/add-comments.sql` (club chat on each book) `supabase/add-photos.sql` (profile photos and each member's chosen look) and `supabase/add-plans.sql` (each member's own reading plan on the Plan tab).
6. Go to **Authentication > URL Configuration**. Set **Site URL** to your app's address (e.g. `https://yourname.github.io/reading-room/`), add the same address under **Redirect URLs**, and save. Otherwise email links go to `localhost:3000`.
7. Go to **Authentication > Sign In / Providers > Email** and turn **off** "Confirm email", then save. (The free plan can only send a few emails an hour, so confirmation emails would block people from joining.)
8. Go to **Project Settings > API** (or the **Connect** button) and copy the **Project URL** and the **anon / publishable key**. Send both to Claude. They're safe to share, because the database rules protect the data.

### 2. Put the website online (GitHub Pages)
Claude creates the repository and puts the code in it for you. Then:
1. In the repository on GitHub, go to **Settings > General**, scroll to the bottom, click **Change visibility**, and choose **Public**. (The free plan only hosts public sites. The code is public, but your club's entries are not.)
2. Go to **Settings > Pages**. Under "Branch", choose `main` and `/ (root)`, then click **Save**.
3. After a minute the page shows your link, like `https://yourname.github.io/reading-room/`.

*Without GitHub:* you can drag this whole folder onto https://app.netlify.com/drop instead. It's free with a Netlify account, but every update then means dragging the folder again.

### 3. Join first, then invite the club
1. Open your link, click **Create an account**, and enter your name and the club code. The **first person to join becomes the admin**, so make sure that's you. The admin can delete any book.
2. Send the link and the club code to your members.
3. On iPhone, open the link in Safari, tap **Share**, then **Add to Home Screen**. On Android, open it in Chrome and tap **Install** (or menu > **Add to Home screen**). On a computer, use the **Install** tab or the install icon in the address bar.

## Good to know
- **Who can get in:** an account can only be created with the club code, and only club members can see books, reviews or each other. Each person can change only their own journal entries and reader card. Books can be edited by any member, and deleted by whoever added them or the admin.
- **Adding someone by hand in Supabase** (Add user / Invite) won't work with the club-code lock on. Send them the link and code instead.
- **Forgotten passwords:** in Supabase go to **Authentication > Users**, find the person, and use **Send password recovery** or delete them so they can sign up again.
- **Changing the club code:** run `update club set code = 'new-code';` in the SQL Editor. People who already joined stay in.
- **Photos:** cover and spine photos can be viewed by anyone who has a photo's direct link. Only members can upload them.
- **Spine photos:** take them straight on and cropped close, with the title running top to bottom.
- **Free plan limits:** 500 MB of database and 1 GB of photo storage, which is plenty for a book club. Supabase pauses free projects after a week with no visits, and you can un-pause from the dashboard.

## Files
- `index.html`: the whole app
- `config.js`: your Supabase URL and key
- `supabase/schema.sql`: database setup and access rules
- `manifest.webmanifest`, `sw.js`, icons: make it installable and quick to open
- `vendor/supabase.js`: Supabase's official library (v2.119.2)
